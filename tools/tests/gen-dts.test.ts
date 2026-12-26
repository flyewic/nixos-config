import { describe, expect, test } from "bun:test";
import { generateDts, renderType, type SchemaTree } from "../src/gen-dts.ts";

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

  test("generates typed interface with optional defaults, required fields, and JSDoc", () => {
    const tree: SchemaTree = {
      width: {
        kind: "option",
        optional: false,
        readOnly: false,
        description: "Horizontal resolution in pixels.",
        type: { kind: "primitive", value: "number" },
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
    expect(dts).toContain('readonly vrr?: "off" | "always" | null;');
    expect(dts).toContain("readonly keyboard?: {");
    expect(dts).toContain("readonly layout?: string;");
  });
});
