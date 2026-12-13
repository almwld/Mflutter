# Luma Screen Experience Runtime

Mudabbir uses a shared, local Flutter motion runtime for its knowledge, tool,
cosmos, and conversation screens. This is UI animation at interaction time;
it does not render or play generated videos.

## Runtime

- `LumaScreenExperience` provides a consistent fade, short directional reveal,
  and restrained scale-in.
- `LumaMotionPreset` selects timing and movement by screen family:
  knowledge, cosmos, tool, or conversation.
- Each screen is wrapped at its navigation boundary. The runtime is reusable
  and does not require a separate animation implementation in every screen.
- Home tabs use the `enabled` flag so off-screen IndexedStack children do not
  consume their entrance animation before the user opens them.
- `RepaintBoundary` isolates the animated subtree.

## Fixed Quran/Mushaf exclusion

The primary Mushaf home and Quran reading surfaces are intentionally outside
this runtime. In particular, do not wrap or animate:

- the primary Mushaf home surface;
- the QCF Mushaf reader and its 15-line page geometry;
- Quran page/reader surfaces selected from the More screen;
- Quran source JSON, verse order, glyph/font layout, or page generation.

The Quran reader remains responsible for its own existing reading behavior.
The Luma runtime must never alter Quran text, QCF coordinates, line breaks,
page boundaries, or the original Kufi font.

## Extending to additional screens

When adding a screen, select a preset at its navigation entry point. Use
knowledge for explanatory content, cosmos for spatial/astronomical content,
tool for focused utilities, and conversation for chat/agent experiences.
Keep Quran/Mushaf presentation routes outside the wrapper.
