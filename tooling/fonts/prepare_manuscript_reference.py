#!/usr/bin/env python3
"""Download and prepare a verified early-Kufic manuscript reference folio.

This creates research crops only. It does not segment glyphs or generate font
outlines; all letter identification and tracing require human review.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import time
import urllib.parse
import urllib.request
from pathlib import Path

import numpy as np
from PIL import Image, ImageEnhance, ImageFilter, ImageOps

FILE_TITLE = (
    "Parchment leaf from a copy of the Quran written in early Kufic script, "
    "Syria, early 8th century, ufa in AH 75 (695), The David Collection, "
    "Copenhagen (35599513863).jpg"
)
SOURCE_PAGE = "https://commons.wikimedia.org/wiki/File:" + urllib.parse.quote(FILE_TITLE.replace(" ", "_"), safe="(),_-'")
COMMONS_API = "https://commons.wikimedia.org/w/api.php"
SPECIAL_FILE = "https://commons.wikimedia.org/wiki/Special:FilePath/" + urllib.parse.quote(FILE_TITLE)
FALLBACK_URLS = [
    "https://upload.wikimedia.org/wikipedia/commons/4/48/"
    "Parchment_leaf_from_a_copy_of_the_Quran_written_in_early_Kufic_script"
    "%2C_Syria%2C_early_8th_century%2C_ufa_in_AH_75_%28695%29%2C_The_David_"
    "Collection%2C_Copenhagen_%2835599513863%29.jpg",
]
EXPECTED_SHA1 = "849f734baf0cd70f1998ffcf7b0081d0df85383f"
ATTRIBUTION = (
    "Richard Mortel, photograph of David Collection accession 26/2003, "
    "CC BY 2.0. Cropped/processed for research; no endorsement implied."
)
USER_AGENT = "MudabbirOld-Manuscript-Research/2.0 (GitHub Actions; educational font research)"


def request_bytes(url: str) -> bytes:
    req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT, "Accept": "image/jpeg,*/*"})
    with urllib.request.urlopen(req, timeout=120) as response:
        return response.read()


def resolve_commons_original() -> str:
    params = urllib.parse.urlencode({
        "action": "query", "format": "json", "formatversion": "2",
        "titles": "File:" + FILE_TITLE, "prop": "imageinfo", "iiprop": "url",
    })
    payload = json.loads(request_bytes(COMMONS_API + "?" + params))
    pages = payload.get("query", {}).get("pages", [])
    if not pages or "imageinfo" not in pages[0]:
        raise RuntimeError("Commons API did not return original image information")
    return pages[0]["imageinfo"][0]["url"]


def download_verified(path: Path) -> str:
    urls = []
    try:
        urls.append(resolve_commons_original())
    except Exception as exc:
        print(f"Commons API resolver unavailable: {exc}")
    urls.extend([SPECIAL_FILE, *FALLBACK_URLS])
    errors = []
    for url in dict.fromkeys(urls):
        for attempt in range(3):
            try:
                data = request_bytes(url)
                if not data.startswith(bytes.fromhex("ffd8ff")):
                    raise RuntimeError("response is not a JPEG image")
                digest = hashlib.sha1(data).hexdigest()
                if digest != EXPECTED_SHA1:
                    raise RuntimeError(f"SHA-1 mismatch: {digest}")
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_bytes(data)
                print(f"Downloaded and SHA-1 verified {len(data)} bytes from {url}")
                return url
            except Exception as exc:
                errors.append(f"{url} (attempt {attempt + 1}): {exc}")
                time.sleep(2 ** attempt)
    raise RuntimeError("All source download methods failed:\n" + "\n".join(errors))


def line_bands(image: Image.Image) -> list[tuple[int, int]]:
    arr = np.asarray(ImageOps.grayscale(image), dtype=np.uint8)
    ink_density = (arr < 112).mean(axis=1)
    smooth = np.convolve(ink_density, np.ones(13) / 13, mode="same")
    active = smooth > 0.010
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
    merged: list[list[int]] = []
    for top, bottom in bands:
        if merged and top - merged[-1][1] < 22:
            merged[-1][1] = bottom
        else:
            merged.append([top, bottom])
    return [(a, b) for a, b in merged if b - a >= 22]


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--output", default="tooling/fonts/reference_work/david_early_kufic")
    parser.add_argument("--source", default="tooling/fonts/reference_work/david_folio.jpg")
    args = parser.parse_args()
    output, source = Path(args.output), Path(args.source)
    downloaded_from = download_verified(source)

    original = Image.open(source).convert("RGB")
    width, height = original.size
    if (width, height) != (4000, 3923):
        raise RuntimeError(f"Unexpected source dimensions: {width}x{height}")
    box = (round(width * 0.105), round(height * 0.055),
           round(width * 0.895), round(height * 0.865))
    writing = original.crop(box)
    output.parent.mkdir(parents=True, exist_ok=True)
    writing.save(output.with_suffix(".writing-area.png"))

    scale = min(1.0, 2400 / writing.width)
    working = writing.resize(
        (round(writing.width * scale), round(writing.height * scale)),
        Image.Resampling.LANCZOS,
    ) if scale < 1 else writing.copy()
    gray = ImageOps.grayscale(working)
    gray = ImageEnhance.Contrast(gray).enhance(1.35).filter(ImageFilter.MedianFilter(size=3))
    output.mkdir(parents=True, exist_ok=True)

    records = []
    for index, (top, bottom) in enumerate(line_bands(gray), start=1):
        pad = max(8, round((bottom - top) * 0.14))
        y0, y1 = max(0, top - pad), min(gray.height, bottom + pad)
        name = f"line-{index:02d}.png"
        gray.crop((0, y0, gray.width, y1)).save(output / name)
        records.append({"line": index, "crop": name, "y_start": y0,
                        "y_end": y1, "height": y1 - y0, "review_required": True})

    manifest = {
        "source_page": SOURCE_PAGE, "downloaded_from": downloaded_from,
        "source_image_sha1": EXPECTED_SHA1, "attribution": ATTRIBUTION,
        "license": "CC BY 2.0",
        "license_url": "https://creativecommons.org/licenses/by/2.0/",
        "folio": "David Collection, Copenhagen, accession 26/2003",
        "date": "first half of 8th century CE",
        "photographer": "Richard Mortel", "original_dimensions": [width, height],
        "writing_area_box": list(box), "line_count_detected": len(records),
        "line_crops": records,
        "warning": (
            "These are automated line crops only, not glyph segmentation, "
            "letter identification, or validated font outlines. Manual "
            "calligraphic review and tracing are mandatory."
        ),
    }
    (output / "manifest.json").write_text(
        json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    print(f"Prepared {len(records)} line crops in {output}")


if __name__ == "__main__":
    main()
