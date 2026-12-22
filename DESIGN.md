# SOHCAHTOA — Game Design

> Living document. Items marked **Open question** are decisions still to make. Update this file whenever a decision is made.

## The game in one paragraph

A single-player 3D adventure on an island where the world can only be seen once it has been mapped. When a villain erases the island's great map, everything outside the town square fades to blank white, and the islanders are trapped, unable to see the roads to their farms, markets and homes. Using the wooden, clockwork surveying instruments left by their great-grandfather, the original mapmaker, the player re-measures and re-draws the island piece by piece. Each accurately mapped area returns to sight and color, reopens roads for the people, and leads to new tools, new transport and new regions. Through increasingly capable instruments and steadily fading help, players discover trigonometry because they need it, not because a lesson tells them to: from simple directions and distances to right triangles, the unit circle and triangulation.

The distinguishing idea: **it should not feel like a math game.** It is a game about becoming a cartographer, in which getting good at trigonometry makes you a better one.

## The central mechanic: the world exists only when it is mapped

In this world, places are only visible when they are recorded on the island's special map paper. The land is still physically there, but unmapped areas are blank white. **People are always visible** — only places fade.

- Mapping an area accurately brings it back: color, texture, roads and paths reappear.
- This is the reward loop. The player watches the world ink itself in as a direct result of their measurements.
- Islanders react immediately: once a road to the farm is mapped, people start walking it again; the market reopens; boats leave the harbor.

### Unmapped land: paper white, but all there

- Unmapped land is **paper white**. Everything physically exists, and the shapes of hills, trees and buildings are only faintly readable through soft shading. There is no color, no texture and **no visible paths or roads**. (Visual touchstone: games built around a blank white world the player reveals.)
- **The player can go anywhere.** Nothing blocks them from walking out into the blank world; if they know where to go, or explore boldly, they can reach almost any place.
- **The islanders won't.** They are frightened of the blank world and will only travel where they can see the way. A person is **rescued** when a visible, mapped route connects them to where they need to go (food, family, work).
- So the player's job is not to unlock places for themself but to make places visible for others.

### Levels of "finished": mapping confidence

How finished an area looks depends on **how well it is mapped**, not just whether it is mapped.

- **Stakes and links.** The player drives a stake where they stand. Each stake tries to measure to its **nearest two** stakes or town landmarks within the tool's reach. A measurement needs a **clear line of sight**: if a tree, wall, hedge, building or hill is in the way, that link simply isn't made (and a farther stake doesn't take its place). The ground must also not be too steep for the player's tools.
- Coverage comes from the player's **survey network**, and mainly from **triangles**: any three stations that are all linked to each other close a triangle, and **the land inside a triangle is fully mapped**. (This is real triangulation: a closed triangle fixes positions; an open line doesn't.)
- Outside triangles, coverage spreads only a short way: a few metres past a triangle's edge, a thinner strip along a single link, and a small patch around a lone station.
- The town square's surviving map is a fully mapped circle from the start.
- The world renders in four bands, from mapped land outward:

| Band | Look |
|---|---|
| Full | Full color and texture; paths and roads visible |
| Faded | Desaturated toward black and white; paths still visible |
| Sketched | Ink outlines on white, like an unfinished drawing; paths faint |
| Blank | Pure white, flat: nothing shows through — like an RTS fog of war, but white |

- Bands blend smoothly into each other rather than having hard edges.
- **Blank means invisible.** Trees, walls, hedges and buildings in blank areas can't be seen at all, so the vegetation, architecture, walls and fences that make travel hard are a real obstacle until they are mapped. People and the player's own survey stations stay visible.
- **Color only comes from the town.** Stations whose links don't lead back (directly or through other stations) to the town square's surviving map can only bring land to the **Sketched** band. The player can survey separate chunks and see their outlines, but those chunks only fade in and gain color once the network connects them to the town.
- So a well-mapped area is a pool of full color that fades to grey, then to outlines, then to blank paper at its edges. Adding more measurements and links grows and strengthens the color.
- **Open question:** Do islanders need a route at the Full band, or is Faded (paths visible) enough to rescue them? Suggested: paths become visible from Faded upward, and that is what counts.
- **Open question:** Should a careless measurement ever *reduce* confidence (a smudge), or only add less?

This "paper and ink" visual style also suits low-end hardware: flat colors, simple shading, few textures.

### Trapped by your tools

The player is limited by their abilities and the instruments they have, not by locked doors.

- At the start the player has only a **measuring chain, 20 m long**: stakes more than 20 m apart can't be measured.
- The chain is the first tool. With the chain in hand, a ring shows its 20 m reach around the player, and lines preview what a stake driven here would measure to (green = would link, red = too steep, orange = blocked). A chain measures along the ground, so on a slope it gives the wrong horizontal distance. In game terms: **without a height-measuring tool, stations can't be linked across steep ground.** The player is confined to the flat land around the town.
- Unlocking a **height tool** (for example a clinometer or surveying telescope) lets links cross slopes, opening the hills.
- **Contour lines** appear on the map only once the player has a height tool. Height and vertical measuring are introduced later in the game, not at the start.
- Each later tool should open new terrain in the same way (for example: water crossings, cliffs, distant islands seen only from towers).

## Setting: Renaissance mechanical fantasy

A fictional world inspired by the Renaissance and by inventor-engineers such as Leonardo da Vinci, with clockpunk elements. Civilization advanced through mathematics, geometry, natural forces and mechanical engineering — **no combustion, electricity or steam**. Devices are incredibly precise but made mostly of wood, brass and canvas.

The world might feature:
- Windmills and watermills, pulley-powered elevators, aqueducts and suspension bridges.
- Mechanical computers and calculating wheels.
- Observatories, lighthouses and navigation towers.
- Wood-and-canvas flying machines and small pedal-powered airships.
- Mountain villages and largely uncharted territory beyond the island's known roads.

Mood: curiosity, discovery, craftsmanship, invention. Mathematics explains how extraordinary things work, rather than magic. (The disappearing world is the one fantastical rule; **Open question:** is there an in-world explanation for why mapping makes places visible?)

The look and feel draws on classic top-down/three-quarter adventure games — exploration, a living town, areas that open up as you gain tools — with an entirely original world, characters and art.

## Story

### Before the erasure (opening and world building)

_To be written._ The opening should let the player experience the island while it is still fully mapped and alive: the town, the town hall where the great map is kept, the islanders, and the player's connection to their great-grandfather. This makes the loss felt when it happens, and it is a natural place to teach movement and interaction.

**Open questions:**
- Who is the player character? Name, age, and relationship to the town.
- Who was the great-grandfather? How is his legacy known in town?
- How long does the opening last before the erasure — a short prologue, or a longer stretch?

### The erasure (inciting incident)

A villain breaks into the town hall and begins erasing the great map. He is stopped, but only after everything except the **main town square** has been erased. The rest of the island fades to white.

**Open questions:**
- Who is the villain, and why does he want the map erased?
- Who stops him, and does he escape? Does he return later as an ongoing threat?

### The quest

The islanders are trapped where they are: without the map they cannot see the roads to get food or travel, and they are too frightened to walk out into the blank white world. The player takes up the great-grandfather's tools and sets out to remap the island and restore everyone's lives.

**Open question:** How does the story end — is the whole island remapped, the villain confronted, the great map restored, or something more?

## The player's tools

Tools are the great-grandfather's instruments, found as new areas are mapped and opened. Each introduces a mathematical idea. Early tools effectively do the math for the player; later tools expose how the math works; eventually the player does it themself.

| Tool | Mathematical concept |
|---|---|
| Compass | Direction and bearings |
| Measuring rope | Distance and scale |
| Angle finder | Angles and degrees |
| Surveying telescope | Angles of elevation, tangent |
| Coordinate grid | Cartesian coordinates |
| Rotating measuring arm | Polar coordinates |
| Triangulation instrument | Laws of sines and cosines |
| Mechanical calculating wheel | Unit circle and trigonometric functions |

**Open question:** Which tool does the player start with, and where is each one found?

## Transportation

The island is large. Transport improves as the game progresses, but the island should stay **open-ended enough that it could, in principle, be mapped entirely on foot** — faster transport saves time rather than being strictly required.

| Mode | Opens up | Mathematical opportunities |
|---|---|---|
| On foot | The town and nearby land | Pacing distances, bearings |
| Horse | Long roads and inland regions | Speed, distance and time |
| Boat | Coastline, rivers, other shores | Headings, currents, bearings |
| Pedal-powered airship (one-person) | Mountains, cliffs, hidden valleys | Heading and distance, wind and vectors, altitude, angles of ascent and descent, gear ratios |

The airship is the final and most advanced vehicle: a small balloon and propeller the player pedals like a bicycle and steers with mechanical surfaces. The player can upgrade and personalize it. It is also the heart of the unit-circle navigation mechanic below.

## Educational philosophy

Avoid "solve this problem to unlock the door." Instead, the player meets a situation where understanding the math naturally helps them do something meaningful.

Each concept follows the same arc:

1. **Experience** — interact with the world intuitively.
2. **Recognize patterns** — discover relationships by experimenting.
3. **Measure** — numbers, distances, angles and coordinates appear.
4. **Formalize** — names and equations are given to things the player already understands.
5. **Apply independently** — solve new problems without guidance.

Players should understand **why** trigonometry exists before learning **how** to calculate it. Visual guides (glowing sightlines, triangle outlines) start strong and gradually disappear.

## Mapping as the core mechanic

The player constructs the map themself rather than uncovering a pre-made one.

- Early: identify landmarks and place them on the map paper by dragging them.
- Then: measure distances and directions so places sit in the right relationship to each other.
- Later: survey heights, widths and unreachable positions with angles and triangles.

The map is both a record of exploration and evidence of growing understanding. **Accuracy has a practical purpose:** an accurate map restores an area fully; an inaccurate one leaves it smudged, paths may not appear where islanders need them, and landmarks are hard to find again.

**Open question:** How forgiving is accuracy? (Suggested: a tolerance that tightens as the game progresses, and never a hard failure — the player can always re-measure.)

## Puzzle and mission types

### Measuring what you can't reach

- Height of a tower, cliff or mountain from a known distance and an angle of elevation (tangent).
- Width of a river without crossing it.
- Height of a building from its shadow.
- Steepness of a mountain road (slope).
- Length of a proposed bridge.
- Position of a distant island from two observation points (triangulation).
- An object hidden behind a hill or other obstacle.

Non-right triangles appear later and give a natural reason to introduce the laws of sines and cosines.

### Learning the unit circle through navigation

From a central launch tower, the player flies the airship a fixed distance on a chosen heading.

- At first they only see where they land.
- They notice that changing the heading changes their east–west and north–south travel; that some headings mirror each other; that 45° gives equal travel both ways; that values repeat around the circle; that negative values mean the opposite direction.
- Only then are the names cosine (east–west) and sine (north–south) given to relationships they already know.
- Radians, reference angles, quadrants and periodicity grow from the same mechanic.

Uses mathematical angles (counterclockwise from east) for the unit circle; **Open question:** how to reconcile that with compass bearings (clockwise from north), which the compass tool uses — perhaps teaching the difference is itself a puzzle.

## Core gameplay loop

1. An islander or group needs something (a road to the farm, a route over the mountains, a safe channel for boats).
2. The player explores the blank area, finds landmarks and takes measurements.
3. They update the map.
4. The area inks back into view; people's lives visibly improve.
5. They test their work by actually traveling the route.
6. New tools, transport or regions open up.

## Regions and learning progression

| Stage | Gameplay | Mathematics |
|---|---|---|
| 1. Exploration | Move, interact, identify landmarks | Spatial reasoning |
| 2. Cartography | Draw simple maps, place landmarks | Scale and coordinates |
| 3. Navigation | Travel set headings and distances | Angles and bearings |
| 4. Surveying | Measure buildings, rivers, terrain | Right triangles, slope, tangent |
| 5. Circular navigation | Navigate around fixed points | Unit circle, sine and cosine |
| 6. Advanced mapping | Convert between position systems | Polar coordinates, radians |
| 7. Expedition planning | Locate distant landmarks from several observations | Laws of sines and cosines |
| 8. Independent exploration | Survey uncharted regions with little help | Everything combined |

**Open question:** Which island regions (farmland, harbor, forest, mountains, outer islands…) host each stage, and in what order do they open?

| Region | Stage(s) | Key tool | Transport | Notes |
|---|---|---|---|---|
| Town square | 1 | — | Foot | Only area still visible after the erasure |
| | | | | |

## Controls (touch first)

- Tap the ground to walk there.
- Tap an object or person to interact.
- Drag to aim or rotate tools (sight a telescope, turn a compass, swing a measuring arm).
- Drag on the map paper to place landmarks; pinch or two-finger drag to zoom and pan (with one-finger alternatives).
- Vehicles: **Open question** — how to steer a horse, boat or airship with one finger (tap a destination, drag a heading dial, or both).

## Art and audio direction

- Stylized, bright, low-poly 3D with a readable three-quarter camera.
- Wood, brass and canvas; warm Renaissance colors in mapped areas against the stark white of unmapped ones.
- The inking-in moment is the signature visual and deserves the most polish.
- Original characters and art throughout.
- Audio: _to be written_ (clockwork ticks, quill scratches, period-inspired music).

## Developer tools (testing builds only)

Tools for tuning the game while it is being made. They appear only in debug/testing builds, never in released ones.

- **Reveal tuning panel:** on-screen sliders to change, live while playing:
  - How far each band (Full, Faded, Sketched) spreads past a mapped triangle.
  - How much reach single links and lone stations get.
  - The town map's radius, link range, and the steepest slope allowed without a height tool.
  - A switch to unlock the height tool.
- **Coverage view:** a toggle that shows coverage as a heat map, to see why an area looks the way it does.
- A way to save tuned values so the best settings become the game's defaults.

## Classroom requirements

- No accounts or personal data; nothing leaves the device.
- Works offline after loading.
- Each region maps to stated learning goals teachers can cite.
- Colorblind-safe cues, adjustable text size, no time pressure on math.
- Later: teacher notes, and a way to jump to a chosen lesson.

## First playable slice (proposal)

Prove the most important question first: **is it fun to bring the world back by mapping it?** Keep the math simple for now.

- The town square, in full color, and one small blank area next to it with a farm or bakery the townsfolk can't reach.
- A controllable character with tap-to-move and a three-quarter camera.
- A map paper screen showing the town square.
- One or two tools — the compass and the measuring rope.
- A few landmarks to measure and place on the map.
- As the player measures, color spreads outward from their survey points through the Faded, Sketched and Blank bands; once the path to the farm is visible end to end, an islander walks it.
- The reveal tuning panel, so falloff can be adjusted while testing.

Later slices add the surveying telescope (tangent), then triangulation, then vehicles.
