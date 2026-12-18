# Giant Agent local AI runtime migration

## Scope

This migration brings the local GGUF inference behavior into مُدَبِّر's existing
Agent Console without creating a second native model owner.

## Runtime ownership

- `LocalGgufRuntimeService` remains the single owner of model import, private
  storage, GGUF header checks, llama.cpp loading, generation, cancellation and
  unloading.
- The existing `llama_flutter_android` plugin supplies the Android native
  llama.cpp bridge. Giant Agent's separate `LlamaBridge` JNI library is not
  copied into this app: shipping both bridges would create competing native
  model lifecycles and duplicate large native builds.
- Model generations now pass through one FIFO queue. A second caller waits for
  the active native generation instead of touching the same mutable context.
  Model import, load and unload are rejected while generations are queued.
- Native output tokens are forwarded to the Agent Console as they arrive. The
  visible answer is explicitly labelled as local generation in progress and
  is replaced by the completed answer when generation ends.
- Cancelling an Agent task continues to call the shared nucleus stop method,
  which interrupts the currently active llama.cpp generation.

## Existing local-first safeguards retained

- GGUF files are copied into app-private storage and checked before load.
- A successful native load, not a file extension or header alone, is required
  before the app reports that local inference is available.
- Context size is reduced conservatively when RAM information is unavailable
  or the device is constrained.
- Qur'anic evidence is retrieved from the app's local corpus and passed to the
  generator separately from the question. Generated prose is labelled as
  generated and does not replace the source verses.
- If the model is absent or generation fails, the app reports the failure and
  returns the locally retrieved evidence report; it does not fabricate a
  successful model response.

## Not included in this phase

Giant Agent's offline Arabic voice stack (Whisper.cpp ASR, Nabra/sherpa-onnx
TTS, and its native microphone AEC/VAD bridge) is a separate native integration.
It is intentionally not represented as migrated here. It requires dedicated
model installation, Android plugin compatibility work, microphone permission
and lifecycle handling, and emulator plus physical-device verification.


## Offline Arabic voice stack migration

The voice implementation is now being ported from Giant Agent rather than
re-created:

- `LocalSpeechRecognitionService` runs the pinned multilingual Whisper
  Base model through `flutter_whisper` and consumes the app-owned
  16 kHz mono PCM16 WAV capture bridge.
- `LocalArabicTtsService` runs the pinned Nabra 82M INT8 model through
  `sherpa_onnx`, with a persistent worker isolate and bounded Arabic
  utterance chunking.
- `VoiceOutputService` preserves offline-only Android TTS fallback
  rules; the chat screen uses the local Nabra path for spoken replies.
- The Android capture bridge is ported from Giant Agent with conditional AEC,
  noise suppression, automatic gain control, communication audio routing,
  20 ms energy VAD and app-cache WAV output.
- CI downloads the model artifacts at build time, verifies SHA-256 (and the
  Whisper byte count), compresses/packages them as APK assets, and extracts
  them into app-private storage on first use. Runtime inference is offline;
  no model weights are committed to Git.
- `tool/patch_flutter_whisper.py` applies the known upstream WAV decoder,
  JNI symbol, soname and ABI fixes needed by the Android plugin.

The current migration is not considered validated until the CI build and
native library/model checks pass, followed by Whisper Arabic transcription
and Nabra playback on physical Android hardware. The chat integration currently
uses push-to-finish recording; it does not claim full-duplex barge-in.
