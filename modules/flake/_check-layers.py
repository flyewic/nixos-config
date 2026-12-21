import json
import os
import pathlib
import re
import sys

spec = json.loads(os.environ["LAYER_SPEC"])
layers = spec["layers"]
username = spec["username"]
modules_dir = pathlib.Path(os.environ["MODULES_DIR"])

errors = []


def strip_nix_comments(text: str) -> str:
    """Replace Nix comments with spaces while preserving line numbers."""
    out = []
    i = 0
    n = len(text)
    in_str = False
    in_indented = False
    in_block_comment = False

    while i < n:
        ch = text[i]
        nxt = text[i + 1] if i + 1 < n else ""

        if in_block_comment:
            if ch == "*" and nxt == "/":
                out.append("  ")
                i += 2
                in_block_comment = False
            else:
                out.append("\n" if ch == "\n" else " ")
                i += 1
            continue

        if in_str:
            out.append(ch)
            if ch == "\\" and i + 1 < n:
                out.append(nxt)
                i += 2
            elif ch == '"':
                in_str = False
                i += 1
            else:
                i += 1
            continue

        if in_indented:
            if ch == "'" and nxt == "'":
                # Escaped '' in indented strings: ''' or ''$ or ''\
                third = text[i + 2] if i + 2 < n else ""
                if third in ("'", "$", "\\"):
                    out.append(text[i : i + 3])
                    i += 3
                else:
                    out.append("''")
                    i += 2
                    in_indented = False
            else:
                out.append(ch)
                i += 1
            continue

        if ch == "/" and nxt == "*":
            out.append("  ")
            i += 2
            in_block_comment = True
            continue

        if ch == "#":
            while i < n and text[i] != "\n":
                out.append(" ")
                i += 1
            continue

        if ch == '"':
            in_str = True
            out.append(ch)
            i += 1
            continue

        if ch == "'" and nxt == "'":
            in_indented = True
            out.append("''")
            i += 2
            continue

        out.append(ch)
        i += 1

    return "".join(out)


# 1. Check top-level entries under modules/
for entry in sorted(modules_dir.iterdir()):
    if entry.name.startswith("_"):
        continue
    if not entry.is_dir():
        errors.append(
            f"modules/{entry.name}: top-level files are not allowed under modules/; place in a layer directory ({', '.join(layers)})"
        )
    elif entry.name not in layers:
        errors.append(
            f"modules/{entry.name}: unknown layer directory; register it in modules/flake/layers.nix"
        )

# 2. Collect all Nix files and map den.aspects.<name> definitions -> (layer, file)
nix_files = []
for p in sorted(modules_dir.rglob("*.nix")):
    rel = p.relative_to(modules_dir)
    top = rel.parts[0]
    if top not in layers:
        continue
    if any(part.startswith("_") for part in rel.parts):
        continue
    nix_files.append((top, rel, p))

def_aspect_re = re.compile(
    r'^\s*den\.aspects\.(?:"([^"]+)"|([A-Za-z0-9_-]+))(?:\.(?:"[^"]+"|[A-Za-z0-9_-]+))*\s*='
)
def_host_re = re.compile(r"^\s*den\.hosts(?:\.|\s*=)")
ref_aspect_re = re.compile(r'den\.aspects\.(?:"([^"]+)"|([A-Za-z0-9_-]+))')
with_aspects_re = re.compile(r"\bwith\s+den\.aspects\s*;\s*\[([^\]]*)\]", re.S)
rel_path_re = re.compile(r"(?<![A-Za-z0-9_.\-/])(\.\./[A-Za-z0-9_./-]+)")
username_re = re.compile(
    r"(?<![A-Za-z0-9_-])" + re.escape(username) + r"(?![A-Za-z0-9_-])"
)

aspect_owner = {}
cleaned_files = {}

for top, rel, path in nix_files:
    raw = path.read_text(encoding="utf-8")
    cleaned = strip_nix_comments(raw)
    cleaned_files[rel] = cleaned
    layer_cfg = layers[top]

    for lineno, line in enumerate(cleaned.splitlines(), start=1):
        m = def_aspect_re.match(line)
        if m:
            name = m.group(1) or m.group(2)
            if not layer_cfg["canDefineAspects"]:
                errors.append(
                    f"modules/{rel}:{lineno}: layer '{top}' cannot define den.aspects.{name}"
                )
            prefix = layer_cfg.get("aspectPrefix")
            if prefix and not name.startswith(prefix):
                errors.append(
                    f"modules/{rel}:{lineno}: aspect '{name}' in '{top}/' must start with '{prefix}'"
                )
            aspect_owner[name] = (top, f"modules/{rel}:{lineno}")

        if def_host_re.match(line) and not layer_cfg["canDefineHosts"]:
            errors.append(
                f"modules/{rel}:{lineno}: layer '{top}' cannot define den.hosts.* (only hosts/ may)"
            )

# 3. Validate aspect references, relative path escapes, and identity leaks
for top, rel, path in nix_files:
    cleaned = cleaned_files[rel]
    layer_cfg = layers[top]
    src_rank = layer_cfg["rank"]

    def check_aspect_ref(target: str, lineno: int):
        owner = aspect_owner.get(target)
        if not owner:
            return
        dst_layer, owner_loc = owner
        dst_rank = layers[dst_layer]["rank"]

        if src_rank < 0:
            errors.append(
                f"modules/{rel}:{lineno}: tooling layer '{top}' cannot reference aspect '{target}' ({owner_loc})"
            )
        elif dst_rank > src_rank:
            errors.append(
                f"modules/{rel}:{lineno}: upward dependency '{top}' (ring {src_rank}) -> '{dst_layer}' (ring {dst_rank}) via den.aspects.{target}"
            )
        elif src_rank == 1 and dst_rank == 1 and top != dst_layer:
            errors.append(
                f"modules/{rel}:{lineno}: cross-domain dependency '{top}' -> '{dst_layer}' via den.aspects.{target} (Ring 1 domains may only reference core/ or themselves)"
            )

    for lineno, line in enumerate(cleaned.splitlines(), start=1):
        def_m = def_aspect_re.match(line)
        search_line = line[def_m.end() :] if def_m else line

        for ref_m in ref_aspect_re.finditer(search_line):
            target = ref_m.group(1) or ref_m.group(2)
            check_aspect_ref(target, lineno)

        if not layer_cfg["canEscapeDir"]:
            for p_m in rel_path_re.finditer(line):
                rel_target = p_m.group(1)
                resolved = (path.parent / rel_target).resolve()
                layer_root = (modules_dir / top).resolve()
                try:
                    resolved.relative_to(layer_root)
                except ValueError:
                    errors.append(
                        f"modules/{rel}:{lineno}: relative path '{rel_target}' escapes layer '{top}/'"
                    )

        if top != "hosts" and str(rel) != "core/identity.nix":
            if username_re.search(line):
                errors.append(
                    f"modules/{rel}:{lineno}: hardcoded identity username '{username}' outside core/identity.nix or hosts/"
                )

    for with_m in with_aspects_re.finditer(cleaned):
        start_line = cleaned[: with_m.start()].count("\n") + 1
        body = with_m.group(1)
        for tok_m in re.finditer(r'(?:"([^"]+)"|\b([A-Za-z0-9_-]+)\b)', body):
            target = tok_m.group(1) or tok_m.group(2)
            tok_line = start_line + body[: tok_m.start()].count("\n")
            check_aspect_ref(target, tok_line)

if errors:
    print("Layer boundary violations found:", file=sys.stderr)
    for err in errors:
        print(f"  - {err}", file=sys.stderr)
    sys.exit(1)

print(
    f"Layer boundaries OK: checked {len(nix_files)} Nix modules across {len(layers)} layers ({len(aspect_owner)} aspects)."
)
