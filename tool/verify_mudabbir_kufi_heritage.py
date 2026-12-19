#!/usr/bin/env python3
"""Structural validation for the generated Mudabbir Kufi Heritage font."""
from pathlib import Path
from fontTools.ttLib import TTFont

font_path = Path(__file__).resolve().parents[1] / "assets/fonts/MudabbirKufiHeritage.ttf"
if not font_path.is_file() or font_path.stat().st_size < 20_000:
    raise SystemExit(f"Missing or implausibly small font: {font_path}")

font = TTFont(font_path, recalcBBoxes=False, recalcTimestamp=False)
cmap = font.getBestCmap()
required = (
    list(range(0x0621, 0x063A + 1))
    + list(range(0x0641, 0x064A + 1))
    + list(range(0x064B, 0x065F + 1))
    + [0x0670, 0x0640, 0x060C, 0x061B, 0x061F]
)
missing = [f"U+{cp:04X}" for cp in required if cp not in cmap]
if missing:
    raise SystemExit("Missing essential Arabic glyph mappings: " + ", ".join(missing))
if "GSUB" not in font or "GPOS" not in font:
    raise SystemExit("Arabic shaping tables GSUB/GPOS are required")
if len(font.getGlyphOrder()) < 250:
    raise SystemExit("Unexpectedly small glyph set")
if font["OS/2"].usWeightClass < 800:
    raise SystemExit("Heritage display face must remain extra-bold/black")
print(
    "Mudabbir Kufi Heritage validation passed: "
    f"{len(font.getGlyphOrder())} glyphs, {len(cmap)} Unicode mappings, "
    "Arabic letters and harakat present, GSUB/GPOS present."
)
