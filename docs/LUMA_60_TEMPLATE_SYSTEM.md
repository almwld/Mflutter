# LUMA 60-template experience system

## Scope

The 60 entries in `LumaTemplateCatalog` are assigned to screens that already
exist in Mudabbir. They do not create 60 new navigation destinations and they
do not replace screen business logic.

The catalogue deliberately excludes all Mushaf/Quran reader routes, including
QCF page rendering and Quran reader/index surfaces. The two non-reader verse
card experiences are marked `preserveSourceText`: animation may affect the
surrounding card, never the verse text, glyphs, line breaks, page geometry, or
source data.

## Six template families

| Family | Slots | Existing screen areas |
|---|---:|---|
| Astronomy and cosmic exploration | 10 | Star sky, planets, zodiac, cosmic services, elements |
| Abjad and symbolic knowledge | 10 | Abjad calculator, letters, numbers, knowledge explorer, comparison |
| Islamic knowledge cards | 10 | Divine names, insight, miracles, Islamic companion, verse cards |
| AI and agent experiences | 10 | Chat, agents, agent console, local AI, nucleus, sovereign hub, training |
| Community and personalization | 10 | Community, challenges, leaderboard, favorites, profile, stats, appearance and settings |
| Tools and exploration | 10 | Search, technology explorer, AR lens, gaze calibration, video studio, home and support |

## Runtime and selection

- `LumaController` owns the active visible route, quality tier, and selected
  template for each screen.
- The 60-template gallery is available from More → “قوالب LUMA - 60 تجربة”.
  Selecting a card assigns that template to its mapped screen; the choice is
  stored in SharedPreferences and restored on later launches. The global motion
  quality (high, balanced, low, or power-save) is persisted as well.
- The catalogue maps 60 template definitions to 41 existing screen files.
  Multiple presets may target the same screen; one is selected at a time.
- `LumaScreenExperience` exposes a per-screen Fixed/LUMA switch. Fixed mode
  displays the original route unchanged. LUMA mode takes over the entire visible
  canvas with an opaque template stage while the original route remains offstage
  to preserve its state. The selected interaction profile drives touch trails,
  orbital/knowledge feedback, and template-specific motion.
- Templates whose renderer is `lumaGl` mount the local GPU scene inside the
  full-canvas LUMA stage. Physics profile selects the particle,
  knowledge-network, or liquid scene; the bundled Lottie composition remains
  the fallback if the GPU surface cannot initialize.
- Existing Flutter routes remain the source of truth for navigation and domain
  behavior. Their state is retained offstage during LUMA mode and restored when
  the user returns to Fixed mode. Screens supply actual live state through
  screen-specific LUMA content adapters; template artwork is not a substitute
  for domain data or working controls.
- Each gallery card previews its own bundled Lottie vector composition. The
  preview is selected per template rather than reusing one shared glyph as the
  only visual. The actual route retains its existing content and domain logic.
- Particle, knowledge-network and orbital overlays use the VIRIX-derived
  `VrixJoltPhysicsSceneService` adapter over `just_jolt` 0.1.0. The adapter owns
  native world creation, fixed-step accumulation, rigid-body shapes, collision
  events, active transforms, ray/overlap queries and joint lifecycle. LUMA
  creates dynamic sphere bodies and static bounds; orbital bodies are linked
  to a fixed anchor with Jolt distance joints, and knowledge nodes use distance
  joints. Fluid now uses the separately ported native tetrahedral XPBD/FEM
  engine in `packages/luma_soft_body`, with pinned PositionBasedDynamics and
  Eigen dependencies, a C++17 Android arm64 library, and a Dart FFI adapter.
  The membrane is a 5×4×2 tetrahedral volume with four anchored top corners;
  its exposed boundary triangles are projected into the LUMA overlay. The
  original Dart XPBD fluid lattice remains the fallback when native FFI cannot
  load.
- Rive and Lottie remain Flutter-native renderers. The imported favorite
  Lottie animation is used in the empty Favorites state; the Rive icon adapter
  is used for the Star Sky close control.
- luma.gl is hosted inside a dedicated local-asset WebView surface. Templates
  marked `lumaGl` select one of three procedural GPU scenes: particle/nebula
  field, knowledge-node lattice, or liquid wave surface. WebGL2 and WebGPU use
  scene-specific fragment shaders; the active physics profile selects the
  scene within the opaque LUMA stage. Star Sky retains its CustomPainter fallback
  when GPU initialization fails.

## Verified reusable animation components

The first asset import is present locally:

- Lottie favorite icon: `assets/luma/lottie/favorite.json`
- Lottie page indicator: `assets/luma/lottie/page_indicator.json`
- Lottie tab transition: `assets/luma/lottie/tab_transition.json`
- Rive icon collection: `rive_animated_icon 2.1.1` (50+ bundled interactive icons)

The three Lottie files are from the MIT-licensed
`spemer/lottie-animations-json` repository. The Rive icon package is
MIT-licensed and retains the upstream animator credits. The page-indicator animation is used under selected non-Mushaf navigation tabs; the Mushaf tab stays static. Their provenance is
recorded in `assets/luma/asset_manifest.json` and
`assets/luma/LICENSES.md`.

These are reusable UI motion components and icon interactions. They are not
miscounted as 60 completed full-screen animation assets.

## Asset completion boundary

The catalogue defines 60 reusable presets and now bundles 60 separate,
original vector compositions. Their geometry families, layering, color palettes
and motion timing vary by template. The compositions are motion/preview assets;
they do not by themselves constitute 60 complete domain-specific screens.
Those screens still reuse 41 existing route files and their original business
logic.

Do not copy assets from an asset marketplace without checking the individual
asset license and attribution requirements. Prefer official sample assets or
explicitly redistributable open-source assets. Keep source URL, author,
license, and local asset path in the asset manifest.

## Performance policy

- High: richer Rive/Lottie detail, only for visible routes.
- Balanced: bounded animation and moderate redraw rate.
- Low: reduce particles, simplify shaders, and suspend idle loops.
- Power save: stop continuous GPU animation; respond only to user interaction.
- GPU scenes are selected by active `lumaGl` templates and own the visible
  LUMA canvas; the fixed route remains offstage. Keep quality controls available
  to suspend continuous rendering on constrained devices.
- Dispose or pause the WebView scene when its route is hidden.
- Measure frame time, memory, thermal state and dropped frames on Moto G Play
  2024 before enabling GPU scenes broadly.
- Prefer WebGL2 for the first Android compatibility pass. WebGPU remains a
  fallback backend and has its own shader variants; device compatibility still
  needs confirmation on target hardware.
- On WebView creation or shader failure, fall back to the Flutter starfield
  without blocking navigation.

## Local GPU bundle

The Android release workflow builds the local WebView bundle before Flutter packages assets:

```sh
npm install --prefix tool/luma_scene --no-audit --no-fund
npm run build --prefix tool/luma_scene
flutter pub get
flutter build apk --release --split-per-abi --target-platform android-arm64
```

Vite writes the generated entry point and chunks into `assets/luma_scene/`,
which is the local Flutter asset directory loaded by `LumaGpuSceneView`.

## Physics integration boundary

A physics profile in the catalogue is a routing and presentation contract.
Particle, knowledge-network, and orbital overlays use the VIRIX-derived native
Jolt world adapter on FFI-capable devices. Fluid uses the native tetrahedral
XPBD/FEM body from `packages/luma_soft_body`; `luma_xpbd_simulation.dart`
remains the Dart fallback when native loading is unavailable. All scene tickers
respect reduced-motion and power-save settings. Native Jolt is declared
directly by the app (`just_jolt` 0.1.0; Dart SDK 3.11 or newer) and enabled
through the `just_jolt` build hook
(`hooks.user_defines.just_jolt.build: true`). Conditional FFI imports preserve
the fallback path on platforms without native support. The fluid overlay now creates a shared Jolt rigid-body scene and a
membrane-edge contact proxy. Jolt begin/end contact events are converted into
persistent XPBD unilateral vertex contacts; after each XPBD step, accumulated
reaction forces are converted to point impulses and returned to the contacting
dynamic Jolt body, including angular response. The bridge accepts a scene-local
coordinate resolver so the same path can later be attached to ARCore/world
transforms. This is the first live bidirectional rigid/soft coupling path; the
contact proxy is a bounded membrane-edge approximation, not yet a deforming
triangle-mesh collider for the full surface. The repository snapshot still has
no checked-in Android host directory, so APK packaging/runtime loading must be
confirmed in the project's actual host workflow; no build was run here.


## Native soft-body package port

The original VIRIX package was ported into the local Flutter plugin
`packages/luma_soft_body`. It retains the upstream C++ solver source and C ABI
symbols, FFI contracts, fixed-step accumulator, point targets, unilateral
contacts, friction and reaction-force reads. The Android plugin packages
`libvrix_soft_body.so` for arm64-v8a. PositionBasedDynamics is pinned to
`10a70bc146a97873dc3c8fef372f5217e010542e` (MIT); Eigen is pinned to 3.4.0
(MPL-2.0). Notices and the PBD license are included beside the package.
The native soft-body solver is not a fluid solver; the LUMA fluid preset uses
it as a deformable volumetric membrane, with the existing Dart XPBD lattice as
a compatibility fallback. Android runtime loading and native compilation have
not been verified because no build was run.
