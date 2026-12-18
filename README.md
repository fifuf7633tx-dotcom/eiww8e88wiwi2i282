# Punjabi Hero 3D (original game, Godot 4.3)

An original 3D village adventure for Android, inspired by the *style* of Punjabi-hero games. All code, models, sounds and names are original (no assets copied).

## Status - read this first
This project was **written without being run**. Static checks only (resource paths exist, brackets balance, indentation consistent). It has **NOT** been opened in Godot, exported, or built by GitHub Actions. Expect some small GDScript errors on first open: check the Godot *Output/Debugger* panel and fix them (or send them to me).

## Open and play
1. Install **Godot 4.3** (standard build).
2. Import `project.godot`. First import takes a moment.
3. Press **F5**. Desktop test controls: **WASD** move, **Space** jump, **E** action, **Left/Right arrows** rotate camera, **Esc** pause.

## Mobile controls
Left half: floating joystick. Right half drag: camera. **JUMP** and **ACTION** buttons (bottom right). Top-right: pause.

## What is in the game
- Third-person hero (procedural turban/kurta/beard model with idle, walk/run, jump, action animation), follow camera.
- Village: houses, shops (General Store, Dhaba, Sweets), haveli, well, lamp posts, roads, trees, grass, fields, river with water shader, mountains, farm area, hill; day/night cycle (lamps and windows glow at night).
- 5 NPCs with dialogue. Coins, hidden stars, landmarks, a lassi delivery quest.
- 7 missions with objectives, rewards and completion state; level = 1 + missions/2; Farm Gate unlocks after 3 missions.
- Inventory (shown in HUD/pause), save/load (`user://save.json`, autosaves).
- Menus: main, missions (track), character (3 outfits), settings (music, sound, graphics Low/Med/High), pause.
- Audio generated in code (music loop, wind, steps, jump, coin, button, reward).
- Performance: distance culling (`visibility_range_end`), MultiMesh grass, low-poly meshes, quality levels (shadows, MSAA, view distance), GL Compatibility renderer.

## Known limitations (honest list)
- The hero is built from primitives in code, **not** a sculpted/rigged GLB. To use a real model, put a GLB in `assets/characters/` and swap it in `scripts/player.gd` (animations there are procedural).
- No real music; audio is simple synthesized sound. No textures; materials are flat colors.
- LOD is distance culling only (no mesh LOD swaps). Graphics quality changes in-game only partly apply live (shadows, MSAA, far plane); view range applies next time the village loads.
- Android minimum SDK is set by Godot's non-Gradle template (API 21+), not 26; Android 8.0 is supported but not enforced.
- Scenes are tiny (root + script) because the world and UI are built in code.
- Package name is `com.example.punjabihero3d`: change it in `export_presets.cfg` before publishing.

## Build the APK
### On GitHub (recommended)
1. Create a repo, upload this folder's contents (keep `.github/workflows/android-build.yml`).
2. Open **Actions -> Android Debug APK -> Run workflow** (or push to `main`).
3. Download **PunjabiHero3D-debug-apk** from the run's Artifacts.

The workflow: validates files, sets up JDK 17, installs SDK packages with `sdkmanager` (platform-tools, platforms;android-34, build-tools;34.0.0, cmdline-tools) - it does **not** use the obsolete `tools` package - downloads Godot 4.3 + export templates, creates a debug keystore, imports resources, exports the debug APK and uploads it. It fails with `::error::` messages when a step breaks. **The workflow itself has never been run.**

### Locally
Install Android Studio SDK + JDK 17, set paths in *Editor > Editor Settings > Export > Android*, install export templates 4.3, then *Project > Export > Android Debug > Export Project*.

## Structure
`scenes/` main_menu + world, `scripts/` all GDScript, `shaders/` + `materials/` water, `assets/` empty folders for your own GLB/textures/audio, `.github/workflows/android-build.yml`.

License: MIT.

## Troubleshooting
- **Script errors on first open:** copy the red lines from Godot's *Debugger > Errors* tab and send them; each is usually a one-line fix.
- **`Could not find type "Hud"/"Player"`:** close and reopen the project once so Godot rebuilds its class cache (or run `godot --headless --import`).
- **CI says APK not produced:** read the Godot log lines just above the `::error::` message (SDK path, build-tools or script errors).
