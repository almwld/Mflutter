# MudabbirOld historical design reference

## Selected direction

A hybrid early-manuscript display face: early Kufic as the structural basis (broad horizontal rhythm, angular joins, elongated terminals), tempered by the more fluid and slightly inclined ductus visible in early Hijazi writing. This is a design synthesis, not a claim that a single historical script had this exact hybrid form.

## Primary visual reference

- Object: Qur'anic parchment folio, Syria, first half of the 8th century.
- Collection: The David Collection, Copenhagen, accession 26/2003.
- Photograph: Richard Mortel, 29 June 2017.
- Wikimedia Commons file: https://commons.wikimedia.org/wiki/File:Parchment_leaf_from_a_copy_of_the_Quran_written_in_early_Kufic_script,_Syria,_early_8th_century,_ufa_in_AH_75_(695),_The_David_Collection,_Copenhagen_(35599513863).jpg
- Original scan: 4000 × 3923 pixels.
- License: CC BY 2.0. Attribution required; adaptations must be identified as adaptations.
- The leaf contains Surah al-Shams 1–15 and the beginning of al-Layl. It is a real early-Kufic manuscript leaf, not a modern font specimen.

## Secondary comparison references

- British Library Or. 2165, Ma'il/Hijazi Qur'an, 8th century:
  https://commons.wikimedia.org/wiki/File:Page_from_the_Ma%E2%80%99il_Qur%E2%80%99an_(BL_Or_2165,_f.76v).jpg
- The David Collection early-Kufic folio, accession 26/2003, alternate photograph:
  https://commons.wikimedia.org/wiki/File:Parchment_leaf_from_a_copy_of_the_Quran_written_in_early_Kufic_script,_Syria,_early_8th_century,_ufa_in_AH_75_(694),_The_David_Collection,_Copenhagen_(36239419192).jpg
- Metropolitan Museum discussion of the early Kufic/Tashkent folio and its surviving Hijazi traits:
  https://resources.metmuseum.org/resources/metpublications/pdf/Masterpieces_from_the_Department_of_Islamic_Art_in_The_Metropolitan_Museum_of_Art.pdf#page=42

## Glyph-construction requirements

1. Trace master outlines from manuscript letter specimens; do not synthesize letters from generic rectangles or a common geometric skeleton.
2. Build distinct isolated, initial, medial and final forms only where the manuscript ductus supports joining. Preserve right-joining-only behavior for the relevant Arabic letters.
3. Preserve manuscript-specific proportions, stroke modulation, baseline behavior, slant, counters, terminals and irregularities. Avoid mechanically uniform stroke widths.
4. Remove consonant-differentiating dots from the base glyph artwork. Do not remove Qur'anic vocalization, recitation marks, verse signs or other annotation layers.
5. Add contextual alternates and ligatures only when supported by manuscript evidence and safe for Unicode text shaping.
6. Validate glyph coverage and shaping against the full Arabic Unicode repertoire used by the Mushaf data. Never silently substitute another font for missing Qur'anic base letters.
7. Keep annotation glyphs in a separately controlled layer/font fallback. A fallback must not replace the historical base letterforms.
8. Test real Qur'anic passages, line breaks, joining, mark placement, and small-screen rendering before declaring the font production-ready.

## Important limitation

A single folio does not contain every Arabic letter in every joining position. It is a style reference, not a complete alphabet specimen. The font must be built by collecting and tracing additional folios from the same manuscript family and comparing them with the Hijazi reference. Until that work is complete, the existing procedural generator remains a prototype and must not be described as a historically faithful or production-ready Qur'anic font.
