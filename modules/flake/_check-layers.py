"""Architectural layer boundary and static policy checker for `modules/`."""

from __future__ import annotations

from collections.abc import Callable, Iterator
from dataclasses import dataclass
import json
import os
from pathlib import Path
import re
import sys

DEF_ASPECT_RE = re.compile(
    r'^\s*den\.aspects\.(?:"([^"]+)"|([A-Za-z0-9_-]+))(?:\.(?:"[^"]+"|[A-Za-z0-9_-]+))*\s*='
)
DEF_HOST_RE = re.compile(r"^\s*den\.hosts(?:\.|\s*=)")
REF_ASPECT_RE = re.compile(r'den\.aspects\.(?:"([^"]+)"|([A-Za-z0-9_-]+))')
WITH_ASPECTS_RE = re.compile(r"\bwith\s+den\.aspects\s*;\s*\[([^\]]*)\]", re.S)
IDENT_TOKEN_RE = re.compile(r'(?:"([^"]+)"|\b([A-Za-z0-9_-]+)\b)')
REL_PATH_RE = re.compile(r"(?<![A-Za-z0-9_.\-/])(\.\./[A-Za-z0-9_./-]+)")
HOME_PATH_RE = re.compile(r"(?<![A-Za-z0-9_.-])/home/[A-Za-z0-9_-]+")
BANNED_TOOLS_RE = re.compile(r"\b(home-manager|colmena)\b")
RAW_DISK_RE = re.compile(r"/dev/(?:nvme\d|sd[a-z])")
DEF_INPUT_RE = re.compile(
    r'^\s*flake-file\.inputs\.(?:"([^"]+)"|([A-Za-z0-9_-]+))\b'
)
REF_INPUT_RE = re.compile(r'\binputs\.(?:"([^"]+)"|([A-Za-z0-9_-]+))')
SYSTEMD_SVC_RE = re.compile(
    r'\bsystemd\.(user\.)?services\.(?:"([^"]+)"|([A-Za-z0-9_@.-]+))\b'
)


@dataclass(frozen=True)
class LayerConfig:
    rank: int
    can_define_aspects: bool
    can_define_hosts: bool
    can_escape_dir: bool
    aspect_prefix: str | None = None


@dataclass(frozen=True)
class ModuleFile:
    layer: str
    rel: Path
    path: Path
    cleaned: str

    @property
    def display(self) -> str:
        return f"modules/{self.rel}"

    def lines(self) -> Iterator[tuple[int, str]]:
        yield from enumerate(self.cleaned.splitlines(), start=1)


@dataclass(frozen=True)
class SymbolOwner:
    layer: str
    file: str
    lineno: int

    @property
    def loc(self) -> str:
        return f"{self.file}:{self.lineno}"


@dataclass(frozen=True)
class CheckContext:
    modules_dir: Path
    username: str
    username_re: re.Pattern[str]
    layers: dict[str, LayerConfig]
    modules: list[ModuleFile]
    aspects: dict[str, SymbolOwner]
    inputs: dict[str, SymbolOwner]
    systemd_svcs: dict[str, list[tuple[str, str]]]


Rule = Callable[[CheckContext], Iterator[str]]


def load_layers(raw_json: str) -> tuple[str, dict[str, LayerConfig]]:
    data = json.loads(raw_json)
    layers = {
        name: LayerConfig(
            rank=int(cfg["rank"]),
            can_define_aspects=bool(cfg["canDefineAspects"]),
            can_define_hosts=bool(cfg["canDefineHosts"]),
            can_escape_dir=bool(cfg["canEscapeDir"]),
            aspect_prefix=cfg.get("aspectPrefix"),
        )
        for name, cfg in data["layers"].items()
    }
    return str(data["username"]), layers


def strip_nix_comments(text: str) -> str:
    """Replace Nix comments with spaces while preserving line numbers."""
    out: list[str] = []
    i, n = 0, len(text)
    state = "code"

    while i < n:
        ch = text[i]
        nxt = text[i + 1] if i + 1 < n else ""

        if state == "block":
            if ch == "*" and nxt == "/":
                out.append("  ")
                i += 2
                state = "code"
            else:
                out.append("\n" if ch == "\n" else " ")
                i += 1
        elif state == "str":
            if ch == "\\" and i + 1 < n:
                out.append(ch + nxt)
                i += 2
            else:
                out.append(ch)
                i += 1
                if ch == '"':
                    state = "code"
        elif state == "indented":
            if ch == "'" and nxt == "'":
                third = text[i + 2] if i + 2 < n else ""
                if third in ("'", "$", "\\"):
                    out.append(text[i : i + 3])
                    i += 3
                else:
                    out.append("''")
                    i += 2
                    state = "code"
            else:
                out.append(ch)
                i += 1
        elif ch == "/" and nxt == "*":
            out.append("  ")
            i += 2
            state = "block"
        elif ch == "#":
            end = text.find("\n", i)
            end = n if end == -1 else end
            out.append(" " * (end - i))
            i = end
        elif ch == '"':
            out.append(ch)
            i += 1
            state = "str"
        elif ch == "'" and nxt == "'":
            out.append("''")
            i += 2
            state = "indented"
        else:
            out.append(ch)
            i += 1

    return "".join(out)


def check_layer_edge(
    layers: dict[str, LayerConfig],
    src_layer: str,
    dst: SymbolOwner,
    loc: str,
    kind: str,
    symbol: str,
    *,
    allow_tooling: bool = False,
) -> str | None:
    """Validate a directional dependency edge between two architectural layers."""
    src_rank = layers[src_layer].rank
    dst_rank = layers[dst.layer].rank

    if src_rank < 0:
        if allow_tooling:
            return None
        return f"{loc}: tooling layer '{src_layer}' cannot reference {kind} '{symbol}' ({dst.loc})"
    if dst_rank > src_rank:
        return (
            f"{loc}: upward {kind} dependency '{src_layer}' (ring {src_rank}) -> "
            f"'{dst.layer}' (ring {dst_rank}) via {symbol} ({dst.loc})"
        )
    if src_rank == 1 and dst_rank == 1 and src_layer != dst.layer:
        return (
            f"{loc}: cross-domain {kind} dependency '{src_layer}' -> '{dst.layer}' "
            f"via {symbol} ({dst.loc})"
        )
    return None


def build_context(
    modules_dir: Path, username: str, layers: dict[str, LayerConfig]
) -> tuple[CheckContext, list[str]]:
    modules: list[ModuleFile] = []
    for path in sorted(modules_dir.rglob("*.nix")):
        rel = path.relative_to(modules_dir)
        top = rel.parts[0]
        if top in layers and not any(part.startswith("_") for part in rel.parts):
            cleaned = strip_nix_comments(path.read_text(encoding="utf-8"))
            modules.append(ModuleFile(layer=top, rel=rel, path=path, cleaned=cleaned))

    aspects: dict[str, SymbolOwner] = {}
    inputs: dict[str, SymbolOwner] = {}
    systemd_svcs: dict[str, list[tuple[str, str]]] = {}
    errors: list[str] = []

    for mod in modules:
        cfg = layers[mod.layer]
        for lineno, line in mod.lines():
            if m := DEF_ASPECT_RE.match(line):
                name = m.group(1) or m.group(2)
                if not cfg.can_define_aspects:
                    errors.append(
                        f"{mod.display}:{lineno}: layer '{mod.layer}' cannot define den.aspects.{name}"
                    )
                if cfg.aspect_prefix and not name.startswith(cfg.aspect_prefix):
                    errors.append(
                        f"{mod.display}:{lineno}: aspect '{name}' in '{mod.layer}/' must start with '{cfg.aspect_prefix}'"
                    )
                prev = aspects.get(name)
                if prev and prev.file != mod.display:
                    errors.append(
                        f"{mod.display}:{lineno}: duplicate definition of den.aspects.{name} (already defined at {prev.loc})"
                    )
                else:
                    aspects[name] = SymbolOwner(mod.layer, mod.display, lineno)

            if DEF_HOST_RE.match(line) and not cfg.can_define_hosts:
                errors.append(
                    f"{mod.display}:{lineno}: layer '{mod.layer}' cannot define den.hosts.* (only hosts/ may)"
                )

            if m := DEF_INPUT_RE.match(line):
                inputs[m.group(1) or m.group(2)] = SymbolOwner(
                    mod.layer, mod.display, lineno
                )

            if cfg.rank == 1:
                for svc_m in SYSTEMD_SVC_RE.finditer(line):
                    key = f"{'user.' if svc_m.group(1) else ''}{svc_m.group(2) or svc_m.group(3)}"
                    systemd_svcs.setdefault(key, []).append(
                        (mod.layer, f"{mod.display}:{lineno}")
                    )

    ctx = CheckContext(
        modules_dir=modules_dir,
        username=username,
        username_re=re.compile(
            rf"(?<![A-Za-z0-9_-]){re.escape(username)}(?![A-Za-z0-9_-])"
        ),
        layers=layers,
        modules=modules,
        aspects=aspects,
        inputs=inputs,
        systemd_svcs=systemd_svcs,
    )
    return ctx, errors


def rule_top_level_dirs(ctx: CheckContext) -> Iterator[str]:
    for entry in sorted(ctx.modules_dir.iterdir()):
        if entry.name.startswith("_"):
            continue
        if not entry.is_dir():
            yield (
                f"modules/{entry.name}: top-level files are not allowed under modules/; "
                f"place in a layer directory ({', '.join(ctx.layers)})"
            )
        elif entry.name not in ctx.layers:
            yield f"modules/{entry.name}: unknown layer directory; register it in modules/flake/layers.nix"


def rule_aspect_refs(ctx: CheckContext) -> Iterator[str]:
    for mod in ctx.modules:
        refs: list[tuple[int, str]] = []
        for lineno, line in mod.lines():
            def_m = DEF_ASPECT_RE.match(line)
            tail = line[def_m.end() :] if def_m else line
            refs.extend(
                (lineno, m.group(1) or m.group(2)) for m in REF_ASPECT_RE.finditer(tail)
            )
        for with_m in WITH_ASPECTS_RE.finditer(mod.cleaned):
            base = mod.cleaned[: with_m.start()].count("\n") + 1
            body = with_m.group(1)
            refs.extend(
                (base + body[: tok.start()].count("\n"), tok.group(1) or tok.group(2))
                for tok in IDENT_TOKEN_RE.finditer(body)
            )

        for lineno, target in refs:
            if owner := ctx.aspects.get(target):
                if err := check_layer_edge(
                    ctx.layers,
                    mod.layer,
                    owner,
                    f"{mod.display}:{lineno}",
                    "aspect",
                    f"den.aspects.{target}",
                ):
                    yield err


def rule_input_refs(ctx: CheckContext) -> Iterator[str]:
    for mod in ctx.modules:
        for lineno, line in mod.lines():
            if DEF_INPUT_RE.match(line):
                continue
            for m in REF_INPUT_RE.finditer(line):
                target = m.group(1) or m.group(2)
                if owner := ctx.inputs.get(target):
                    if err := check_layer_edge(
                        ctx.layers,
                        mod.layer,
                        owner,
                        f"{mod.display}:{lineno}",
                        "input",
                        f"inputs.{target}",
                        allow_tooling=True,
                    ):
                        yield err


def rule_path_escapes(ctx: CheckContext) -> Iterator[str]:
    for mod in ctx.modules:
        if ctx.layers[mod.layer].can_escape_dir:
            continue
        layer_root = (ctx.modules_dir / mod.layer).resolve()
        for lineno, line in mod.lines():
            for m in REL_PATH_RE.finditer(line):
                rel_target = m.group(1)
                if not (mod.path.parent / rel_target).resolve().is_relative_to(layer_root):
                    yield f"{mod.display}:{lineno}: relative path '{rel_target}' escapes layer '{mod.layer}/'"


def rule_identity_leaks(ctx: CheckContext) -> Iterator[str]:
    for mod in ctx.modules:
        if mod.layer == "hosts" or str(mod.rel) == "core/identity.nix":
            continue
        for lineno, line in mod.lines():
            if ctx.username_re.search(line):
                yield f"{mod.display}:{lineno}: hardcoded identity username '{ctx.username}' outside core/identity.nix or hosts/"
            if HOME_PATH_RE.search(line):
                yield f"{mod.display}:{lineno}: hardcoded '/home/<user>' path outside hosts/ (use config.directory or $HOME)"


def rule_banned_tools(ctx: CheckContext) -> Iterator[str]:
    for mod in ctx.modules:
        if mod.layer == "flake":
            continue
        for lineno, line in mod.lines():
            if m := BANNED_TOOLS_RE.search(line):
                yield f"{mod.display}:{lineno}: banned tool '{m.group(1)}' is not allowed in this repo"


def rule_systemd_domains(ctx: CheckContext) -> Iterator[str]:
    for svc_key, entries in sorted(ctx.systemd_svcs.items()):
        domains = sorted({dom for dom, _ in entries})
        if len(domains) > 1:
            locs = ", ".join(loc for _, loc in entries)
            yield f"systemd.{svc_key}: cross-domain Ring 1 mutation across {', '.join(domains)} ({locs})"


def rule_disko_devices(ctx: CheckContext) -> Iterator[str]:
    for disk_path in sorted((ctx.modules_dir / "hosts").rglob("_disk.nix")):
        rel = disk_path.relative_to(ctx.modules_dir)
        cleaned = strip_nix_comments(disk_path.read_text(encoding="utf-8"))
        for lineno, line in enumerate(cleaned.splitlines(), start=1):
            if m := RAW_DISK_RE.search(line):
                yield f"modules/{rel}:{lineno}: raw disk device '{m.group(0)}' is not allowed in disko; use /dev/disk/by-id/..."


RULES: tuple[Rule, ...] = (
    rule_top_level_dirs,
    rule_aspect_refs,
    rule_input_refs,
    rule_path_escapes,
    rule_identity_leaks,
    rule_banned_tools,
    rule_systemd_domains,
    rule_disko_devices,
)


def main() -> int:
    username, layers = load_layers(os.environ["LAYER_SPEC"])
    ctx, errors = build_context(Path(os.environ["MODULES_DIR"]), username, layers)

    for rule in RULES:
        errors.extend(rule(ctx))

    if errors:
        print("Layer boundary violations found:", file=sys.stderr)
        for err in errors:
            print(f"  - {err}", file=sys.stderr)
        return 1

    print(
        f"Layer boundaries OK: checked {len(ctx.modules)} Nix modules across "
        f"{len(ctx.layers)} layers ({len(ctx.aspects)} aspects)."
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
