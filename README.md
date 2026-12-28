# GoobTest / GoobsLabs

Godot 4.7.2 VR prototype targeting Meta Quest 3S (Android ARM64 + OpenXR).

## Current project features
- OpenXR is explicitly initialized at startup and the OpenXR action map is assigned in `project.godot`.
- The supplied `assets/goobslabsfinal.glb` is loaded as the active laboratory environment.
- Static collision is generated for named solid lab meshes; glass, cables, lights and decorative details are excluded.
- Existing gorilla-style hand locomotion and the skeletal Goob avatar are preserved.
- The floating VR control panel opens with the left controller menu button. Point with the left aim pose and press trigger to activate controls.
- Squeeze the opposite virtual arm with the free hand and pull. The avatar arm stretches through the existing skeleton rig; at the limit it plays an original cartoon pop, briefly hides the virtual arm and shows a stylized detached capsule, then restores it.
- The startup panel previews the Goob model.

## Controls
- Push against the floor and solid surfaces with your hands to move and climb.
- Let go while pushing quickly to jump.
- Right thumbstick left/right: snap turn.
- B/Y: respawn.
- Squeeze/grip while touching the opposite virtual arm, then pull to stretch it.
- Left controller menu button: open/close VR menu.

## Menu status
- Settings and customization are local prototype UI.
- Server discovery and online multiplayer need a real backend and are not represented as working services.
- Mod loading is not enabled; the mod page is an informational placeholder.

## Build
Push the project root to GitHub and run the included Actions workflow, or run `bash build.sh` on a configured Linux machine with Java 17 and Android SDK build-tools available. The output is `build/GoobTest.apk`.

`goobtest.keystore` is a test key (password `android`); do not use it for a store release.
