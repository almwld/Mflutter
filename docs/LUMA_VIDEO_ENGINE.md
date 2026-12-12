# Luma-style intelligent video engine

## Product intent

Build a guided video-production workflow inspired by Luma's agentic creative process. Do not present it as a direct copy of Luma or imply that the provider is free.

## Pipeline

1. **Brief analysis** — normalize the user's request into subject, setting, style, motion, camera, lighting, duration, aspect ratio, and constraints.
2. **Shot plan** — create a scene list and storyboard; let the user review and approve before paid generation.
3. **Reference preparation** — accept optional user-selected images and map them to start/end frames or multi-keyframe anchors. Never upload private media without explicit consent.
4. **Provider adapter** — call Luma Ray 3.2 from a trusted backend only. The mobile app must never contain the provider API key.
5. **Async generation lifecycle** — persist provider job ID and local project ID; support queued, running, succeeded, failed, and cancelled states. Poll with bounded backoff or accept signed webhooks; make submission idempotent to prevent duplicate charges.
6. **Review and iteration** — preview output, allow reframe/edit/extend when supported, and preserve prompt, references, settings, and version history.
7. **Delivery** — download output to app-managed storage, validate media type/size, and offer export/share.

## Provider capability map

Use the current Luma Agents API documentation as the source of truth:
- API base URL: `https://agents.lumalabs.ai/v1`.
- Create: `POST /generations` (returns a generation ID and initial state).
- Poll: `GET /generations/{id}` until `completed` or `failed`.
- Download: use `assets[].url` / returned output URL promptly; presigned output URLs are temporary (the guide currently documents one-hour validity).
- Video model: `ray-3.2`.
- Modes: text-to-video and image-to-video (`type: video`), multi-keyframe guidance, video edit (`video_edit`), and reframe (`video_reframe`). Extend by anchoring to a prior generation where supported.
- Current documented standard durations are `5s` and `10s`; resolutions include `360p`, `540p`, `720p`, and `1080p`. Confirm the live schema before exposing options.
- Multi-keyframe requests require a parallel `keyframe_indexes` array. The documented API schema allows up to 64 keyframes; indexes must be unique and within the output frame range. Keyframes cannot be combined with start/end frame or loop fields.
- HDR, 10-second duration, loop, and start/end-frame combinations have provider-side restrictions. Validate combinations against the live schema rather than assuming all options can be combined.
- Status values documented by the API are `queued`, `processing`, `completed`, and `failed`.

## Cost, safety, and privacy

- Retrieve current account pricing/credit availability from the backend before submission; show an estimate and require confirmation.
- Treat provider errors, timeouts, and unknown job status as recoverable states; do not submit a second paid job automatically after an ambiguous timeout.
- Store API credentials only in backend secrets.
- Ask before uploading a source image/video to the provider.
- Provide deletion for uploaded references and generated project assets where the provider supports it.
- Keep local trimming, ordering, storyboard editing, and preview tools usable without paid generation.
- Do not send Quran text or devotional content to video generation by default.

## Suggested backend contract

- `POST /api/video/projects` — create a project and save the approved brief.
- `POST /api/video/projects/{projectId}/generations` — idempotent generation request; returns local job ID and cost estimate/charge status.
- `GET /api/video/jobs/{jobId}` — read normalized state and progress.
- `POST /api/video/jobs/{jobId}/cancel` — cancel where provider supports it.
- `GET /api/video/projects/{projectId}` — restore project, shots, references, and generation history.

These are proposed application endpoints, not existing endpoints. Implement and secure them on the backend before enabling paid generation in the app.


## Official references

- [Luma Agents API overview](https://docs.agents.lumalabs.ai/guides/)
- [Ray 3.2 video generation](https://docs.agents.lumalabs.ai/guides/videos/generation/)
- [Generation create endpoint](https://docs.agents.lumalabs.ai/api/resources/generations/methods/create/)
- [Video capabilities](https://docs.agents.lumalabs.ai/guides/videos/)
