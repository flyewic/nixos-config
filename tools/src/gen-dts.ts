import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { dirname } from "node:path";
import { argv, exit } from "node:process";

export type SchemaType =
  | { readonly kind: "primitive"; readonly value: "string" | "number" | "boolean" }
  | { readonly kind: "enum"; readonly values: readonly (string | number | boolean)[] }
  | { readonly kind: "nullOr"; readonly elem: SchemaType }
  | { readonly kind: "list"; readonly elem: SchemaType }
  | { readonly kind: "record"; readonly elem: SchemaType }
  | { readonly kind: "union"; readonly members: readonly SchemaType[] }
  | { readonly kind: "object"; readonly fields: SchemaTree }
  | { readonly kind: "unknown" };

export type SchemaNode =
  | {
      readonly kind: "option";
      readonly optional: boolean;
      readonly readOnly: boolean;
      readonly description: string | null;
      readonly type: SchemaType;
    }
  | {
      readonly kind: "namespace";
      readonly fields: SchemaTree;
    };

export type SchemaTree = Readonly<Record<string, SchemaNode>>;

const VALID_IDENT_RE = /^[A-Za-z_$][A-Za-z0-9_$]*$/;
const TIX_IDENT_RE = /^[A-Za-z_][A-Za-z0-9_-]*$/;

function formatKey(key: string): string {
  return VALID_IDENT_RE.test(key) ? key : JSON.stringify(key);
}

function formatTixKey(key: string): string {
  return TIX_IDENT_RE.test(key) ? key : JSON.stringify(key);
}

function formatJsDoc(description: string | null, indent: string): string {
  if (!description) return "";
  const safe = description.replace(/\*\//g, "*\\/");
  const lines = safe.split("\n").map((l) => l.trimEnd());
  if (lines.length === 1) {
    return `${indent}/** ${lines[0]} */\n`;
  }
  return `${indent}/**\n${lines.map((l) => `${indent} * ${l}`.trimEnd()).join("\n")}\n${indent} */\n`;
}

function flattenUnionMembers(members: readonly SchemaType[]): SchemaType[] {
  const flat: SchemaType[] = [];
  for (const m of members) {
    if (m.kind === "union") {
      flat.push(...flattenUnionMembers(m.members));
    } else {
      flat.push(m);
    }
  }
  return flat;
}

function splitTopLevelUnion(rendered: string): string[] {
  if (rendered.includes("\n")) return [rendered];
  return rendered.split(" | ");
}

export function renderType(t: SchemaType, indent: string): string {
  switch (t.kind) {
    case "primitive":
      return t.value;
    case "enum":
      if (t.values.length === 0) return "unknown";
      return [...new Set(t.values.map((v) => JSON.stringify(v)))].join(" | ");
    case "nullOr": {
      const inner = renderType(t.elem, indent);
      if (inner === "unknown") return "unknown";
      const parts = splitTopLevelUnion(inner);
      if (parts.includes("null")) return inner;
      return `${inner} | null`;
    }
    case "list": {
      const inner = renderType(t.elem, indent);
      const needsParens =
        inner.includes(" | ") || inner.includes("\n") || inner.startsWith("readonly ");
      return needsParens ? `readonly (${inner})[]` : `readonly ${inner}[]`;
    }
    case "record":
      return `Readonly<Record<string, ${renderType(t.elem, indent)}>>`;
    case "union": {
      const flat = flattenUnionMembers(t.members);
      const parts: string[] = [];
      const seen = new Set<string>();
      for (const member of flat) {
        for (const piece of splitTopLevelUnion(renderType(member, indent))) {
          if (!seen.has(piece)) {
            seen.add(piece);
            parts.push(piece);
          }
        }
      }
      return parts.length === 0 ? "unknown" : parts.join(" | ");
    }
    case "object":
      return renderTree(t.fields, indent);
    case "unknown":
      return "unknown";
  }
}

export function renderTree(tree: SchemaTree, indent: string): string {
  const keys = Object.keys(tree).sort();
  if (keys.length === 0) return "Readonly<Record<string, unknown>>";

  const innerIndent = `${indent}  `;
  const lines: string[] = ["{"];
  for (const key of keys) {
    const node = tree[key]!;
    if (node.kind === "option") {
      const doc = formatJsDoc(node.description, innerIndent);
      const optMark = node.optional || node.readOnly ? "?" : "";
      const typeStr = renderType(node.type, innerIndent);
      lines.push(`${doc}${innerIndent}readonly ${formatKey(key)}${optMark}: ${typeStr};`);
    } else {
      const typeStr = renderTree(node.fields, innerIndent);
      lines.push(`${innerIndent}readonly ${formatKey(key)}?: ${typeStr};`);
    }
  }
  lines.push(`${indent}}`);
  return lines.join("\n");
}

export function generateDts(interfaceName: string, tree: SchemaTree, sourceLabel: string): string {
  const body = renderTree(tree, "");
  return [
    `// Auto-generated from ${sourceLabel} via \`malm run gen-types\`.`,
    `// Do not edit by hand.`,
    ``,
    `export type ${interfaceName} = ${body};`,
    ``,
  ].join("\n");
}

export function renderTixType(t: SchemaType, indent: string): string {
  switch (t.kind) {
    case "primitive":
      if (t.value === "boolean") return "bool";
      if (t.value === "number") return "int | float";
      return "string";
    case "enum": {
      if (t.values.length === 0) return "any";
      const kinds = new Set<string>();
      for (const v of t.values) {
        if (typeof v === "string") kinds.add("string");
        else if (typeof v === "boolean") kinds.add("bool");
        else if (typeof v === "number") kinds.add(Number.isInteger(v) ? "int" : "float");
      }
      return kinds.size === 0 ? "any" : [...kinds].join(" | ");
    }
    case "nullOr": {
      const inner = renderTixType(t.elem, indent);
      if (inner === "any") return "any";
      const parts = splitTopLevelUnion(inner);
      if (parts.includes("null")) return inner;
      return `${inner} | null`;
    }
    case "list":
      return `[${renderTixType(t.elem, indent)}]`;
    case "record":
      return `{ _: ${renderTixType(t.elem, indent)} }`;
    case "union": {
      const flat = flattenUnionMembers(t.members);
      const parts: string[] = [];
      const seen = new Set<string>();
      for (const member of flat) {
        for (const piece of splitTopLevelUnion(renderTixType(member, indent))) {
          if (!seen.has(piece)) {
            seen.add(piece);
            parts.push(piece);
          }
        }
      }
      return parts.length === 0 ? "any" : parts.join(" | ");
    }
    case "object":
      return renderTixTree(t.fields, indent);
    case "unknown":
      return "any";
  }
}

export function renderTixTree(tree: SchemaTree, indent: string): string {
  const keys = Object.keys(tree).sort();
  if (keys.length === 0) return "{ ... }";

  const innerIndent = `${indent}  `;
  const lines: string[] = ["{"];
  for (const key of keys) {
    const node = tree[key]!;
    if (node.kind === "option") {
      const typeStr = renderTixType(node.type, innerIndent);
      lines.push(`${innerIndent}${formatTixKey(key)}: ${typeStr},`);
    } else {
      const typeStr = renderTixTree(node.fields, innerIndent);
      lines.push(`${innerIndent}${formatTixKey(key)}: ${typeStr},`);
    }
  }
  lines.push(`${innerIndent}...`);
  lines.push(`${indent}}`);
  return lines.join("\n");
}

export function generateTixStubs(
  entries: ReadonlyArray<{ readonly typeName: string; readonly tree: SchemaTree }>,
  sourceLabel: string,
): string {
  const lines = [
    `# Auto-generated from ${sourceLabel} via \`malm run gen-types\`.`,
    `# Do not edit by hand.`,
    ``,
  ];
  for (const { typeName, tree } of entries) {
    lines.push(`type ${typeName} = ${renderTixTree(tree, "")};`);
    lines.push(``);
  }
  return lines.join("\n");
}

function main(): void {
  const args = argv.slice(2);
  if (args[0] === "--tix") {
    const [, outputTixPath, sourceLabel, ...pairs] = args;
    if (!outputTixPath || !sourceLabel || pairs.length === 0) {
      console.error("usage: gen-dts.ts --tix <output.tix> <source-label> <TypeName=schema.json>...");
      exit(2);
    }
    const entries = pairs.map((pair) => {
      const eq = pair.indexOf("=");
      if (eq === -1) {
        console.error(`gen-dts.ts: expected TypeName=path, got: ${pair}`);
        exit(2);
      }
      const typeName = pair.slice(0, eq);
      const jsonPath = pair.slice(eq + 1);
      const tree = JSON.parse(readFileSync(jsonPath, "utf-8")) as SchemaTree;
      return { typeName, tree };
    });
    const tix = generateTixStubs(entries, sourceLabel);
    mkdirSync(dirname(outputTixPath), { recursive: true });
    writeFileSync(outputTixPath, tix);
    console.log(`Wrote ${outputTixPath} (${entries.length} types)`);
    return;
  }

  const [interfaceName, inputJsonPath, outputDtsPath, sourceLabel] = args;
  if (!interfaceName || !inputJsonPath || !outputDtsPath) {
    console.error("usage: gen-dts.ts <InterfaceName> <schema.json> <output.d.ts> [source-label]");
    exit(2);
  }

  const tree = JSON.parse(readFileSync(inputJsonPath, "utf-8")) as SchemaTree;
  const dts = generateDts(interfaceName, tree, sourceLabel ?? inputJsonPath);
  mkdirSync(dirname(outputDtsPath), { recursive: true });
  writeFileSync(outputDtsPath, dts);
  console.log(`Wrote ${outputDtsPath} (${Object.keys(tree).length} top-level fields)`);
}

if (import.meta.main) {
  main();
}
