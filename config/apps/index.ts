import type { AppsConfig } from "../types/apps.ts";
import { agents } from "./agents/default.ts";
import { fuzzel } from "./desktop/fuzzel.ts";
import { noctalia } from "./desktop/noctalia.ts";
import { zed } from "./editors/zed.ts";
import { rigg } from "./gaming/rigg.ts";
import { flatpak } from "./services/flatpak.ts";
import { starship } from "./shells/starship.ts";
import { alacritty } from "./terminals/alacritty.ts";
import { foot } from "./terminals/foot.ts";
import { ghostty } from "./terminals/ghostty.ts";
import { kitty } from "./terminals/kitty.ts";

export const apps = {
  zed,
  noctalia,
  alacritty,
  foot,
  ghostty,
  kitty,
  fuzzel,
  starship,
  agents,
  rigg,
  flatpak,
} satisfies AppsConfig;
