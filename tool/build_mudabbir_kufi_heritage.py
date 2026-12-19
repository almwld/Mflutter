#!/usr/bin/env python3
"""Generate the Mudabbir Kufi Heritage experimental font from Noto Kufi Arabic.
The build keeps upstream shaping tables and applies the project's geometric cut.
Run: python3 tool/build_mudabbir_kufi_heritage.py
"""
from pathlib import Path
from fontTools.ttLib import TTFont
import subprocess

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/fonts/MudabbirKufiHeritage.ttf"
candidates = [
    Path("/usr/share/fonts/truetype/noto/NotoKufiArabic-Black.ttf"),
    Path("/usr/share/fonts/truetype/noto/NotoKufiArabic-Bold.ttf"),
]
src = next((p for p in candidates if p.exists()), None)
if src is None:
    match = subprocess.run(["fc-match", "-f", "%{file}", "Noto Kufi Arabic:style=Black"],
                           check=True, capture_output=True, text=True).stdout.strip()
    src = Path(match)
if not src.is_file():
    raise SystemExit("Noto Kufi Arabic source font not found; install fonts-noto-core.")

font = TTFont(src)
glyf, cmap = font["glyf"], font.getBestCmap()
arabic_names = {name for cp, name in cmap.items()
                if 0x0600 <= cp <= 0x06FF or 0x0750 <= cp <= 0x077F
                or 0x08A0 <= cp <= 0x08FF or 0xFB50 <= cp <= 0xFEFF}
arabic_names.update(name for name in font.getGlyphOrder()
                    if name.startswith(("uniFE", "uniFB", "uni06", "uni07", "uni08")))
changed = 0
for name in list(arabic_names):
    if name not in glyf:
        continue
    glyph = glyf[name]
    if glyph.isComposite():
        glyph.expand(glyf)
    if not hasattr(glyph, "coordinates") or not glyph.numberOfContours:
        continue
    points = []
    for index, (x, y) in enumerate(glyph.coordinates):
        xx, yy = x * 1.075, y * 0.985
        xx, yy = round(xx / 32) * 32, round(yy / 32) * 32
        if abs(y) > 180 and index % 7 == 3:
            xx += 8 if x >= 0 else -8
        points.append((int(xx), int(yy)))
    glyph.coordinates = type(glyph.coordinates)(points)
    changed += 1
for name in arabic_names:
    if name in font["hmtx"].metrics:
        advance, lsb = font["hmtx"].metrics[name]
        font["hmtx"].metrics[name] = (int(advance * 1.055), int(lsb * 1.04))
names = {1:"Mudabbir Kufi Heritage", 2:"Regular",
         3:"Mudabbir Kufi Heritage 1.2; manuscript geometric cut",
         4:"Mudabbir Kufi Heritage", 6:"MudabbirKufiHeritage",
         16:"Mudabbir Kufi Heritage", 17:"Regular"}
for record in font["name"].names:
    if record.nameID in names:
        try:
            record.string = names[record.nameID].encode(record.getEncoding())
        except Exception:
            record.string = names[record.nameID].encode("utf-16-be")
font["head"].fontRevision = 1.2
font["OS/2"].usWeightClass = 900
font["OS/2"].sTypoAscender = max(font["OS/2"].sTypoAscender, 1100)
font["OS/2"].usWinAscent = max(font["OS/2"].usWinAscent, 1250)
font["OS/2"].usWinDescent = max(font["OS/2"].usWinDescent, 450)
font.recalcBBoxes = True
font.recalcTimestamp = False
OUT.parent.mkdir(parents=True, exist_ok=True)
font.save(OUT)
check = TTFont(OUT)
assert "GSUB" in check and "GPOS" in check
assert len(check.getGlyphOrder()) > 700 and len(check.getBestCmap()) > 250
print(f"Generated {OUT}: {len(check.getGlyphOrder())} glyphs, "
      f"{len(check.getBestCmap())} cmap entries, {changed} Arabic outlines processed.")
