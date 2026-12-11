# YouTubeForge AI Studio

Cross-platform, offline-first workspace for producing YouTube content on Android and Windows.

## Project status

**Early implementation stage — not production-ready.** AI script generation (OpenAI/Gemini), local project storage, media import, basic storyboard editing, and portable project-package import/export are implemented in initial form. The remaining production modules and media engines are still under development.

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

## Implemented foundation (initial)

- OpenAI and Gemini text generation with user-supplied API keys.
- Local provider configuration storage through secure storage.
- Local project creation, listing, saving, and deletion.
- Import photos, videos, and audio into project-owned storage without modifying originals.
- Basic storyboard scene creation and editing.
- Multi-track video timeline workspace: add imported media as clips, assign tracks, adjust start position, source trim, duration, and clip volume; edits are saved into the project.
- Subtitle Studio: create and remove timed subtitle cues, import/export SubRip (.srt), and save subtitle data inside each project. SRT parsing/serialization has unit tests; subtitle burn-in/rendering and speech transcription are not implemented yet.
- Voice Studio: edit and save narration to projects/scenes, then preview it with installed operating-system voices. Android preview filters out voices marked as network-required; users may need to install offline voice data themselves. This preview does not export audio files yet.
- Motion Studio: save camera movement, intensity, and transition instructions per storyboard scene. Actual animation/rendering is not implemented yet.
- Audio Studio: add imported music/voice-over assets to audio tracks, set timeline position, duration, gain, fade-in, and fade-out, and persist settings in the project. These are timeline settings only; audio mixing/rendering is not implemented yet.
- `.aycs` ZIP project packages with project metadata and imported media for transfer between devices.

These are early implementations and still require CI, device, desktop, and recovery testing. The other module pages are currently workspaces/brief forms, not finished media engines.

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

## Local video rendering (initial engine)

The FFmpeg timeline renderer now accepts multiple video/image clips positioned
on the project timeline and mixes audio/voice-over tracks with clip gain and
fade-in/fade-out. It composites visual tracks over a black canvas and exports
local MP4. Subtitle burn-in, transitions, motion effects, thumbnail rendering,
and a managed long-form render queue remain pending. Complex overlapping visual
layers and device codec/performance combinations still need dedicated testing.

The current FFmpeg dependency is the LGPL full variant (without the package's
GPL-only codec bundle). FFmpeg and bundled third-party notices must accompany
Windows distribution; review `licenses/` generated beside the Windows runner.
The first renderer uses the bundled OpenH264 encoder and must be verified on
Android and Windows release builds before being considered production-ready.
