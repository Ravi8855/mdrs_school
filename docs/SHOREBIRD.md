# Shorebird Code Push

Guide for delivering instant OTA updates and bug fixes without requiring full APK reinstallation.

## Play Zone OTA Rollout (2026-12-06)
- **v1.0.0+10 — Patch #1 (882672)**: Clean Dart-only patch (stable track) with zero asset or native diffs by reusing v1.0.0+10 bundled MaterialIcons glyphs.
- **v1.0.0+9 — Patch #2 (882688)**: Published with --allow-asset-diffs (stable track).
- **v1.0.0+8 — Patch #3 (882701)**: Published with --allow-native-diffs --allow-asset-diffs (stable track).
- Students receive Play Zone automatically by opening the app once (background patch fetch) and reopening once cleanly.
