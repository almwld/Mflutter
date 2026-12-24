#!/usr/bin/env python3
"""Prepare line-level reference crops from the CC BY 2.0 David Collection folio.

This is a research/preparation tool, not an automatic font tracer. It deliberately
does not turn thresholded pixels into glyph outlines: manuscript letterforms
must be reviewed and traced by a calligraphy-aware designer.
"""
from __future__ import annotations

import argparse
import json
import urllib.request
from pathlib import Path

import numpy as np
from PIL import Image, ImageOps, ImageEnhance, ImageFilter

SOURCE_URL = (
    "https://upload.wikimedia.org/wikipedia/commons/4/48/"
    "Parchment_leaf_from_a_copy_of_the_Quran_written_in_early_Kufic_script"
    "%2C_Syria%2C_early_8th_century%2C_ufa_in_AH_75_%28695%29%2C_The_David_"
    "Collection%2C_Copenhagen_%2835599513863%29.jpg"
)
SOURCE_PAGE = (
    "https://commons.wikimedia.org/wiki/File:"
    "Parchment_leaf_from_a_copy_of_the_Quran_written_in_early_Kufic_script,"
    "_Syria,_early_8th_century,_ufa_in_AH_75_(695),_The_David_Collection,"
    "_Copenhagen_(35599513863).jpg"
)
ATTRIBUTION = (
    "Richard Mortel, photograph of David Collection accession 26/2003, "
    "CC BY 2.0; source image cropped and processed for research."
)


def download(path: Path) -> None:
    if path.exists() and path.stat().st_size > 1_000_000:
        return
    request = urllib.request.Request(
        SOURCE_URL,
        headers={"User-Agent": "MudabbirOld manuscript research tool/1.0"},
    )
    with urllib.request.urlopen(request, timeout=90) as response:
        payload = response.read()
    if len(payload) < 1_000_000:
        raise RuntimeError(f"Unexpectedly small source image: {len(payload)} bytes")
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(payload)


def line_bands(image: Image.Image) -> list[tuple[int, int]]:
    gray = ImageOps.grayscale(image)
    arr = np.asarray(gray, dtype=np.uint8)
    # Dark ink estimate. A conservative threshold avoids most parchment texture.
    ink = arr < 112
    density = ink.mean(axis=1)
    smooth = np.convolve(density, np.ones(13) / 13, mode="same")
    active = smooth > 0.010
    # Merge tiny gaps between glyphs, but not the larger inter-line gaps.
    bands: list[tuple[int, int]] = []
    start = None
    for i, flag in enumerate(active):
        if flag and start is None:
            start = i
        elif not flag and start is not None:
            if i - start >= 16:
                bands.append((start, i))
            start = None
    if start is not None and len(active) - start >= 16:
        bands.append((start, len(active)))
    # Join adjacent fragments split by small gaps; discard rules and ornaments.
    merged: list[list[int]] = []
    for a, b in bands:
        if merged and a - merged[-1][1] < 22:
            merged[-1][1] = b
        else:
            merged.append([a, b])
    return [(a, b) for a, b in merged if b - a >= 22]


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--output", default="tooling/fonts/reference_work/david_early_kufic")
    parser.add_argument("--source", default="tooling/fonts/reference_work/david_folio.jpg")
    args = parser.parse_args()
    output = Path(args.output)
    source = Path(args.source)
    download(source)

    original = Image.open(source).convert("RGB")
    width, height = original.size
    # Exclude the outer parchment border and frame; retain the manuscript's
    # actual writing area. These are normalized coordinates for this folio.
    box = (
        round(width * 0.105),
        round(height * 0.055),
        round(width * 0.895),
        round(height * 0.865),
    )
    writing = original.crop(box)
    writing.save(output.with_suffix(".writing-area.png"))

    # Make line segmentation reproducible while retaining a clean grayscale
    # reference crop for manual review.
    scale = min(1.0, 2400 / writing.width)
    if scale < 1:
        working = writing.resize(
            (round(writing.width * scale), round(writing.height * scale)),
            Image.Resampling.LANCZOS,
        )
    else:
        working = writing.copy()
    gray = ImageOps.grayscale(working)
    gray = ImageEnhance.Contrast(gray).enhance(1.35)
    gray = gray.filter(ImageFilter.MedianFilter(size=3))
    output.mkdir(parents=True, exist_ok=True)

    bands = line_bands(gray)
    records = []
    for index, (top, bottom) in enumerate(bands, start=1):
        pad = max(8, round((bottom - top) * 0.14))
        y0, y1 = max(0, top - pad), min(gray.height, bottom + pad)
        crop = gray.crop((0, y0, gray.width, y1))
        crop.save(output / f"line-{index:02d}.png")
        records.append({
            "line": index,
            "crop": f"line-{index:02d}.png",
            "y_start": y0,
            "y_end": y1,
            "height": y1 - y0,
            "review_required": True,
        })

    manifest = {
        "source_page": SOURCE_PAGE,
        "source_image": SOURCE_URL,
        "attribution": ATTRIBUTION,
        "license": "CC BY 2.0",
        "folio": "David Collection, Copenhagen, accession 26/2003",
        "date": "first half of 8th century CE",
        "original_dimensions": [width, height],
        "writing_area_box": list(box),
        "line_count_detected": len(records),
        "line_crops": records,
        "warning": (
            "Automated line crops are only an index for human inspection. "
            "They are not glyph segmentation, letter identification, or "
            "validated font outlines."
        ),
    }
    (output / "manifest.json").write_text(
        json.dumps(manifest, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    print(f"Prepared {len(records)} manuscript line crops in {output}")


if __name__ == "__main__":
    main()
