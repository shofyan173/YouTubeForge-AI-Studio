# YouTubeForge AI Studio

Cross-platform, offline-first workspace for producing YouTube content on Android and Windows.

## Project status

**Foundation stage — not production-ready yet.** The current app is an initial responsive shell with 14 module entry points. Production workflows, persistence, AI integrations, the media pipeline, and export engine are not implemented yet.

## Target platforms

- Android 8.0 (API 26) and newer, subject to plugin compatibility validation.
- Windows 10 64-bit and newer.

## Agreed product scope

1. AI Script Studio
2. Storyboard Studio
3. Image Studio
4. Voice Studio
5. Motion Studio
6. Video Editor
7. Subtitle Studio
8. Audio Studio
9. Thumbnail Studio
10. Export Studio
11. Project Manager
12. AI Provider Manager
13. Character Studio (male and female; fictional characters and authorized real-person references)
14. Product Advertisement Studio

## Engineering principles

- Offline-first project management, editing, and supported local rendering.
- Cloud AI is optional; no silent paid fallback or hidden charges.
- Users provide their own provider API keys. Keys must never be committed to source control.
- Optional local models are user-installed; no forced first-run model download.
- Keep original media untouched; exports go to a separate destination.
- Clear progress, cancellation, recoverable errors, and autosave.
- Project packages must support transfer between Android and Windows.
- Respect licensing for images, music, fonts, voices, and generated assets.
- Do not fabricate factual claims in documentary, educational, news, or product advertising scripts.

## Planned technical direction

Flutter for shared UI and application shell; SQLite for structured local data; platform-specific Android/Windows media adapters; FFmpeg-based media processing where licensing and platform packaging are validated. AI capabilities will use provider adapters so script, image, speech, transcription, and video generation can be configured independently.

The final media stack is subject to compatibility, licensing, performance, and device testing before it is locked.

## Build and test

GitHub Actions workflows are being established. The first CI run validates the Flutter shell and test suite; it is not a release build of the complete product.

## Release deliverables

- `AIYouTubeContentStudio.apk`
- `AIYouTubeContentStudio-Windows-Setup.exe`
- `AIYouTubeContentStudio-Source.zip`
- GitHub Actions workflows and user guide

These deliverables will only be marked complete after implementation and end-to-end testing.
