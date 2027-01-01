# SOHCAHTOA

A third-person 3D adventure game (exploration, a living town, tools that open new areas) where the player brings an erased island back into view by surveying it. Fun first: trigonometry and geometry are learned by accident, never taught at the player. Original world, characters and art — inspired by the classic adventure genre, never copying any existing game.

The full game design lives in [DESIGN.md](DESIGN.md). Read it before designing or building any feature.

## Who works on this

- One developer, working solo with a full-time job. Sessions are short.
- Claude writes most of the code and scene setup. The developer plays, tests, judges feel, makes design decisions, and does hands-on work in the Godot editor (placing objects, lighting, level layout).
- When something must be done in the editor, give exact click-by-click steps.
- After each change, say exactly what to check in the game and how.
- Explain choices plainly; the developer is learning Godot as we go.

## Engine and tools

- Godot 4.8 stable, standard build (GDScript, not .NET/C#).
- Renderer: **Forward+** (switched from Compatibility on 2026-12-23 for better looks: real lighting, shadows, SSAO). Mobile renderer is set for mobile-class targets; a Switch port may need it. Linear tone mapping keeps blank paper (emission 1.0) pure white — check that if tone mapping changes.
- Physics: Jolt.
- Editor: `C:\Program Files\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe`
- Console build for command-line checks: `C:\Program Files\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe`
  - Import and report script errors without opening the editor: `& "<console exe>" --headless --path . --import`
  - Avoid command-line runs while the developer has the editor open on the same project unless only reading output.
- 3D art: Blender (`.blend` / `.glb` files imported by Godot). Free asset packs for prototyping.

## Target platforms (in priority order)

1. PC (Windows) and Mac — development and first release.
2. Nintendo Switch — later, via a console porting partner. Keep performance budgets low enough for it.

Web, mobile and classroom versions were dropped (see DESIGN.md, "Ideas set aside").

## Hard design constraints

- **Fun first; learning by accident.** No forced tutorials, quizzes or "solve this to open the door". Optional teaching comes only from visiting Grandfather. Exception: the opt-in Cartographer mode, where the player does the map's math (DESIGN.md, "Two ways to play"); Explore mode never asks for a number.
- **Controller or keyboard and mouse.** Both must fully work. Use Input Map actions (Project Settings > Input Map), never raw keys in gameplay code, so every action has a controller and a keyboard/mouse binding.
- **Third-person orbiting camera**, rotated freely by right stick or mouse, independent of movement. Movement is relative to the camera.
- **Diegetic, authentic tools.** Avoid floating rings, always-on overlays and HUD previews; show information through the instruments and the world. Testing-only debug visuals are fine.
- **Modest hardware (Switch-level).** Stylized low-poly art, few lights, no heavy post-processing.
- **Readable for everyone:** colorblind-safe cues, readable text.

## Code conventions

- GDScript with static typing everywhere (`var speed: float = 4.0`, typed function arguments and returns).
- `snake_case` for files, functions and variables; `PascalCase` for `class_name` and node names.
- One scene per game object; its script sits next to it with the same name.
- Prefer signals over reaching into other nodes; use autoloads only for true globals (save data, game state).
- Keep math helpers (angles, triangulation, map projection) in pure, testable functions separate from nodes.
- Angles: store radians internally, show degrees to the player unless a puzzle teaches radians.

## Checking work

- Math tests: `& "<console exe>" --headless --path . --script res://tests/run_tests.gd` (exit code 0 = all pass).
- See the game without the developer: run the windowed console exe with user args after `--`, e.g. `& "<console exe>" --path . -- --demo-survey --screenshot=<scratchpad>\shot.png`, then read the PNG. Also `--demo-farm` (chain only, surveys the whole farm road, so the farmer walks home), `--demo-hut` (chain and sighting staff, surveys the way over the river to the clinometer), `--spoil=slack|bent|slope|aim|hump`, `--sight=<a>,<b>[,<degrees off>]` (through the clinometer from station b to a) and `--talk` (Grandfather's bubble; `--talk=farmer` for the farmer's), `--wait=<seconds>` (before the screenshot), `--hook=<station>` (demo stakes are 3 and 4), `--open-map`, `--zoom-map[=factor]`, `--map-all` (map page treats the whole island as mapped), `--pull=<station>`, `--tune` (open the tuning panel), `--cartographer`, `--complete=<percent>` (sky test), `--before-founding`, `--heatmap`, `--height-tool`, `--chain`, `--player-at=x,z`, `--distance=m`, `--yaw=deg`, `--pitch=deg` (screenshot runs don't capture the mouse). These args are handled in `scenes/prototypes/reveal_test/reveal_test.gd` (debug builds only).

## Mapping reveal (how it's built)

- The game's UI never tells the player whether a measurement is good; prompts may say what a button does, not whether it worked. **Only Grandfather says why a reading failed**, in his own voice (DESIGN.md, "Grandfather").
- Tool progression: order chain, sighting staff (the farmer, once home), clinometer (hut, over the river); later a groma and a scope. The natural path only: never force a tool, and honour any accurate measurement however it was made. The chain and clinometer alone must be enough for the whole island. The chain (`MeasuringChain`) works on the town plain and along every road (flat valleys, `VALLEY_HALF_WIDTH`), not on the hills; the clinometer sets `SurveyMap.height_tool` and opens those.
- The whole world can be walked, mapped or not (except into water, until there's a boat). Never block a way because it isn't mapped.
- Grandfather: `scenes/people/grandfather.gd` holds all his lines. `MeasuringChain.reading_taken(fault)` (from `SurveyMath.reading_fault`: SLACK, BENT, SLOPE, AIM, HUMP) makes him call out if the player is within `hearing_range`; so does `hanging_triangle_closed` (good sides, but only one fixed corner: `SurveyMath.closes_hanging_triangle`). `scenes/ui/speech_bubble.gd` shows it by him, or at the screen edge on his side.
- Grandfather walks along (`choose(&"come")`, `&"home"`): `_errand` AT_HOME / FOLLOWING / GOING_HOME, within `PlaceholderWorld.TOWN_VALLEY_RADIUS`, pace and distance in the Talking tab. He finds his way with `scripts/walk_grid.gd` (`WalkGrid`: a 1 m grid looked over once, the first time he walks, so anything solid added later in the valley isn't seen). While the chain is hooked the use button skips him. `_about_stake()` says how the stake by the player stands. `--walk` has him follow.
- Tool pages: each extends `ToolPage` (`scenes/ui/tool_page.gd`; `ChainSketch`, `StaffSketch`, `ClinometerSketch`) and is added in `journal.gd` `_add_tool_page()`. `Grandfather.drew(tool)` opens one; `notes(tool)` works out the notes from what he has already said, so they need no saving. A new tool needs a page, notes, and a line in `_refresh_tools()`. `--page=<tool>` shows one filled in.
- What people say is BBCode: put compass directions in `[b]bold[/b]` whenever a line sends the player somewhere, and name the direction. Anyone in the world who looks talkable should be, at every stage of their story.
- Talking: people extend `Talker` (`scripts/talker.gd`): `interact()` says the most useful thing now, `options()` lists what can be asked, `choose(id)` answers, all through `said`. `Conversation` (`scenes/ui/conversation.gd`) runs it: the player stands still, it takes the buttons, and callouts by others wait until it ends. Everyone else is a `Townsperson` with lines in `PlaceholderWorld.FOLK` / `BANK_FOLK`; add new people to `folk`.
- The white: `scenes/world/white_fog.gd` (`WhiteFog`). Fog closes in by `SurveyMap.distance_from_shown_land`; anything in unmapped land that should show goes in group `WhiteFog.FADES` (people and what they hold also `THROUGH_FOG`). Never set a shape's `transparency` to 1: Godot 4.8 doesn't draw it again afterwards, so hide it. After `lost_seconds` it offers the way back (`go_back` action). Survey stones are hidden until found (`SurveyMap.found_stones`, saved; `is_landmark_shown`); the pair over the river only by mapping their land (`landmark_needs_map`). **Nothing on the far bank can be measured to until the player walks over and drives a stake there**: don't add anything sightable to it.
- People to talk to and things to pick up extend `scripts/interactable.gd` (group `interactable`); `reveal_test.gd` gives the use button to the nearest one, unless the chain is hooked and the player is at a stake.
- Clinometer in use: `scenes/tools/clinometer_sight.gd` (first person, own camera; the walking camera is switched off meanwhile). `MeasuringChain.start_sighting()` opens it, and its `sighted(angle)` records `SurveyMath.flat_distance` = chain length x cos(angle). Without a sighting the raw chain length is recorded, so `height_tool` alone no longer makes hills measurable. Every marker's band and the tripod are at `SurveyMap.MARK_HEIGHT` (0.95 m; the staff's eye is a little higher, `SightingStaff.EYE_HEIGHT`); the chain hooks lower, at `HOOK_HEIGHT`.
- Sighting staff: `scenes/tools/sighting_staff.gd` (Q cycles chain, staff, empty hands). Reaches `eye_range` (80 m); while it's in use `WhiteFog` fades stakes and stones by `shows()`, so keep anything new to sight in group `WhiteFog.FADES`. One direction only, like an alidade: shuffle until two things sit on the thread, one behind the other, and write it down. It replaced the groma (removed Dec 2026, meant to return later as a tool you plant and walk away from; it's in git before that). Saves from then still load: `state.get("staff", state.get("groma", ...))`. `SurveyMap.record_sighting(stand, reference, target, turns)` judges it only against true positions (`SurveyMath.sighting_error`, `settings.sight_tolerance_degrees`). `SurveyMath.fixed_stations` treats every good reading or sighting as a curve through the station; two crossing at the min angle fix it. `SurveyMap.shown_pairs()` = measured + sighted pairs (reveal, known sides); `good_pairs` is chain only. In Explore mode the map page draws every accurate sighting at once, and no line for an inaccurate one.
- Saving: `scripts/save_game.gd` (`SaveGame`, made in `reveal_test.gd` `_start_game`) autosaves to `user://game.save` and loads it at the start. Each part has `save_state()` / `load_state(state)`; **anything new the player can change (a tool found, an islander's progress, what someone has said) must be added there**, and read with `state.get(name, default)` so older saves still load. Save only what the player did, never what can be worked out. Runs with test args or `--headless` never load or save unless given `--save-file=<path>`. A new tool flag in `SurveyMap` also goes in `new_game()`.
- Landmarks (`SurveyMap.landmark_spots`, added with `add_landmark()`: Grandfather's survey stones; spots 0 and 1 are old marker poles, gone except in saves that had measured one) become stations when first sighted or walked up to (`landmark[i]`), so stake numbering doesn't shift. Once fixed, a landmark is `established`: known for good, whatever is measured or pulled up later (saved). Saved games refer to landmarks by order, so add new ones at the end.
- Menus: `scenes/ui/game_menu.gd` (`GameMenu`, made in `reveal_test.gd` `_start_game`): the title page (Continue / New game / Quit) and the pause menu (Esc or Start: Resume, Tuning in debug builds, save and quit). Both pause the game. The saved game is loaded behind the title page, but nothing is saved until play begins (`SaveGame.begin()`). Runs with test args or `--headless` skip the title page unless given `--title`; `--menu` opens the pause menu. Godot 4.8's own `ui_accept` / `ui_cancel` have no controller buttons, so the project's Input Map adds A and B.
- Survey stones: `PlaceholderWorld.STONES`, in pairs at each place worth starting again from (a new survey needs two known points). Every new region should get a pair, within one chain of each other, on ground its tools can measure. `station_markers.gd` draws them like the founding pillars, once found. Use `is_players_stake()` for "in the bag / can be pulled up". Anything to be sighted in unmapped land must use normal materials, or it's invisible.
- River: `PlaceholderWorld.RIVER_HALF_WIDTH` is the exact water's edge. Water blocks walking on physics layer 3 (value 4), not chains or sight. The bridge (`scenes/world/bridge.gd`) is always there, level with the banks, and stakes can be driven into its deck, so the chain alone can cross in short zigzag pairs. `footing_at()` is what people stand on (deck or ground); `height_at()` is the ground, so the riverbed under the bridge. `--demo-river` maps the crossing, to a stake driven on the far bank; `--staff=<bearing>[,note]` looks along the staff.
- Hills must stay smoothly rounded where the player has to survey: a crease in the terrain can't be measured across with any leg.
- `scripts/mapping/survey_math.gd` — pure math: chain readings (path length, slack, slope), good-reading check, fixed stations (two fixed neighbours at ≥ min angle), mapped triangles, connectivity, circle intersections, bands. Tested.
- `scripts/mapping/survey_map.gd` — autoload `SurveyMap`: stations, `measurements` (field book: {a, b, reading, good}), derived `good_pairs`, `fixed`, `connected`, `triangles`; pushes them to shaders.
- Measurements come only from the chain (`record_measurement`). Good = the chain's unrounded length (`SurveyMath.chain_length_along`, laid over the ground by `drape_over_ground`) within `measure_tolerance_percent` of the true horizontal distance; this sets the steepest measurable slope (`max_chain_slope`, about 10% at 0.5%).
- The Founding Triangle: the triangular town square (`PlaceholderWorld.FOUNDING_CORNERS`, a 3-4-5 triangle). Its corners are permanent stations 0-2; once `SurveyMap.founding_drawn` (Grandfather, later; on by default for now) they're known and its sides count as known, so it's the first mapped triangle. There's no other town reveal.
- The chain hooks to a ring on markers (`SurveyMap.HOOK_HEIGHT`) and stays ≥ 0.3 m above the ground; readings are taken at a fixed 1 m above each station's ground, so hook height never changes a reading.
- Physics layers: 1 = world (terrain, buildings, trees, walls — blocks walking and sight), 2 = player, 3 = water's edge (blocks walking only).
- Player: `scenes/player/player.tscn` (camera-relative movement from the `move_*` actions). `pace()` picks the speed (sprint, slow, staff in hand). Only the player uses physics interpolation, so move them with `place()`, never by setting the position. It's switched on in `reveal_test.gd` `_enter_tree()`, before the world is built: turned on later in the same frame, Godot 4.8 draws everything just placed (houses, farm, hedges, bridge) in a pile at the world's origin, though walking and positions are right; only on the first load, as a reload finds it on already. Checks made without a window can't see this; look at a picture.
- People's bodies: `scenes/people/person_figure.gd` (`PersonFigure`, under `Body` in the player, farmer and Grandfather scenes): a stand-in mannequin that stands, walks or jogs to match how fast its parent really moves, blending walk and jog in step so the feet don't slide. Children of its `OnHead` follow the head (hat, hair, beard). Model and 43 animations: `assets/models/people/ual1.glb` (Quaternius, CC0, see `LICENSE.txt` there); final characters should be original and much lighter than its 13,700 triangles, on a compatible skeleton. The townsfolk are still capsules.
- Camera: `scenes/camera/camera_rig.gd` — third-person orbit (mouse while captured, or `camera_*` stick actions), eased toward `yaw_degrees` / `pitch_degrees` (call `snap_to_follow()` to jump), fixed distance unless `settings.camera_zoom`, recenter, pulls in when terrain/walls block it.
- Input actions (Project Settings > Input Map): `move_forward/back/left/right`, `camera_left/right/up/down`, `camera_zoom_in/out`, `camera_recenter`, `tool_toggle`, `tool_use`, `tool_sight`, `chain_pull`, `pull_stake`, `sprint`, `walk_slowly`, `dismiss`, `go_back`, `open_journal`, `journal_prev_page/next_page`, `free_cursor`. Each has a controller and a keyboard/mouse binding. Mouse is captured while playing; `free_cursor` (Esc / Start) opens the game menu, which frees it.
- Chain: `scenes/tools/measuring_chain.gd` — hook to a station, physical leash (`Player.set_leash`), wraps round obstacles (rays on layer 1, unwraps when the player swings back), pull tight, read at a stake or drive one. Drawn as MultiMesh links.
- Stake bag: `scenes/tools/stake_bag.gd` — carry limit `settings.stake_capacity`; `SurveyMap.stakes_in_hand()/stakes_in_ground()`; `add_station` refuses a player stake when the bag is empty; `pull_up_stake()` marks a station `pulled` (no marker, skipped by `nearest_station`, but its measurements still count if it was fixed; a stake pulled before it was fixed is lost — `SurveyMath.drop_lost_links` drops its readings from the reveal and the map skips it, though the field book keeps them). Station indices never shift when pulling up.
- Stakes/landmarks in the world: `scenes/prototypes/reveal_test/station_markers.gd` (no lines or numbers; testing-only "measurement truth" overlay).
- UI: `scenes/ui/tool_bar.gd` (context prompt only), `scenes/ui/journal.gd` (Tab: pauses; Map + Backpack pages, and one for each tool the player has), `scenes/ui/field_map.gd` (map plotted from readings: arcs, arc crossings; hand-drawn look in code, shared by `HandDrawnPage`: `_hand_line/_hand_arc/_hand_stroke` seeded from world points so nothing shimmers, paper shader `scenes/ui/map_paper.gdshader` on a `show_behind_parent` child, watercolour wash edges, hachures from `SurveyMap.ground_height_at`, scalloped trees).
- Coverage model: full color only inside mapped triangles (the founding triangle first). Explore mode (`SurveyMap.cartographer_mode` false, the default) fills every closed ring of known sides between fixed stations, up to 8 corners, cut into triangles (`SurveyMath.enclosed_triangles`); open shapes never fill. Cartographer mode needs fully measured triangles for now (`mapped_triangles`); good measurements give faded (tied to town) or sketched (not tied); stakes alone reveal nothing. A wrong reading keeps the land white: an unfixed stake with one (`SurveyMath.doubtful_stations`) hides even the good readings to it, until it is measured again or fixed.
- Islanders: `scenes/people/farmer.gd` waits in the square until `SurveyMap.is_route_visible(route)` (every point at least Faded, matching the shader), walks home, and stops if the road disappears; signals `set_off` and `arrived`. The farm road and the west road must stay mappable with the chain alone. `--demo-farm` and `--demo-hut` check these.
- Completion: `SurveyMap.completion` = mapped area (`SurveyMath.covered_area`, 1 m grid) ÷ `SurveyMap.island_bounds`. The sky (`scripts/mapping/reveal_sky.gdshader`, set in `reveal_test.gd`) shows from straight up down to `SurveyMath.sky_reveal_elevation(completion)`.
- Map features: the world registers what's really there with `SurveyMap.add_feature()` (buildings, fields, walls, hedges, trees, round things, paths, river); the Explore map draws those inside mapped land, plus the player. Anything new placed in a level should register too.
- Per-pixel cost grows with links + triangles (limits: `RevealMaterials.MAX_LINKS/MAX_TRIANGLES`, 256 each; matching sizes in `reveal_common.gdshaderinc`). At 1080p on an RTX 4080: 2 ms with 30 triangles, 9.5 ms with 256 + 256 links. Before the island gets much bigger, or for Switch, switch to a pre-rendered coverage texture. Stations (1024) don't cost the GPU anything.
- `SurveyMap.changed` fires on every stake and reading, so what listens to it must be quick: the map page only redraws while it's open.
- The map paints the world: full colour in `reveal_surface.gdshader` goes through `map_paint()` (globals `reveal_paint_softness`, `reveal_paint_paper`, `reveal_watercolour`, from the Map page settings). One light, `RevealSettings.sun_bearing/sun_height/shadow_strength` (`sun_direction()`), drives the world's Sun (`reveal_test.gd` `_update_light`), `reveal_sun_dir`, and the map page's shadows (`FieldMap._draw_shadows`, using each feature's `height` from `add_feature`) and hill shading.
- `scripts/mapping/reveal_*.gdshader(inc)` — the four-band look; band reach values are Project Settings shader globals. Faded/full are lit ALBEDO; blank/sketched paper is EMISSION (so shadows never touch blank paper).
- `scripts/mapping/reveal_materials.gd` — use `RevealMaterials.surface/terrain/path()` for anything that should start as blank paper. People and the player's tools use normal materials (always visible).
- `scripts/mapping/reveal_settings.gd` — tunables (reveal, survey, sky, map page markings); saved defaults live in `res://config/reveal_defaults.tres`. The testing-only tuning panel (`scenes/ui/reveal_tuning_panel.gd`) shows them in tabs: Movement, Reveal, White, Talking, Survey, Sky, Map page, Testing. New tunables: add the property there and a slider spec under the right tab.
- Map land colour: the world sets `SurveyMap.ground_colour_at(x, z)` (same grass/rock rule as the terrain shader, `SurveyMath.ground_colour`); the map draws mapped land as a fine coloured mesh, softened toward the paper.

## Project layout

- `scenes/` — `.tscn` scenes, grouped in subfolders by feature (player, world, puzzles, ui).
- `scripts/` — shared scripts not tied to one scene (autoloads, math helpers, saving).
- `assets/models`, `assets/textures`, `assets/audio`, `assets/fonts` — imported art and sound.
- `tests/` — automated checks for math and puzzle logic.

## Git

- Git is not on PATH. Use the copy bundled with GitHub Desktop: `$env:LOCALAPPDATA\GitHubDesktop\app-<version>\resources\app\git\cmd\git.exe` (currently app-4.0.1). The developer also uses GitHub Desktop directly.
- Commit after each working step with a short message saying what now works.
- Never commit `.godot/` (Godot's cache); `.gitignore` handles it.
