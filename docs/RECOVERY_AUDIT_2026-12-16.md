# Mflutter three-month recovery audit

Audit date: 2026-12-16
Repository: almwld/Mflutter
Recovery branch: recovery/unified-three-months-2026-12-16
Base branch: main
Base SHA: 321ed2f400ffd71f139cf2b685014cfc625501b5

## Snapshot
- Remote branches returned: 98
- Pull requests returned in first page: 90
- Open pull requests in snapshot: 13
- Merged pull requests in snapshot: 51
- No existing branch was deleted.
- main was not modified.
- Recovery branch is an isolated integration workspace.

## Open pull requests requiring review
- #91 — Fix Uthmani Mushaf rendering and restore reader controls; head=fix/mushaf-render-controls; base=main; head_sha=d4277e15f3bb973a3fc8bfb60b3f56b5d7492d61; base_sha=321ed2f400ffd71f139cf2b685014cfc625501b5; updated=2026-12-15T20:33:49Z
- #90 — feat(sky): add immersive full-screen animated sky tracker; head=feat/sky-tracker-fullscreen-clean-integration; base=main; head_sha=3c89e489ef38d2244a9134969a87576bdaa965d7; base_sha=321ed2f400ffd71f139cf2b685014cfc625501b5; updated=2026-12-15T00:49:03Z
- #88 — Isolate Whisper GGML from Llama and verify ARM64 native libraries; head=fix/mudabbir-whisper-llama-ggml-isolation; base=feat/islamic-companion-luma-kufi-restoration; head_sha=0d9621f1243c5f5886567a030c3db6289b97fe87; base_sha=ecc4106866b52adc18021a0858c25cbc75a72021; updated=2026-12-15T00:02:23Z
- #87 — feat: Islamic Companion, Kufi restoration, Luma studio, and local AI streaming; head=feat/islamic-companion-luma-kufi-restoration; base=main; head_sha=ecc4106866b52adc18021a0858c25cbc75a72021; base_sha=a5a8afdc64d71f00a477de8be217c698320ee3e1; updated=2026-12-14T23:45:57Z
- #85 — feat(quran): replace fixed dot-matrix timeline with live engine; head=feat/quran-dot-matrix-engine; base=main; head_sha=ccc57bffe5703e44801ccb6d13e613e0189c97d3; base_sha=a5a8afdc64d71f00a477de8be217c698320ee3e1; updated=2026-11-03T22:40:57Z
- #84 — feat(ar): track aimed celestial objects and expand recitation catalog; head=feat/sky-atlas-aimed-object-ar-recitation-library; base=feat/sky-atlas-live-ephemeris-ci; head_sha=efc1a0eabf9de9e0c90c9b0e3aab40b79b8933c5; base_sha=ce789da34dc2349086d72e88393df55f79289c0f; updated=2026-10-31T20:30:54Z
- #81 — feat(sky): build calibrated interactive sky atlas with live ephemeris; head=feat/sky-atlas-live-ephemeris-ci; base=main; head_sha=ce789da34dc2349086d72e88393df55f79289c0f; base_sha=a5a8afdc64d71f00a477de8be217c698320ee3e1; updated=2026-10-31T20:11:56Z
- #82 — feat(motion): add intelligent local scene director; head=feat/intelligent-motion-director; base=main; head_sha=b5b9e9eb45e1a4821c6659c9cd615489f1b92d69; base_sha=a5a8afdc64d71f00a477de8be217c698320ee3e1; updated=2026-10-31T19:57:04Z
- #75 — feat: adaptive canvas and restore local GGUF answer generation; head=feat/mudabbir-screen-architecture-audit; base=main; head_sha=3131246ed4a096272e885b6c4241d1fd9dcde58e; base_sha=17ad3b37df29bf6d02355955348c49556aa4e2bc; updated=2026-10-31T17:44:59Z
- #78 — feat(quran): add custom font color picker to Mushaf pages; head=feat/mushaf-font-color-picker; base=main; head_sha=dddb61bc2150bf3b584f82efceb2552477799963; base_sha=a5a8afdc64d71f00a477de8be217c698320ee3e1; updated=2026-10-31T17:13:59Z
- #77 — feat: add XPBD biomechanics and soft-body contact runtime; head=feat/biomechanics-soft-body-engine; base=feat/mudabbir-screen-architecture-audit; head_sha=c30804f56d981e52075326448a3335c3881dd158; base_sha=9ac788c6f9463aea038d688d09c86325f69bf1d4; updated=2026-10-31T00:30:37Z
- #72 — perf(android): shrink release APK and cache native toolchain; head=ci/cache-android-ndk-r28c; base=main; head_sha=886647a19647c79bc02a5e3e8143a070866ccfe6; base_sha=b4da26a92110fba34a10030aa87995721b8ee7a4; updated=2026-10-27T02:19:53Z
- #4 — Add unified Quran engine with verified local-model synthesis; head=feat/mudabbir-unified-engine-core; base=main; head_sha=4ea3011c1dea0449f6521b49696c84f2f8e3cea3; base_sha=ee7980ae078047c288c0985b550f796aa29a40b8; updated=2026-10-09T02:36:26Z

## Known dependency and divergence risks
- PR #88 is based on PR #87, not main. Review/land #87 into the recovery branch first, then rebase or retarget #88.
- PR #78 (Mushaf font/color) is based on an older main snapshot and contains a broad 166-file change set. Do not merge wholesale; extract the verified Mushaf/font/color assets and their dependency changes.
- PR #75 and #77 are based on older architecture history and have very large historical divergence counts. Review file-level diffs and dependency overlap before integration.
- PRs #81 and #84 form a sky-atlas dependency chain; PR #84 is based on #81's branch.
- PR #91 has a Dart analysis failure and must not be merged until repaired and validated.
- PR #90 is a relatively isolated sky-tracker integration candidate; verify tests and build before merging.
- PR #85 and #82 have small feature diffs but require conflict and test review.
- PR #72 is behind main and modifies Android build configuration; cherry-pick only after checking current Gradle/NDK compatibility.

## Verified already merged work (selected)
- PR #73: Unicode Quran fallback and related stability changes (merged 2026-10-28).
- PR #63: reader controls toggle (merged 2026-10-26).
- PR #7 and #6: Mushaf crash/jank and render performance fixes (merged 2026-10-09).

## Integration order
1. Freeze main snapshot and preserve all original branches.
2. Fix and test the base Mushaf renderer on the recovery branch.
3. Extract only the required font assets and color-picker code from PR #78; verify licenses and font registration.
4. Integrate sky-atlas base (#81) before aimed-object extension (#84), after tests.
5. Integrate PR #87, then PR #88 after rebase; verify ARM64 native libraries and release APK.
6. Review motion/XPBD branches (#82/#77) independently and resolve shared architecture conflicts.
7. Integrate the sky tracker (#90) after verifying it does not duplicate #81/#84 functionality.
8. Run analyze, tests, release APK builds and artifact checks before opening a final PR to main.

## Important scope limitation
This is a snapshot of the first 100 branch and pull-request API results and a focused review of the currently open feature PRs. It is not proof that every commit from the full three-month history has been recovered. Continue paginating branches, PRs, and commit history before declaring recovery complete.
## Additional code-level finding
- PR #91 source `lib/presentation/screens/quran/mushaf_screen.dart` is structurally corrupted: the `_showTextColorPicker` method is cut off in the middle of a regular-expression literal and the page-theme picker body is inserted at that point. The file also contains duplicated method/build sections. This is a confirmed source defect, not merely an uncertain CI environment failure.
- The failed workflow run 49640447798 reports the build job failed during Analyze; no APK artifact was produced in that run.
- Current main already has page swipe navigation, `InteractiveViewer` zoom/pan infrastructure, page-theme selection, and a reader-controls visibility toggle. The missing color picker/intensity implementation is present only in the broken PR #91 branch / related unfinished branch work and must be reimplemented cleanly rather than copying the malformed file.
- The source branch `fix/mushaf-render-controls` declares `qcf_quran_lite: ^0.0.6` and adds `shared_preferences` for text color/intensity persistence. Verify lockfile and font package assets before adopting those dependency changes.
## Complete original branch-name inventory
- Original feature/work branches enumerated before recovery: 96.
- The two new safety branches created for this recovery are excluded from this inventory.

- `agent/cleanup-api-contracts`
- `audit/canonical-quran-source-validation`
- `chore/quran-musnad-data`
- `ci/cache-android-ndk-r28c`
- `ci/cancel-superseded-builds`
- `feat/agent-chat-import-any-gguf`
- `feat/agent-direct-verse-reference`
- `feat/automatic-quran-text-effects`
- `feat/automatic-quran-text-effects-main`
- `feat/ayah-style-reader-controls`
- `feat/biomechanics-soft-body-engine`
- `feat/cancellable-gguf-download`
- `feat/cancellable-gguf-download-current-main`
- `feat/device-capability-audit`
- `feat/dot-matrix-quran-cosmos`
- `feat/gazefusion-final`
- `feat/gazefusion-integrated-main`
- `feat/gazefusion-local-eye-tracking`
- `feat/gazefusion-rebased`
- `feat/gazefusion-refresh-main`
- `feat/intelligent-motion-director`
- `feat/islamic-companion-luma-kufi-restoration`
- `feat/local-gguf-runtime-staging`
- `feat/local-knowledge-hub-rebased`
- `feat/local-model-import-only`
- `feat/local-occult-knowledge-hub`
- `feat/local-search-honest-tfidf`
- `feat/local-storage-only-model-import`
- `feat/local-storage-only-model-import-rebased`
- `feat/mudabbir-adaptive-canvas-v2`
- `feat/mudabbir-central-local-core`
- `feat/mudabbir-fullscreen-animated-sky-tracker`
- `feat/mudabbir-screen-architecture-audit`
- `feat/mudabbir-unified-engine-core`
- `feat/mushaf-font-color-picker`
- `feat/navigation-searchable-directory`
- `feat/navigation-searchable-directory-current-main`
- `feat/quran-dot-matrix-engine`
- `feat/quran-wave-effects-rebased`
- `feat/real-labeled-training-dataset`
- `feat/resumable-gguf-model-download`
- `feat/sky-atlas-aimed-object-ar-recitation-library`
- `feat/sky-atlas-live-ephemeris`
- `feat/sky-atlas-live-ephemeris-ci`
- `feat/sky-atlas-optical-calibration`
- `feat/sky-tracker-fullscreen-clean-integration`
- `feat/smart-offline-lens`
- `feat/smart-offline-lens-rebased`
- `feat/super-agent-workspace-ui`
- `feat/termux-weight-evolution-lab`
- `feat/verified-local-gguf-final`
- `feat/verified-local-gguf-runtime`
- `feat/verified-local-model-runtime`
- `feat/zion-style-super-agents-assets`
- `fix/agent-controls-only-during-active-task`
- `fix/agent-knowledge-initialization`
- `fix/agent-task-cancellation`
- `fix/agent-task-cancellation-current-main`
- `fix/agent-training-requires-labeled-dataset`
- `fix/arabic-verse-reference-digits`
- `fix/avoid-quran-text-mutation-in-search`
- `fix/daily-streak-real-reading-activity`
- `fix/daily-streak-real-reading-activity-current-main`
- `fix/gaze-calibration-degenerate-samples`
- `fix/gaze-eye-quality-gating`
- `fix/gaze-eye-quality-gating-current-main`
- `fix/gguf-import-status-copy`
- `fix/gguf-memory-aware-loading`
- `fix/kufi-preserve-quran-text`
- `fix/kufi-preserve-quran-text-rebased`
- `fix/local-tflite-model-storage`
- `fix/localize-community-and-challenge-data`
- `fix/mudabbir-whisper-llama-ggml-isolation`
- `fix/mushaf-crash-and-jank`
- `fix/mushaf-render-controls`
- `fix/mushaf-render-performance`
- `fix/mushaf-script-visual-parity`
- `fix/navigation-orphaned-screens`
- `fix/on-device-training-runtime`
- `fix/quran-font-squares-dotless-kufi`
- `fix/quran-loader-sequential-order`
- `fix/quran-reference-specific-source-corrections`
- `fix/quran-search-text-priority`
- `fix/reading-progress-page-integrity`
- `fix/remove-hardcoded-blue-screens`
- `fix/serialize-local-gguf-generation`
- `fix/tflite-input-shape`
- `fix/tflite-output-semantics`
- `fix/tflite-rank-aware-inference`
- `fix/unified-theme-settings`
- `perf/chat-cache-quran-index`
- `perf/externalize-optional-assets`
- `perf/quran-loader-share-inflight-loads`
- `perf/quran-search-cache-and-diacritics`
- `perf/smart-lens-cached-quran-index`
- `test/full-quran-word-index-audit`

## Branch review coverage
- The full original branch-name inventory above was enumerated.
- All 13 currently open PR heads were compared against current main; the open PR dependency/divergence summary is recorded above.
- Not every one of the other 84 branch tips has yet received an individual commit-range/file-diff review. Preserve them and continue a branch-by-branch audit before final consolidation.