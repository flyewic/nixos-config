import type { FlatpakAppConfig } from "../../types/services.ts";

export const flatpak = {
  packages: ["org.gtk.Gtk3theme.adw-gtk3-dark"],
  filesystems: ["xdg-config/gtk-3.0:ro", "xdg-config/gtk-4.0:ro"],
  update: {
    onActivation: false,
    auto: {
      enable: true,
      onCalendar: "weekly",
    },
  },
} satisfies FlatpakAppConfig;
