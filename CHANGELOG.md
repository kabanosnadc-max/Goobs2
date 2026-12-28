# Changelog

## Quest/OpenXR repair and feature pass

- Switched the project from GL Compatibility to Godot's Mobile renderer, the recommended renderer for standalone Quest-class headsets.
- Assigned the existing OpenXR action map in project settings and made HMD/stereo settings explicit.
- Added an explicit OpenXR initialization fallback and enabled XR output on the viewport when initialization succeeds.
- Kept the supplied GoobsLabs laboratory GLB as the active environment and retained generated collision on the named solid meshes.
- Removed the old floating "movement test" label and the obsolete mirror-test avatar from the lab startup scene.
- Adjusted the lower player collision sphere and spawn eye height for a standing player position.
- Added opposite-arm grip detection, skeleton-based arm stretching, a stylized temporary tear effect, and an original short cartoon sound.
- Kept the existing floating menu and loading preview; the server and mod tabs remain honest placeholders without external services.
- Updated the GitHub Actions workflow to publish `GoobTest-APK` from `build/GoobTest.apk`.

## Validation limitation

The project files and `res://` references were checked, but this environment does not have Godot 4.7.2, Android export templates, or network access to download them. The updated project therefore still needs a GitHub Actions build and a Quest 3S runtime test before the APK can be called verified.
