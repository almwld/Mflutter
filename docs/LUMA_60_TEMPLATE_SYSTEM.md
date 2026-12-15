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

## Runtime ownership

- `LumaController` owns the selected template, visibility and quality tier.
- Existing Flutter routes remain the source of truth for navigation and domain
  behavior.
- Rive and Lottie are Flutter-native renderers for interactive vector and
  timeline animation assets.
- luma.gl is a browser GPU renderer and must run only inside a dedicated,
  local-asset WebView surface. It must not replace the Flutter application shell.
- A physics profile in the catalogue is a routing contract only. It does not
  claim that a physics solver is installed or connected. The existing Mudabbir
  solver must be inspected and integrated separately.

## Verified reusable animation components

The first asset import is now present locally:

- Lottie favorite icon: `assets/luma/lottie/favorite.json`
- Lottie page indicator: `assets/luma/lottie/page_indicator.json`
- Lottie tab transition: `assets/luma/lottie/tab_transition.json`
- Rive icon collection: `rive_animated_icon 2.1.1` (50+ bundled interactive icons)

The three Lottie files are from the MIT-licensed `spemer/lottie-animations-json`
repository. The Rive icon package is MIT-licensed and retains the upstream
animator credits. Their provenance is recorded in
`assets/luma/asset_manifest.json` and `assets/luma/LICENSES.md`.

These are reusable UI motion components and icon interactions. They are not
miscounted as 60 completed full-screen templates.

## Asset import and completion status

The catalogue currently defines 60 screen-template slots. The `assetImported`
flag is intentionally false for every entry until a real `.riv`, Lottie
`.json`, or luma.gl scene asset is imported, its origin and license are
recorded, and the asset is verified in the app. A registry entry is not counted
as a completed animation asset.

Do not copy assets from an asset marketplace without checking the individual
asset license and attribution requirements. Prefer official sample assets or
explicitly redistributable open-source assets. Keep source URL, author,
license, and local asset path in the asset manifest.

## Performance policy

- High: richer Rive/Lottie detail, only for visible routes.
- Balanced: bounded animation and moderate redraw rate.
- Low: reduce particles, simplify shaders, and suspend idle loops.
- Power save: stop continuous GPU animation; respond only to user interaction.
- Dispose or pause the WebView scene when its route is hidden.
- Measure frame time, memory, thermal state and dropped frames on Moto G Play
  2024 before enabling GPU scenes broadly.
- Prefer WebGL2 for the first Android compatibility pass. Probe WebGPU
  independently; do not assume adapter-list order selects WebGL2 first.
- On WebView creation or shader failure, fall back to the existing Flutter
  screen without blocking navigation.

## Current implementation boundary

This change adds the 60-entry catalogue, central controller, dependency
foundation and regression tests. It does **not** claim that 60 animation files
have been imported, that the luma.gl WebView bundle is built, or that the
physics solver is connected. Those steps require verified source assets and
device/CI validation.
