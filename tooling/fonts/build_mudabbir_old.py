#!/usr/bin/env python3
"""Fail-closed production gate for MudabbirOld.

The former version generated generic geometric placeholder glyphs. Those shapes
were not traced from a manuscript and must never be rebuilt or shipped as the
historical MudabbirOld face.

This command intentionally refuses to emit a TTF until the approved manuscript
master outlines, per-glyph metrics, contextual forms, and mark anchors exist.
See:
  tooling/fonts/MANUSCRIPT_GLYPH_INVENTORY.md
  tooling/fonts/folio_source_manifest.json
  tooling/fonts/glyph_design_registry.json

No fallback font is generated here. No glyph geometry is synthesized.
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
REGISTRY = ROOT / "tooling/fonts/glyph_design_registry.json"
MASTERS = ROOT / "tooling/fonts/masters"
REQUIRED_FORMS = {"isolated", "initial", "medial", "final"}


def main() -> int:
    if not REGISTRY.is_file():
        print(f"ERROR: missing glyph registry: {REGISTRY}", file=sys.stderr)
        return 2

    registry = json.loads(REGISTRY.read_text(encoding="utf-8"))
    glyphs = registry.get("glyphs", [])
    if not glyphs:
        print("ERROR: glyph registry contains no glyph records.", file=sys.stderr)
        return 2

    missing: list[str] = []
    for item in glyphs:
        codepoint = item.get("codepoint", "").upper().replace("U+", "")
        joining = item.get("joining_class")
        forms = ("isolated", "final") if joining == "right" else (
            ("isolated",) if joining == "non" else tuple(sorted(REQUIRED_FORMS))
        )
        for form in forms:
            master = MASTERS / f"uni{codepoint}.{form}.svg"
            if not master.is_file():
                missing.append(master.relative_to(ROOT).as_posix())

    print("MudabbirOld production build blocked.")
    print("The former procedural geometry builder has been disabled because its")
    print("placeholder shapes were not manuscript traces.")
    print(f"Registered Unicode records: {len(glyphs)}")
    print(f"Missing approved SVG masters: {len(missing)}")
    if missing:
        for path in missing[:20]:
            print(f"  - {path}")
        if len(missing) > 20:
            print(f"  ... and {len(missing) - 20} more")
    print("No TTF was written. Add reviewed source-backed SVG masters and their")
    print("metrics/anchors before implementing or enabling font compilation.")
    return 2


if __name__ == "__main__":
    raise SystemExit(main())
