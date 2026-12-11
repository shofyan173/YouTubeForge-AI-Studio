# YouTubeForge AI

Android-first autonomous AI content creator.

## Product flow

1. Enter a video title or idea.
2. Choose resolution, aspect ratio, and duration.
3. Start generation.
4. The production controller is intended to coordinate script, visual, video, voice, audio, subtitle, editing, and MP4 rendering stages.

## Current implementation status

This repository is under active reconstruction. The Android home screen has been simplified to the agreed title-to-video flow. OpenAI/Gemini text script generation and local FFmpeg rendering foundations exist, but a complete end-to-end AI media pipeline is **not yet implemented or verified**. The app must not report a finished video until a non-empty MP4 is produced and playback validation succeeds.

## Android

- Android 8.0 (API 26) and newer is the target.
- Windows desktop support is out of scope and removed from CI/release workflows.
- GitHub Actions validates Dart code, runs tests, and builds an APK.
- The release workflow produces `YouTubeForge-AI.apk` and a source ZIP.

## Providers and cost controls

Users supply their own API keys. Never commit shared keys. Provider adapters must declare capabilities and pricing/free-tier constraints. Paid providers must never be selected silently; quota or billing errors stop the relevant stage with a clear message.

## Reference media

Photo/voice references are optional. Use only references the user is authorized to use. The app must work without uploading a face or voice reference.

## Preservation and cleanup

Keep reusable project storage, media import, secure provider settings, timeline/rendering, subtitle, and project-package foundations while they are used by the autonomous pipeline. Remove obsolete standalone workspaces only after their behavior has been migrated and tests pass.

## Verification rule

A successful APK build is not proof of a working autonomous video generator. End-to-end verification must cover provider responses, asset creation, timeline assembly, FFmpeg render, MP4 probing/playback, cancellation, failure recovery, and source-media preservation.
