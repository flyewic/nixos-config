import { describe, expect, test } from "bun:test";
import { generateDts, generateTixStubs, renderTixType, renderType, type SchemaTree } from "../src/gen-dts.ts";

describe("gen-dts", () => {
  test("renders primitives, enums, nullOr, lists, and records", () => {
    expect(renderType({ kind: "primitive", value: "boolean" }, "")).toBe("boolean");
    expect(renderType({ kind: "enum", values: ["off", "on-demand", "always"] }, "")).toBe(
      '"off" | "on-demand" | "always"',
    );
    expect(
      renderType({ kind: "nullOr", elem: { kind: "enum", values: ["off", "always"] } }, ""),
    ).toBe('"off" | "always" | null');
    expect(renderType({ kind: "list", elem: { kind: "primitive", value: "number" } }, "")).toBe(
      "readonly number[]",
    );
    expect(renderType({ kind: "record", elem: { kind: "primitive", value: "string" } }, "")).toBe(
      "Readonly<Record<string, string>>",
    );
  });

  test("parenthesizes nested lists so TS1354 cannot occur", () => {
    expect(
      renderType({ kind: "list", elem: { kind: "list", elem: { kind: "unknown" } } }, ""),
    ).toBe("readonly (readonly unknown[])[]");
    expect(
      renderType(
        {
          kind: "list",
          elem: { kind: "union", members: [{ kind: "primitive", value: "string" }, { kind: "primitive", value: "number" }] },
        },
        "",
      ),
    ).toBe("readonly (string | number)[]");
  });

  test("flattens nested unions and deduplicates nullOr members", () => {
    const nested = {
      kind: "union" as const,
      members: [
        {
          kind: "union" as const,
          members: [
            { kind: "primitive" as const, value: "string" as const },
            { kind: "unknown" as const },
          ],
        },
        { kind: "primitive" as const, value: "string" as const },
      ],
    };
    expect(renderType(nested, "")).toBe("string | unknown");

    const nullOverNullOr = {
      kind: "nullOr" as const,
      elem: {
        kind: "nullOr" as const,
        elem: { kind: "primitive" as const, value: "string" as const },
      },
    };
    expect(renderType(nullOverNullOr, "")).toBe("string | null");
    expect(renderType({ kind: "nullOr", elem: { kind: "unknown" } }, "")).toBe("unknown");
  });

  test("generates typed interface with optional defaults, readOnly outputs, and JSDoc", () => {
    const tree: SchemaTree = {
      width: {
        kind: "option",
        optional: false,
        readOnly: false,
        description: "Horizontal resolution in pixels.",
        type: { kind: "primitive", value: "number" },
      },
      computedOut: {
        kind: "option",
        optional: false,
        readOnly: true,
        description: "Read-only computed output.",
        type: { kind: "primitive", value: "string" },
      },
      vrr: {
        kind: "option",
        optional: true,
        readOnly: false,
        description: null,
        type: { kind: "nullOr", elem: { kind: "enum", values: ["off", "always"] } },
      },
      keyboard: {
        kind: "namespace",
        fields: {
          layout: {
            kind: "option",
            optional: true,
            readOnly: false,
            description: "XKB layout.",
            type: { kind: "primitive", value: "string" },
          },
        },
      },
    };

    const dts = generateDts("TestHost", tree, "test");
    expect(dts).toContain("export type TestHost = {");
    expect(dts).toContain("/** Horizontal resolution in pixels. */");
    expect(dts).toContain("readonly width: number;");
    expect(dts).toContain("readonly computedOut?: string;");
    expect(dts).toContain('readonly vrr?: "off" | "always" | null;');
    expect(dts).toContain("readonly keyboard?: {");
    expect(dts).toContain("readonly layout?: string;");

    const tix = generateTixStubs([{ typeName: "TestHost", tree }], "test");
    expect(tix).toContain("type TestHost = {");
    expect(tix).toContain("width: int | float,");
    expect(tix).toContain("vrr: string | null,");
    expect(tix).toContain("...");
  });

  test("renderTixType maps enums, lists, records, unions, and nullOr cleanly", () => {
    expect(renderTixType({ kind: "enum", values: ["a", "b"] }, "")).toBe("string");
    expect(renderTixType({ kind: "list", elem: { kind: "primitive", value: "string" } }, "")).toBe("[string]");
    expect(renderTixType({ kind: "record", elem: { kind: "primitive", value: "boolean" } }, "")).toBe("{ _: bool }");
    expect(
      renderTixType(
        {
          kind: "union",
          members: [
            { kind: "primitive", value: "string" },
            { kind: "union", members: [{ kind: "primitive", value: "string" }, { kind: "primitive", value: "boolean" }] },
          ],
        },
        "",
      ),
    ).toBe("string | bool");
    expect(renderTixType({ kind: "nullOr", elem: { kind: "unknown" } }, "")).toBe("any");
  });
});
