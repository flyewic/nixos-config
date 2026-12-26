import type { DenHostConfig } from "../../tools/generated/den-host.d.ts";

export type HostSpec = DenHostConfig & {
  readonly hostName: string;
};
