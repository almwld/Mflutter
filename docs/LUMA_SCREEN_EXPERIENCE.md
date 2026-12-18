# LUMA Screen Experience Runtime

Mudabbir exposes two independent presentation modes on each supported
knowledge/tool screen:

- **Fixed**: the existing Flutter screen is displayed normally.
- **LUMA**: the selected LUMA template owns the complete visible content
  canvas. The fixed route is kept offstage so its state can be restored, but
  its text, widgets, and hit targets are not painted or interactive.

The floating LUMA control switches modes for the current screen. The selection
is stored per screen in SharedPreferences and restored on later launches.
Switching back returns to the original screen state without recreating its
domain data or losing in-progress input.

## The 60-template system

\`LumaTemplateCatalog\` contains 60 existing template definitions mapped to 41
existing screen files. These are presentation presets, not 60 new navigation
routes. Each preset selects its own asset, renderer, physics profile,
interaction profile, and quality tier. The gallery can assign a different
preset to a screen; that choice is persisted independently from its display
mode.

The LUMA canvas is opaque. It uses a full-screen dark scene surface, the
selected template's own motion composition, and a moving point/line field.
Orbital and fluid profiles add their matching procedural motion; \`lumaGl\`
profiles mount the local GPU scene with the template asset as a fallback.
Jolt and XPBD overlays are enabled only for the selected template's physics
profile. Motion feedback is layered around the scene without stealing input
from its content.

A screen may provide \`lumaContent\` to render data through a template-specific
presentation. The original \`child\` remains offstage while LUMA is active.
Screens must map their own live domain state into \`lumaContent\`; do not display
a screenshot of the fixed UI or silently claim that a generic title card is a
complete data-driven adaptation.

## Motion and interaction

- The base visual language uses layered \`CustomPainter\` rendering, animated
  points and connecting lines, subtle depth, and touch-responsive trails.
- Orbital templates add elliptical paths and moving bodies.
- Fluid templates add flowing wave bands and may use the XPBD surface.
- Knowledge templates emphasize connected nodes and relationships.
- GPU templates use local WebGL/WebGPU scenes through the dedicated WebView.
- Lottie compositions remain per-template motion assets, not substitutes for
  screen data or domain logic.
- All motion respects the OS reduced-motion setting and the selected quality
  tier. Power-save stops continuous animation; low quality reduces scene
  density; hidden routes must not retain active scene work.

## Screen and data boundaries

The 60-template catalogue covers 41 existing screen paths. The 40
interactive/knowledge routes expose the per-screen Fixed/LUMA switch and keep
their original route state offstage while the LUMA composition is visible. The
Splash screen is a one-shot boot transition rather than a user-operated screen,
so its `splash_transition` preset remains a lifecycle asset and is not exposed
through the per-screen switch.

Screen-specific adapters pass live route state and controls for the calculator
and knowledge tools, chat and agent workspace, profile and local progress,
settings, video storyboard, and AR/gaze camera experiences. Star Sky's own
GPU-backed star scene is the LUMA visual content; its close/navigation action is
also exposed inside the LUMA composition. The primary Mushaf, QCF reader, Quran
indexes, recitation and other canonical Quran reading surfaces remain outside
the replacement mode. The Daily Verse and Great Verses card experiences must
preserve their canonical source text exactly; motion may decorate their
surroundings only and must not rewrite verse text, glyphs, line breaks, page
geometry, or source data.

Keep navigation, search, controls, service calls, and domain state in their
existing screen owners. When implementing a screen-specific LUMA composition,
pass its actual state into \`lumaContent\`; never fabricate data to fill a scene.

## Motion reference

The earlier \`StarTrackerBlock\` demonstrates the project's established motion
language: layered celestial painting, RepaintBoundary isolation, sensor-aware
parallax, selectable nodes, and small stateful interactions. Its clock and
sensor streams are continuous; it is not a documented 60-second presentation
player. Reuse its visual and interaction techniques where appropriate without
misrepresenting its lifecycle or astronomy output.

## Performance

- High: richer scene detail for the visible route only.
- Balanced: bounded animation and moderate redraw density.
- Low: reduce particles and simplify procedural effects.
- Power save: stop continuous GPU and painter loops; retain tap responses.
- Dispose or pause GPU scenes when the route is hidden.
- Validate frame time, memory, thermal state and dropped frames on target
  hardware before claiming a device-specific frame rate.
