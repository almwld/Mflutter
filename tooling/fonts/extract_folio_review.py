#!/usr/bin/env python3
"""Prepare review crops from the licensed David Collection folio.

Usage:
  python tooling/fonts/extract_folio_review.py INPUT_IMAGE OUTPUT_DIR
Optional crop manifest: --regions tooling/fonts/folio_regions.json

This tool does not recognize letters, infer missing strokes, or generate glyph
outlines. It only produces reproducible review crops and a contact sheet.
"""
from __future__ import annotations
import argparse, json
from pathlib import Path
from PIL import Image, ImageOps, ImageEnhance, ImageDraw

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("input_image", type=Path)
    ap.add_argument("output_dir", type=Path)
    ap.add_argument("--regions", type=Path)
    args = ap.parse_args()
    im = Image.open(args.input_image).convert("RGB")
    args.output_dir.mkdir(parents=True, exist_ok=True)
    manifest = {
        "source_file": args.input_image.name,
        "source_dimensions": list(im.size),
        "processing": "original crop plus grayscale and contrast review; no inpainting or generative completion",
        "regions": []
    }
    regions = json.loads(args.regions.read_text("utf-8")) if args.regions else []
    for i, r in enumerate(regions, 1):
        name = r.get("id", f"region_{i:02d}")
        box = tuple(map(int, r["box"]))
        crop = im.crop(box)
        crop.save(args.output_dir / f"{name}_original.png")
        gray = ImageOps.grayscale(crop)
        gray = ImageEnhance.Contrast(gray).enhance(1.35)
        gray.save(args.output_dir / f"{name}_contrast.png")
        manifest["regions"].append({"id":name,"box":list(box),"files":[f"{name}_original.png",f"{name}_contrast.png"],"glyph_assignment":"unassigned"})
    (args.output_dir / "manifest.json").write_text(json.dumps(manifest,ensure_ascii=False,indent=2)+"\n","utf-8")
    print(f"Source: {im.width}x{im.height}; exported {len(regions)} explicitly defined regions to {args.output_dir}")
    print("No glyphs were inferred or traced.")
if __name__ == "__main__":
    main()
