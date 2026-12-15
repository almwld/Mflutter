# Luma Screen Experience Runtime

Mudabbir uses a shared local Flutter motion runtime for knowledge, tools,
cosmos, and conversation screens. This is UI animation at interaction time;
it does not render or play generated videos.

## Runtime

- `LumaScreenExperience` provides a consistent fade, short directional reveal,
  and restrained scale-in.
- `LumaMotionPreset` selects timing and movement by screen family. Template
  metadata can refine the preset, including orbital, particle, fluid, graph,
  conversation, and adaptive-card interaction profiles.
- The More screen staggers non-Quran entries and applies a restrained press
  response. The LUMA gallery exposes all 60 reusable presets, saves a
  selected preset per existing screen in SharedPreferences, and applies it
  when that screen is opened or when a mounted tab restores its selection.
- Home tabs use the `enabled` flag so off-screen IndexedStack children do not
  consume their entrance animation before the user opens them.
- `RepaintBoundary` isolates the animated subtree.
- The Star Sky screen can switch between the default Flutter star painter and
  an opt-in local luma.gl GPU starfield. If WebView or GPU initialization fails,
  the Flutter painter remains available.

## Fixed Quran/Mushaf exclusion

The primary Mushaf home and Quran reading surfaces are intentionally outside
this runtime. In particular, do not wrap or animate:

- the primary Mushaf home surface;
- the QCF Mushaf reader and its 15-line page geometry;
- Quran page/reader surfaces selected from the More screen;
- Quran word explorer and recitation routes;
- Quran source JSON, verse order, glyph/font layout, or page generation.

The Quran reader remains responsible for its own existing reading behavior.
The Luma runtime must never alter Quran text, QCF coordinates, line breaks,
page boundaries, or the original Kufi font.

## Content motion

- `LumaReveal` animates individual content blocks with a short fade, lift and
  scale reveal. The More screen uses bounded stagger delays.
- `LumaPressMotion` adds a subtle press response to non-Quran destination
  cards while preserving their existing InkWell navigation and hit-testing.
- Both primitives honor the platform's reduced-motion accessibility setting.
- Lottie and Rive components are used only where a verified local asset or
  bundled package asset is available; the absence of a full-screen asset does
  not prevent the screen from using its metadata-driven motion profile.

## Extending the runtime

When adding a screen, register its screen path and default template ID in
`LumaTemplateCatalog`. Use the gallery's screen-path resolver for nested
routes. Keep Quran/Mushaf presentation routes outside the wrapper and preserve
their original text, fonts, and page geometry.
