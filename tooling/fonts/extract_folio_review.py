#!/usr/bin/env python3
"""Create auditable review crops from the David Collection early-Kufic folio.

Usage:
  python tooling/fonts/extract_folio_review.py INPUT_IMAGE OUTPUT_DIR --regions REGIONS.json

REGIONS.json is an array of objects: [{"id":"folio_area_01","box":[x0,y0,x1,y1]}].
Coordinates are pixels in the unmodified source image. This utility performs
only deterministic cropping and a grayscale/contrast viewing aid. It does not
detect letters, remove damage, infer missing ink, or create glyph outlines.
"""
from __future__ import annotations
import argparse
import hashlib
import json
from pathlib import Path
from PIL import Image, ImageOps, ImageEnhance, ImageDraw

def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("input_image", type=Path)
    ap.add_argument("output_dir", type=Path)
    ap.add_argument("--regions", type=Path, required=True,
                    help="JSON list of explicit pixel rectangles; no automatic glyph detection")
    args = ap.parse_args()

    source_bytes = args.input_image.read_bytes()
    source_sha256 = hashlib.sha256(source_bytes).hexdigest()
    im = Image.open(args.input_image).convert("RGB")
    regions = json.loads(args.regions.read_text("utf-8"))
    if not isinstance(regions, list) or not regions:
        raise SystemExit("regions must be a non-empty JSON array of explicit rectangles")

    args.output_dir.mkdir(parents=True, exist_ok=True)
    manifest = {
        "source_file": args.input_image.name,
        "source_dimensions_px": list(im.size),
        "source_sha256": source_sha256,
        "processing": [
            "unaltered RGB crop",
            "grayscale plus fixed contrast factor 1.35 for inspection only"
        ],
        "prohibited_operations": ["inpainting", "generative_completion", "automatic_letter_assignment"],
        "regions": []
    }
    thumbs = []
    seen_ids: set[str] = set()
    for index, region in enumerate(regions, 1):
        name = region.get("id", f"region_{index:02d}")
        if not name.replace("_", "").replace("-", "").isalnum():
            raise SystemExit(f"invalid region id: {name!r}")
        if name in seen_ids:
            raise SystemExit(f"duplicate region id: {name!r}")
        seen_ids.add(name)
        box = region.get("box")
        if not isinstance(box, list) or len(box) != 4:
            raise SystemExit(f"{name}: box must be [x0,y0,x1,y1]")
        x0, y0, x1, y1 = map(int, box)
        if not (0 <= x0 < x1 <= im.width and 0 <= y0 < y1 <= im.height):
            raise SystemExit(f"{name}: rectangle {box} is outside source bounds {im.size}")
        crop = im.crop((x0, y0, x1, y1))
        original_name = f"{name}_original.png"
        review_name = f"{name}_contrast.png"
        crop.save(args.output_dir / original_name)
        review = ImageEnhance.Contrast(ImageOps.grayscale(crop)).enhance(1.35)
        review.save(args.output_dir / review_name)
        thumbs.append((name, review.copy()))
        manifest["regions"].append({
            "id": name, "box_xyxy_px": [x0, y0, x1, y1],
            "files": [original_name, review_name],
            "glyph_assignment": None, "trace_status": "not_traced"
        })

    cell_w, cell_h, label_h = 360, 240, 32
    cols = 3
    rows = (len(thumbs) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * cell_w, rows * (cell_h + label_h)), "white")
    draw = ImageDraw.Draw(sheet)
    for i, (name, thumb) in enumerate(thumbs):
        thumb.thumbnail((cell_w - 12, cell_h - 12))
        x = (i % cols) * cell_w
        y = (i // cols) * (cell_h + label_h)
        sheet.paste(thumb.convert("RGB"), (x + (cell_w-thumb.width)//2, y + (cell_h-thumb.height)//2))
        draw.text((x + 8, y + cell_h + 6), name, fill="black")
    sheet.save(args.output_dir / "contact_sheet.jpg", quality=92)
    (args.output_dir / "manifest.json").write_text(
        json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    print(f"Source: {im.width}x{im.height}; exported {len(thumbs)} review regions.")
    print("No letter identification, glyph tracing, or missing-ink reconstruction was performed.")

if __name__ == "__main__":
    main()
