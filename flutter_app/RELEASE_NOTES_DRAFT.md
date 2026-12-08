# Noor Flutter v3.4 (draft release notes)

PERSONAL BUILD. DO NOT PUBLISH PUBLICLY.

## Must-know flags before any public or store release
- Adhan audio library: no license found. Personal use only. Revisit before store publishing.
- Backgrounds `assets/images/bg/bg7` to `bg18` are Pinterest images. Personal build only. Remove or replace before any public release.
- AI-generated scene images (`assets/images/stories`, `assets/images/history`, `assets/images/kaaba_cut.webp`). Generated with an image model, scenes only, no people or figures (checked visually, not machine-verified). Personal build only until licensing of the generator output is confirmed.
- Sura-name font and header-frame: provenance is unconfirmed. Check the source and license before public release.
- Wudu and prayer step images (`assets/images/wudu`, `assets/images/prayer`): AI-generated 3D-cartoon character (one consistent character, no camera gaze). Same status as the other AI images: personal build only until generator-output licensing is confirmed.

## What it is
- Native Flutter rebuild of the Noor app. Fully offline except reciter audio, radio and TV.
- Installs over the original app and keeps user data: a one-time bridge reads the original app's stored data on first launch and maps it into the new app (tracker, azkar, tasbih, hifz, quran progress, settings). Verified on the emulator.
- arm64 only. No font subsetting.

## Known untested
- Nothing has been tested on a device. The lag fix is unverified until it runs on Seif's phone.
- Story and history narration, auto-continue and the story viewer are untested on a device.
- Radio and TV streams are untested.
