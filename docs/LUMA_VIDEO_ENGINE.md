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
- Create: `POST /v1/generations`
- Poll: `GET /v1/generations/{id}`
- Download: use the returned output URL promptly; signed output URLs are temporary.
- Video model: `ray-3.2`
- Modes: text-to-video, image-to-video, multi-keyframe image-to-video, video edit, reframe, and extension where supported.
- Validate combinations of duration, resolution, HDR, start/end frames, and keyframes against the live provider schema. Do not assume every option can be combined.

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
