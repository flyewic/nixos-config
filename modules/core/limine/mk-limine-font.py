#!/usr/bin/env python3
"""Rasterize a monospace TTF/OTF font into a raw 8x16 CP437 bitmap font for Limine."""

import sys
from PIL import Image, ImageDraw, ImageFont

# CP437 control-range display glyphs (0x00..0x1f and 0x7f), matching VGA BIOS ROM.
CP437_LOW = [
    " ", "☺", "☻", "♥", "♦", "♣", "♠", "•",
    "◘", "○", "◙", "♂", "♀", "♪", "♫", "☼",
    "►", "◄", "↕", "‼", "¶", "§", "▬", "↨",
    "↑", "↓", "→", "←", "∟", "↔", "▲", "▼",
]

WIDTH = 8
HEIGHT = 16


def cp437_char(code: int) -> str:
    if code < 0x20:
        return CP437_LOW[code]
    if code == 0x7F:
        return "⌂"
    return bytes([code]).decode("cp437")


def render_glyph(font: ImageFont.FreeTypeFont, ch: str, baseline_y: int) -> bytes:
    img = Image.new("L", (WIDTH, HEIGHT), 0)
    draw = ImageDraw.Draw(img)
    # Render antialiased then threshold for balanced stroke weight at 8x16.
    draw.text((0, baseline_y), ch, font=font, fill=255, anchor="ls")
    rows = bytearray(HEIGHT)
    for y in range(HEIGHT):
        byte = 0
        for x in range(WIDTH):
            if img.getpixel((x, y)) >= 110:
                byte |= 1 << (7 - x)
        rows[y] = byte
    return bytes(rows)


def main() -> None:
    if len(sys.argv) != 3:
        sys.exit(f"usage: {sys.argv[0]} <font.ttf> <out.bin>")
    ttf_path, out_path = sys.argv[1], sys.argv[2]

    # Pick the largest pixel size whose advance width fits within 8px.
    font = ImageFont.truetype(ttf_path, size=13)
    # Baseline at y=12 leaves 3px below for descenders (g, j, p, q, y) and 1px top margin.
    baseline_y = 12

    out = bytearray()
    for code in range(256):
        out.extend(render_glyph(font, cp437_char(code), baseline_y))

    assert len(out) == 256 * HEIGHT
    with open(out_path, "wb") as f:
        f.write(out)


if __name__ == "__main__":
    main()
