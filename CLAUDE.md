# SOHCAHTOA

A 3D top-down/three-quarter adventure game (exploration, dungeons, items that open new areas) whose puzzles are built on trigonometry, geometry and map making. Original world, characters and art — inspired by the classic adventure genre, never copying any existing game.

The full game design lives in [DESIGN.md](DESIGN.md). Read it before designing or building any feature.

## Who works on this

- One developer, working solo with a full-time job. Sessions are short.
- Claude writes most of the code and scene setup. The developer plays, tests, judges feel, makes design decisions, and does hands-on work in the Godot editor (placing objects, lighting, level layout).
- When something must be done in the editor, give exact click-by-click steps.
- After each change, say exactly what to check in the game and how.
- Explain choices plainly; the developer is learning Godot as we go.

## Engine and tools

- Godot 4.8 stable, standard build (GDScript, not .NET/C#).
- Renderer: **Compatibility** (OpenGL / WebGL 2). Required for web export; keep it.
- Physics: Jolt.
- Editor: `C:\Program Files\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe`
- Console build for command-line checks: `C:\Program Files\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe`
  - Import and report script errors without opening the editor: `& "<console exe>" --headless --path . --import`
  - Avoid command-line runs while the developer has the editor open on the same project unless only reading output.
- 3D art: Blender (`.blend` / `.glb` files imported by Godot). Free asset packs for prototyping.

## Target platforms (in priority order)

1. PC (Windows) and Mac — development and first release.
2. Web browser — the route into schools (Chromebooks). Needs Compatibility renderer and GDScript.
3. Android and iOS.
4. Nintendo Switch — later, via a console porting partner. Keep performance budgets low enough for it.

## Hard design constraints

- **Touch first, one pointer.** The whole game must be playable with a single finger or mouse: tap to move, tap to interact, drag to aim/rotate tools, pinch/drag on maps. No keyboard or controller required. Controller/keyboard may be added later as optional.
  - Gameplay input code handles `InputEventScreenTouch` / `InputEventScreenDrag` (mouse is emulated as touch via project settings), so there is one input path.
- **Low-end hardware.** Cheap phones, school Chromebooks, Switch. Stylized low-poly art, few lights, no heavy post-processing.
- **School-ready.** No accounts, no personal data collection, no ads, works offline once loaded. Colorblind-safe puzzle cues, readable text, no time pressure on math.
- **Landscape orientation**, scales to any screen size (base viewport 1280×720, stretch mode canvas_items, aspect expand).

## Code conventions

- GDScript with static typing everywhere (`var speed: float = 4.0`, typed function arguments and returns).
- `snake_case` for files, functions and variables; `PascalCase` for `class_name` and node names.
- One scene per game object; its script sits next to it with the same name.
- Prefer signals over reaching into other nodes; use autoloads only for true globals (save data, game state).
- Keep math helpers (angles, triangulation, map projection) in pure, testable functions separate from nodes.
- Angles: store radians internally, show degrees to the player unless a puzzle teaches radians.

## Checking work

- Math tests: `& "<console exe>" --headless --path . --script res://tests/run_tests.gd` (exit code 0 = all pass).
- See the game without the developer: run the windowed console exe with user args after `--`, e.g. `& "<console exe>" --path . -- --demo-stations --screenshot=<scratchpad>\shot.png`, then read the PNG. Also `--heatmap`, `--height-tool`, `--chain`, `--player-at=x,z`, `--distance=m`. These args are handled in `scenes/prototypes/reveal_test/reveal_test.gd` (debug builds only).

## Mapping reveal (how it's built)

- `scripts/mapping/survey_math.gd` — pure math: links (with slope limit), triangles, connectivity to town, distances, bands. Tested.
- `scripts/mapping/survey_map.gd` — autoload `SurveyMap`: stations, links, triangles, tool unlocks, settings; pushes the network to shaders.
- Links: each station tries its nearest `links_per_station` (2) stations within `chain_length` (20 m); a link fails if too steep (no height tool) or line of sight is blocked (physics ray on layer 1, 1.5 m above ground at both ends). Failed links aren't replaced by farther stations.
- The town's surviving map = a core station (fully mapped circle) + 6 permanent landmark stations on a 22 m ring that player stakes tie into.
- Physics layers: 1 = world (terrain, buildings, trees, walls — blocks walking and sight), 2 = player.
- Player: `scenes/player/player.tscn` (floating capsule, tap-to-walk / hold-to-steer, no pathfinding yet). Camera follows it.
- Tools: `scenes/tools/measuring_chain.gd` (preview ring/lines, drive/pull stakes), UI in `scenes/ui/tool_bar.gd`.
- Coverage model: inside a triangle (or the town circle) = fully mapped; bands spread a few metres past triangle edges, links and lone stations. Parts not linked to the town only sketch.
- Per-pixel cost grows with stations + links + triangles; if it gets slow on low-end devices, switch to a pre-rendered coverage texture.
- `scripts/mapping/reveal_*.gdshader(inc)` — the four-band look; band reach values are Project Settings shader globals.
- `scripts/mapping/reveal_materials.gd` — use `RevealMaterials.surface/terrain/path()` for anything that should start as blank paper. People and the player's tools use normal materials (always visible).
- `scripts/mapping/reveal_settings.gd` — tunables; saved defaults live in `res://config/reveal_defaults.tres`.

## Project layout

- `scenes/` — `.tscn` scenes, grouped in subfolders by feature (player, world, puzzles, ui).
- `scripts/` — shared scripts not tied to one scene (autoloads, math helpers).
- `assets/models`, `assets/textures`, `assets/audio`, `assets/fonts` — imported art and sound.
- `tests/` — automated checks for math and puzzle logic.

## Git

- Git is not on PATH. Use the copy bundled with GitHub Desktop: `$env:LOCALAPPDATA\GitHubDesktop\app-<version>\resources\app\git\cmd\git.exe` (currently app-4.0.1). The developer also uses GitHub Desktop directly.
- Commit after each working step with a short message saying what now works.
- Never commit `.godot/` (Godot's cache); `.gitignore` handles it.
