# SOHCAHTOA — Game Design

> Living document. Items marked **Open question** are decisions still to make. Update this file whenever a decision is made.

## The game in one paragraph

A single-player 3D adventure, played with a controller or keyboard and mouse, on an island where the world can only be seen once it has been mapped. When an accident destroys the island's great map, everything outside the town square fades to blank white, and the islanders are trapped, unable to see the roads to their farms, markets and homes. The player's grandfather, the cartographer who made the original map, is too ill to remake it — so the player takes up his wooden, clockwork surveying instruments and re-measures the island piece by piece. Each properly surveyed area returns to sight and color, reopens roads for the people, and leads to new tools, new transport and new regions. Grandfather is always there to visit for advice and to explain a newly found tool, but never forces a lesson on anyone.

The distinguishing idea: **it's an adventure first.** Fun comes first; learning trigonometry is a happy accident of becoming a good cartographer, never the point and never homework.

## Direction (decided)

- **Fun first.** It's an adventure game. The math is how the world works, not a lesson the player is put through.
- **Learning by accident.** Players pick up real surveying and trigonometry because it makes them better at the game. Nothing is graded.
- **No forced tutorials.** All teaching is optional and comes from visiting Grandfather. Players who already know what they're doing can just play.
- **Controller or keyboard and mouse.** Touch and mobile are no longer the focus.
- **Authentic, diegetic tools.** No floating UI rings or always-on overlays. Information comes from the instruments themselves (a chain you can see go slack and tight, a stake in the ground, a notebook), not from heads-up graphics.
- **Platforms:** PC and Mac first, Nintendo Switch later. Web, mobile and classroom versions are no longer goals (see "Ideas set aside").

## The central mechanic: the world exists only when it is mapped

In this world, places are only visible when they are recorded on the island's special map paper. The land is still physically there, but unmapped areas are blank white. **People are always visible** — only places fade.

- Surveying an area properly brings it back: color, texture, roads and paths reappear.
- This is the reward loop. The player watches the world ink itself in as a direct result of their measurements.
- Islanders react immediately: once a road to the farm is mapped, people start walking it again; the market reopens; boats leave the harbor.

### Unmapped land: pure white, but all there

- Unmapped land is **pure white and flat** — like an RTS fog of war, but white. Trees, walls, hedges and buildings there can't be seen at all.
- **The player can go anywhere.** Nothing stops them walking into the blank world; if they know where to go, or explore boldly, they can reach almost any place. Vegetation, walls and fences they can't see make that hard on purpose.
- **The islanders won't.** They are frightened of the blank world and only travel where they can see the way. A person is **rescued** when a visible, mapped route connects them to where they need to go.
- So the player's job is not to unlock places for themself but to make places visible for others.

### Surveying with the measuring chain

The first tool is a **20 m measuring chain**. It works like a real one:

1. The player hooks one end of the chain to a **known point** — a town landmark or a stake they've already surveyed.
2. They walk away. The chain pays out behind them, **sagging on the ground** while slack. It can't stretch past 20 m.
3. When they reach the spot they want, they **pull the chain tight**. A taut, straight chain gives a measurement; if a tree, wall, building or hill is in the way, the chain can't lie straight and there's no measurement.
4. They **drive a stake** at that end. The stake now has one measured distance.
5. To fix the stake's position, they measure to it from a **second known point**.

No floating range ring or preview lines: the chain itself shows its reach (it pulls taut at 20 m) and whether the way is clear.

**Open question:** Do stakes link automatically to their nearest two neighbours (the current prototype), or only through measurements the player makes with the chain? The chain mechanic above suggests the latter. **Proposed:** links come only from chain measurements.

### Levels of "finished"

How finished an area looks depends on **how well it is surveyed**:

| Band | Look | What it takes |
|---|---|---|
| Full | Full color and texture; paths and roads visible | Inside a triangle of **fixed** points |
| Faded | Desaturated toward black and white; paths still visible | Along measured distances and around stakes |
| Sketched | Ink outlines on white, like an unfinished drawing | The edges of surveyed ground; anything not tied to the town |
| Blank | Pure white, flat: nothing shows through | Unsurveyed |

- **A single distance is not enough for color.** A measured distance only brings the land along it to Faded or Sketched.
- **Full color needs verified triangulation.** A stake becomes **fixed** when it has been measured from **two known points** (town landmarks or other fixed stakes). Two distances from two known points pin down exactly where a point is. Land inside a triangle of fixed points comes back in full color.
- **Color only comes from the town.** Work not tied back to the town's surviving map can only reach Sketched.
- The town square's surviving map is fully mapped from the start, with landmarks around its edge that count as known points.
- Bands blend smoothly into each other.
- **Open question:** Do islanders need a route in full color, or is Faded (paths visible) enough to rescue them?

### Trapped by your tools

The player is limited by their abilities and instruments, not by locked doors.

- At the start the player has only the measuring chain. A chain is laid along the ground, so on a slope it gives the wrong horizontal distance: **without a height-measuring tool, the chain can't measure across steep ground.** The player is confined to the gentle land around the town.
- Finding a **height tool** (for example a clinometer or surveying telescope) lets measurements cross slopes, opening the hills.
- **Contour lines** appear on the map only once the player has a height tool.
- Each later tool opens new terrain in the same way (water crossings, cliffs, distant islands seen only from towers).

## Setting: Renaissance mechanical fantasy

A fictional world inspired by the Renaissance and by inventor-engineers such as Leonardo da Vinci, with clockpunk elements. Civilization advanced through mathematics, geometry, natural forces and mechanical engineering — **no combustion, electricity or steam**. Devices are incredibly precise but made mostly of wood, brass and canvas.

The world might feature:
- Windmills and watermills, pulley-powered elevators, aqueducts and suspension bridges.
- Mechanical computers and calculating wheels.
- Observatories, lighthouses and navigation towers.
- Wood-and-canvas flying machines and small pedal-powered airships.
- Mountain villages and largely uncharted territory beyond the island's known roads.

Mood: curiosity, discovery, craftsmanship, invention. (The disappearing world is the one fantastical rule; **Open question:** is there an in-world explanation for why mapping makes places visible?)

The look and feel draws on classic third-person adventure games — exploration, a living town, areas that open up as you gain tools — with an entirely original world, characters and art.

## Story

### Grandfather

The player's **grandfather** is the cartographer who made the island's great map. When the map is destroyed he is in poor health and can't survey the island himself.

- He lives in town (**Open question:** where — a workshop near the town hall? a house with a view over the square?).
- **The player can visit him at any time.** He'll explain how to survey, how to use a newly found tool, or give a hint about a problem — but only when asked.
- This replaces forced tutorials: experienced players can ignore him; anyone stuck knows where to go.
- His health and spirits could improve as the island comes back to life.

### Before the accident (opening)

_To be written._ A short opening on the island while it is still fully mapped and alive: the town, the town hall where the great map is kept, the islanders, and Grandfather at work. It makes the loss felt, and teaches walking and the camera.

### The accident (inciting incident)

The great map is destroyed by **an accident**, not a villain. Everything except the **main town square** fades to white.

**Open question:** What happens? Some possibilities:
- A storm blows in the town hall's windows and soaks the map; the ink runs.
- A lamp or candle tips over and the map burns.
- A mechanism in the town hall (a map-winding device or clock) fails and tears it.
- The player causes it by accident — giving them a personal reason to put it right.

### The quest

The islanders are trapped where they are: without the map they can't see the roads to get food or travel, and they're too frightened to walk into the blank world. The player takes up Grandfather's tools and sets out to remap the island.

**Open questions:**
- Who is the player character (name, age, relationship to the town)?
- How does the story end — the whole island remapped, the great map redrawn, Grandfather recovered?

## The player's tools

Grandfather's instruments, found as new areas are surveyed and opened. Each opens new ground and quietly brings in a new idea.

| Tool | What it does in play | The idea behind it |
|---|---|---|
| Measuring chain (20 m) | Measure distances between points on gentle ground | Distance, scale, triangulation by distances |
| Compass | Take bearings | Direction and bearings |
| Angle finder | Measure angles between landmarks | Angles and degrees |
| Height tool (clinometer / surveying telescope) | Measure across slopes; reveals contours | Angles of elevation, tangent |
| Triangulation instrument | Fix far-off points from two stations without walking there | Laws of sines and cosines |
| Mechanical calculating wheel | Navigation over long distances | Unit circle and trigonometric functions |

**Open question:** Where is each tool found, and in what order?

## Transportation

The island is large. Transport improves as the game progresses, but the island should stay **open-ended enough that it could, in principle, be mapped entirely on foot** — faster transport saves time rather than being strictly required.

| Mode | Opens up |
|---|---|
| On foot | The town and nearby land |
| Horse | Long roads and inland regions |
| Boat | Coastline, rivers, other shores |
| Pedal-powered airship (one-person) | Mountains, cliffs, hidden valleys |

The airship is the final and most advanced vehicle: a small balloon and propeller the player pedals like a bicycle and steers with mechanical surfaces. The player can upgrade and personalize it.

## Learning by accident

The math is never the point, but it is always real:

- The player meets situations where understanding the math helps them do something they want to do.
- Instruments start simple and grow more capable; the ideas behind them come along naturally.
- Grandfather can explain the "why" to anyone who asks; nobody has to.
- No quizzes, no grades, no "solve this to open the door".

## Puzzle and mission ideas

- Fix a stake's position from two known points (the core chain loop).
- Get around a hedge or building that blocks the chain.
- Height of a tower or cliff from a distance and an angle (tangent).
- Width of a river without crossing it.
- Position of a distant island from two observation points.
- Steepness of a mountain road.
- Length of a proposed bridge.
- Navigating the airship by heading and distance (where sine and cosine quietly appear).

## Core gameplay loop

1. An islander or group needs something (a road to the farm, a route over the hills, a safe channel for boats).
2. The player explores the blank area, works out how to survey it with the tools they have, and takes measurements.
3. The area inks back into view; people's lives visibly improve.
4. They travel the route to check their work.
5. New tools, transport or regions open up. If unsure how a new tool works, they can visit Grandfather.

## Regions and progression

**Open question:** Which island regions (farmland, harbor, forest, mountains, outer islands…) open in what order, with which tool?

| Region | Key tool | Transport | Notes |
|---|---|---|---|
| Town square | — | Foot | Only area still visible after the accident |
| Town plain | Measuring chain | Foot | Gentle ground; first surveying |
| | | | |

## Controls and camera

Controller or keyboard and mouse.

| Action | Controller | Keyboard and mouse |
|---|---|---|
| Move (relative to the camera) | Left stick | W A S D |
| Rotate the camera (horizontally and vertically) | Right stick | Mouse |
| Zoom the camera | **Open question** (e.g. click right stick to cycle) | Scroll wheel |
| Interact / use tool | **Open question** (e.g. A) | E or left click |
| Switch tool | **Open question** (e.g. D-pad) | Number keys or Q |

- **Camera:** third-person, orbiting the player like classic 3D adventure games. The player rotates it freely, independent of which way the character is moving.
- Movement is relative to the camera: pushing forward walks away from the camera.

## Art and audio direction

- Stylized, bright, low-poly 3D, seen from a third-person orbiting camera.
- Wood, brass and canvas; warm Renaissance colors in mapped areas against the stark white of unmapped ones.
- The inking-in moment is the signature visual and deserves the most polish.
- Original characters and art throughout.
- Audio: _to be written_ (clockwork ticks, chain rattle, quill scratches, period-inspired music).

## Developer tools (testing builds only)

Tools for tuning the game while it is being made. They appear only in debug/testing builds, never in released ones.

- **Reveal tuning panel:** sliders for how far each band spreads, chain length, the town map's radius, the steepest slope allowed without a height tool, and a switch to unlock the height tool.
- **Coverage view:** a heat map showing why an area looks the way it does.
- A way to save tuned values so the best settings become the game's defaults.

## Ideas set aside

These were earlier goals, now dropped or postponed. Kept here in case they return.

- Touch-first, one-finger controls and a mobile version.
- A web version for school Chromebooks and classroom use (teacher notes, lesson selection, curriculum mapping).
- A villain who erases the map.

## First playable slice (proposal)

Prove the most important question first: **is it fun to bring the world back by surveying it?**

- The town square in full color, with a gentle plain around it and a farm the townsfolk can't reach.
- A player character with camera-relative movement and an orbiting third-person camera (controller and keyboard and mouse).
- The measuring chain working as described: hook it to a known point, walk, pull tight, drive a stake, fix stakes from two known points.
- Distances bring Faded and Sketched; fixed triangles bring full color.
- Grandfather in town, able to explain the chain when asked.
- Once the path to the farm is visible end to end, an islander walks it.
