import type { IdentityConfig } from "../tools/generated/identity.d.ts";

type DeepRequired<T> = {
  readonly [K in keyof T]-?: NonNullable<T[K]> extends readonly unknown[]
    ? T[K]
    : NonNullable<T[K]> extends Record<string, unknown>
      ? DeepRequired<NonNullable<T[K]>>
      : T[K];
};

export default {
  username: "flye",
  stateVersion: "26.05",
  timeZone: "Europe/Stockholm",
  git: {
    name: "flyewic",
    email: "22092995+flyewic@users.noreply.github.com",
  },
  keyboard: {
    layout: "us",
    variant: "",
  },
  adminAuthorizedKeys: [],
} satisfies DeepRequired<IdentityConfig>;
