// Terminal file-link handler: Ctrl-click a code or Markdown file path in any
// terminal to open a live syntax-highlighted / rendered preview pane beside it.
import { run, openOverlay } from "herdr";

export async function handleLink(click) {
  const path = click?.link?.path;
  if (!path) return "pass";

  const previewProps = {
    path,
    line: click.link.line ?? null,
    column: click.link.column ?? null,
    machine: click.source?.machine ?? null,
  };

  if (click.source?.pane) {
    run("pane.split", {
      direction: "right",
      pane: click.source.pane,
      mod: "file-preview",
      props: previewProps,
    });
  } else {
    openOverlay({
      kind: "window",
      key: `file-preview-${path}`,
      width: 760,
      height: 620,
      mod: "file-preview",
      props: previewProps,
    });
  }
  return "handled";
}
