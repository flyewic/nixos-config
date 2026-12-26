import type { HostSpec } from "../types/host.ts";
import { desktop } from "./desktop.ts";
import { laptopNvidia } from "./laptop-nvidia.ts";
import { laptop } from "./laptop.ts";
import { vm } from "./vm.ts";

export const hosts = {
  desktop,
  laptop,
  "laptop-nvidia": laptopNvidia,
  vm,
} satisfies Readonly<Record<string, HostSpec>>;
