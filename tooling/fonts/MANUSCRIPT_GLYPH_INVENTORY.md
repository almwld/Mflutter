# MudabbirOld — manuscript glyph inventory and tracing plan

This document turns the selected hybrid direction into a glyph-by-glyph production plan. It deliberately does not treat the current procedural glyph generator as the final font.

## Locked visual source

Primary visual reference: David Collection, Copenhagen, accession 26/2003, Syrian Qur'anic parchment folio, first half of the 8th century, photographed by Richard Mortel on 29 June 2017.

- Wikimedia file and full metadata: https://commons.wikimedia.org/wiki/File:Parchment_leaf_from_a_copy_of_the_Quran_written_in_early_Kufic_script,_Syria,_early_8th_century,_ufa_in_AH_75_(695),_The_David_Collection,_Copenhagen_(35599513863).jpg
- Original image: https://upload.wikimedia.org/wikipedia/commons/4/48/Parchment_leaf_from_a_copy_of_the_Quran_written_in_early_Kufic_script%2C_Syria%2C_early_8th_century%2C_ufa_in_AH_75_%28695%29%2C_The_David_Collection%2C_Copenhagen_%2835599513863%29.jpg
- License: CC BY 2.0. Any copy or derivative must credit Richard Mortel, link the license, and state that modifications were made.
- Folio content: al-Shams 1–15 and the beginning of al-Layl.

Secondary comparison: British Library Or. 2165 (Ma'il/Hijazi, 8th century). Catalogue record: https://searcharchives.bl.uk/catalog/032-003309717. The British Library catalogue describes 121 vellum folios, 23–24 lines per page, black ink with red surah headings and verse/decade marks.

## Visual observations to preserve

The primary folio shows:
- A broad, horizontally advancing line rhythm and substantial dark strokes.
- Tall upright strokes interspersed with low, compressed bowls and short connecting runs.
- Uneven pen pressure and irregular contours; do not normalize into uniform geometric modules.
- Distinctive terminal shapes and variable letter width.
- Handwritten joins and spacing; word gaps are not mechanically uniform.
- Separate colored and black textual/recitation marks. These are not consonant dots and must not be indiscriminately deleted.

The Hijazi comparison is for ductus and natural slant only. Do not copy its full letter skeleton into the Kufic base. The intended result is an explicitly modern hybrid interpretation informed by these two references, not a claim to reproduce one historical hand.

## Unicode base-glyph inventory

Each base character requires a traced master outline and only the joining forms that Arabic shaping legitimately selects. The following list is the minimum inventory; extended Qur'anic signs are a separate layer.

| Unicode | Character | Joining behavior |
|---|---|---|
| U+0621 | ء | non-joining |
| U+0622–U+0625 | آ أ ؤ إ | right-joining |
| U+0626 | ئ | dual-joining |
| U+0627 | ا | right-joining |
| U+0628–U+062E | ب ت ث ج ح خ | dual-joining |
| U+062F–U+0630 | د ذ | right-joining |
| U+0631–U+0632 | ر ز | right-joining |
| U+0633–U+063A | س ش ص ض ط ظ ع غ | dual-joining |
| U+0641–U+0647 | ف ق ك ل م ن ه | dual-joining |
| U+0648 | و | right-joining |
| U+0649 | ى | right-joining |
| U+064A | ي | dual-joining |
| U+0671 | ٱ | right-joining |

The table is a Unicode coverage list, not a claim that all these characters appear on the single primary folio. Some forms require additional same-family manuscript folios before their outlines can be responsibly traced.

## Dotless treatment policy

- Remove only the consonant-identifying dot shapes from base letterforms where the target style requires dotless writing.
- Do not remove hamza, madda, alif-wasla, vowel marks, shadda, sukun, tanwin, verse separators, recitation signs, or manuscript-specific annotation marks.
- Keep annotations in a separately maintained glyph layer. Fallback fonts may render annotations only; they must never replace a missing historical base letter.
- Do not collapse visually similar dotless letters into the same Unicode mapping. Preserve the source text's Unicode characters and render their historical shapes as glyph alternates.

## Required glyph-form work

For every dual-joining letter: isolated, initial, medial, final.
For every right-joining letter: isolated and final.
For hamza and other non-joining marks: independent glyphs and correct mark attachment.
For lam-alif and other ligatures: add only after verifying the actual handwritten construction and shaping behavior.

Each traced glyph record must store:
- Unicode code point and glyph name.
- Source folio and crop coordinates.
- Joining class and contextual form.
- Outline path and advance width.
- Baseline, x-height, ascender/descender extents.
- Attribution/source note and whether the outline is a direct trace or an interpreted reconstruction.

## Production gate

Do not replace the prototype font in the shipped app until:
1. Every required base glyph has a documented source crop or a clearly labelled reconstruction.
2. Arabic shaping has been tested in all four joining contexts.
3. The Mushaf's complete Unicode text has no missing base glyphs.
4. Harakat and Qur'anic annotation marks remain visible and correctly positioned.
5. Representative pages are visually reviewed at phone size and high density.
6. A Qur'an text specialist reviews legibility and the distinction between dotless letterforms and recitation marks.

## Current status

Reference direction and inventory are documented. The existing `tooling/fonts/build_mudabbir_old.py` remains a procedural prototype; it has not yet been replaced by a historically traced outline set. No claim of historical fidelity or Qur'anic production readiness is made.


## Stage 2 — photographic review and traceability inventory (2026-12-24)

The processed working crop is 2680 × 3150 px, taken from the archival folio image at source-photo origin (x=500, y=250). The earlier 16-band set was overlapping and is superseded for review by 22 non-overlapping provisional bands. These bands are not final paleographic line segmentation: two bands cross the decorative separator, and the top/bottom bands touch the crop edges. They must not be interpreted as 22 confirmed text lines.

### Image observations and damage policy

- Several strokes are faded, abraded, interrupted by folds/stains, or hidden by reflected green light.
- Contrast enhancement reveals only signal already present in the photograph. It does not restore absent pigment.
- The green reflected-light stripe, red ornamental separator, circular markers, parchment folds, and border are retained rather than erased.
- No inpainting, generative completion, or guessed stroke continuation was used.
- The current crop supports preliminary inspection of visible stroke motifs, but not reliable Unicode assignment for every connected word fragment.

### Preliminary fragment register

Ten context-preserving fragments are recorded in `candidate_fragment_inventory.json` and `candidate_fragment_inventory.csv` in the stage-2 research package. Their IDs F001–F010 are photographic fragment IDs, not glyph names. Each record includes working-crop coordinates, original-photo coordinates, a morphology-only note, and a visibility assessment.

| Fragment IDs | Assessment | Permitted action |
|---|---|---|
| F001–F003 | Visible joined forms; some boundaries remain connected | Preserve context; do not split into glyphs without a verified boundary |
| F004–F006 | Visible or partly faded joined forms | Compare against another clear occurrence before reconstruction |
| F007–F009 | Partly abraded or joined clusters | Record surviving strokes only; no completed outline |
| F010 | Damaged horizontal body | Mark as damaged; do not complete missing ink |

No Unicode code point, joining form, or production outline has been assigned to these fragments. This is deliberate: the current photographic crop does not yet provide defensible isolated-glyph boundaries for them.

### Stage 2 deliverables

The stage-2 local research package contains:
- 22 non-overlapping provisional review bands and their source coordinates.
- A contact sheet for line-by-line visual inspection.
- A JSON/CSV fragment register with ten context-preserving examples.
- A README documenting crop limitations and non-generative processing.

The package is a research artifact and is not included in the app's font assets. Before actual vector tracing, obtain additional high-resolution folios from the same early-Kufic family for letters absent or damaged in this leaf. A missing form must remain marked `unattested` until a documented parallel is available.

### Current trace status

- Directly visible complete isolated glyph masters: **not yet approved**.
- Partially visible fragments: **10 registered for review; none promoted to glyph masters**.
- Fully missing/occluded strokes: **not reconstructed**.
- SVG/TTF production outlines from this folio: **not started**.
- Historical and Qur'anic production approval: **not granted**.
