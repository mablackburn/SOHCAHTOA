# SOHCAHTOA — Game Design

> Living document. Items marked **Open question** are decisions still to make. Update this file whenever a decision is made.

## The game in one paragraph

A single-player 3D adventure, played with a controller or keyboard and mouse, on an island where the world can only be seen once it has been mapped. On the night the player arrives to take over from their grandfather, his house burns down and the island's great map with it. Everything outside the town square is gone, black by night and blank white by day, and the islanders are trapped, unable to see the roads to their farms, markets and homes. Their grandfather, who made the original map 60 years ago, is too old to do it again — so the player takes up his wooden, clockwork surveying instruments and re-measures the island piece by piece. Each properly surveyed area returns to sight and color, reopens roads for the people, and leads to new tools, new transport and new regions. Grandfather is always there to visit for advice and to explain a newly found tool, but never forces a lesson on anyone.

The distinguishing idea: **it's an adventure first.** Fun comes first; learning trigonometry is a happy accident of becoming a good cartographer, never the point and never homework.

## Direction (decided)

- **Fun first.** It's an adventure game. The math is how the world works, not a lesson the player is put through.
- **Learning by accident.** Players pick up real surveying and trigonometry because it makes them better at the game. Nothing is graded.
- **No tutorials: the whole game is one.** Playing it is learning how map making really goes. Each tool does an honest job until the land defeats it, and that opens just enough of the map to reach the tool that copes. Nothing stops the game to teach; Grandfather calls out advice near town, and explains more to anyone who visits.
- **Every tool, never one tool.** The game should hold as many real map-making tools as possible, and the player uses whichever they like. Nothing forces a particular one: **the whole island can be mapped with just the chain and the clinometer.** Other tools make the work quicker, easier or more interesting. The aim is to get the player excited about exploring and mapping the whole island.
- **Walk anywhere.** The whole world can be walked whether or not it's been surveyed; nothing is closed off because it isn't on the map yet. (Water waits for the boat.) An accurate measurement counts however the player made it, except that a sighting needs a line that can really be seen (see "A sighting needs a clear view").
- **Controller or keyboard and mouse.** Touch and mobile are no longer the focus.
- **Authentic, diegetic tools.** No floating UI rings or always-on overlays. Information comes from the instruments themselves (a chain you can see go slack and tight, a stake in the ground, the map in the journal), not from heads-up graphics. Stakes in the world don't show what they're connected to or how far apart they are.
- **Real cartography, unexplained.** Doing it wrong means the map doesn't come back; the game itself never says why. Only Grandfather does: he calls out while the player works near town, and explains more if visited.
- **Looks:** Forward+ renderer (real lighting, shadows, ambient occlusion). Blank paper stays pure white by day (see "Day and night").
- **Engine:** Godot for the prototype. **Open question:** whether the finished game moves to Unity or Unreal for its looks.
- **Platforms:** PC and Mac first, Nintendo Switch later. Web, mobile and classroom versions are no longer goals (see "Ideas set aside").

## The central mechanic: the world exists only when it is mapped

In this world, places are only visible when they are recorded on the island's special map paper. The land is still physically there, but unmapped areas are blank white. **People are always visible** — only places fade.

- Surveying an area properly brings it back: color, texture, roads and paths reappear.
- This is the reward loop. The player watches the world ink itself in as a direct result of their measurements.
- Islanders react immediately: once a road to the farm is mapped, people start walking it again; the market reopens; boats leave the harbor.

### Unmapped land: pure white, but all there

- **Only people and animals show in the white,** out to a certain distance; beyond it they sink into it too. The player's own stakes show as well, since surveying needs them. Nothing else does, not even Grandfather's survey stones until they're found.
- **Lost in the white (decided):** away from mapped land a white fog closes in, until even the mapped land can't be seen. After a while out in the thick of it, the player is offered a way back to the last mapped place they stood. It's only an offer. Every distance and time is tunable.
- Unmapped land is **pure white and flat** — like an RTS fog of war, but white. Trees, walls, hedges and buildings there can't be seen at all.
- **The player can go anywhere.** Nothing stops them walking into the blank world; if they know where to go, or explore boldly, they can reach almost any place. Vegetation, walls and fences they can't see make that hard on purpose.
- **The islanders won't.** They are frightened of the blank world and only travel where they can see the way. A person is **rescued** when a visible, mapped route connects them to where they need to go.
- So the player's job is not to unlock places for themself but to make places visible for others.

### Day and night

Time passes, so the island never feels like something mapped in one afternoon. All of this is decided; the numbers are in the tuning panel's Day and night tab.

- **The sun moves,** and the shadows with it. A day is about 24 minutes of play to start with: 16 of daylight, 2 each for sunset and sunrise, 4 of night. Time stops when the game is paused.
- **The white follows the sky.** As the sun sets it goes through sunset colours, and at night it's a **very dark grey**, never pitch black. At dawn it comes back to white.
- **Dark works exactly like white.** It's the same unmapped land under the same rules: what shows, what's hidden, how the player gets lost and how land comes back. Only its colour changes.
- **Every night has a full moon.** Mapped land is softly lit by it, and so are people and the player's stakes.
- The night sky comes back with the map as the day sky does, so the first stars are straight overhead.
- **Light belongs to the map.** Lamps and torches only work where the land is mapped: one on unmapped land stays dark, and light from one on mapped land stops where the map stops.
- **Seeing at night:** a stake or a stone can be made out, and sighted, from up to 50 m if a lamp lights it or the player's torch is burning (the painted bands throw its light back). Otherwise only as far as the chain is long. Grandfather says so when the dark is why a sighting failed. The chain itself works as it does by day, since it isn't a matter of seeing.
- **The player's walking stick is also a torch.** It's always with them and never takes up room in the pack. It's in their hand when that's free, and slung on the pack, still burning, when it isn't. Off the map it goes dark, and comes back by itself.
- **Later:** a brighter lantern for the pack, to be set down where it's wanted and give much more light.
- **Nobody has to wait for morning (decided):** the player can rest until sunrise by a lit lamp, or with Grandfather.
- **The map page keeps one fixed light.** Its shadows are off; a switch in the tuning panel brings them back.
- **The map and the journal are read by what light there is (decided):** dim and bluish by moonlight, brighter and warm by the lit torch or a lamp, and plain by day. The torch can be lit with the map open. Sliders are on the tuning window's Map page ("At night").

**Open question:** what do the islanders do at night? For now, the same as by day.
### Surveying with the measuring chain

The first tool is a **20 m chain** (metal links, a brass tally tag every 2 m). **It was never meant for map making.** It's the town's old well chain, made to drop straight down and find how deep the water is; in the emergency it does the job, but only on flat ground. (**Decided:** an improvised tool. **Proposed:** the well chain.) It works like a real surveyor's chain:

1. The player **hooks** one end of the chain over the red point on top of a stake, a founding marker or a survey stone. They all have the same top, so it's plain what the chain can be measured from (**decided**).
2. They walk away. The chain pays out behind them, hanging between the marker and their hand (never down at ground level). It's a physical tether: **they can't walk more than 20 m from where it's hooked.**
3. The chain **catches on trees, walls and buildings**. Walk round one and it wraps round it; walk back the way you came to unwrap it.
4. They **pull the chain tight** (hold a button; they stop walking while pulling). **In Explore mode the chain is always tight by itself (decided)**, so this step is only in Cartographer mode.
5. They **read the chain**: at another stake, or on open ground, driving a new stake. The reading goes into the field book. The chain stays hooked at the stake just reached, ready for the next leg.

**In the hands (decided):** the chain is in the player's real hands, with what isn't paid out hanging in a coil from one fist, smaller the more is out. The hand nearer the chain pays it out. Pulling tight, they turn to face it, lean back and pull with both. How it looks never changes a reading.

**Decided:** links come **only from chain measurements the player makes**. Nothing links automatically.

### The rules of real surveying, never spelled out

The game follows real cartography. **When the player does something wrong, the map simply doesn't come back** — no error messages, no warnings. The one voice that says why is Grandfather's (see "Grandfather").

- **A reading is the chain's real length along its path.** It's only a good measurement if it matches the true horizontal distance (within about 15 cm).
  - **Kinked round an obstacle**: the chain's path is longer than the straight line → reads long → no good.
  - **Slack** (not pulled tight; Cartographer mode only): the sag adds length → no good. (Walking the chain out to its full 20 m pulls it tight on its own.)
  - **On a slope**: a chain laid along a slope reads longer than the horizontal distance → no good beyond gentle slopes. A height tool later lets the chain be held level.
  - The chain lies over the ground between its ends, so a hump or hollow in between reads long too, even when both ends are at the same height.
  - Accuracy is a proportion of the distance, like real survey work ("1 in 200" = 0.5%), so a short chain on a hillside fails as surely as a long one. At 0.5% the chain works on ground up to about a 10% slope (6°): the flat town plain, not the hills.
- **One distance doesn't fix a point.** A stake is **fixed** once good measurements reach it from **two fixed points** (town landmarks or other fixed stakes) — two distances from two known points pin down where it is.
- **Thin triangles don't count.** If the two lines meet at a very shallow or very wide angle (under 20°, or over 160°), the stake isn't fixed — just like a real surveyor's "weak geometry".
- Bad readings stay in the field book as written; re-measuring the same pair replaces the old reading.

### A sighting needs a clear view (decided)

A guess never counts. If something solid stands between the instrument and what it's pointed at, the sighting is no good, even when the player guesses right that something is behind it. Houses, walls, hedges, trees and hills all block the view; water and people don't.

- **The alidade already works this way:** what's hidden isn't written down.
- **The clinometer works this way too:** if the white band can't be seen, the angle is left out and only the chain's own length is written down. On a slope that reads too long, so the land stays white, and Grandfather says something's in the way. On flat ground the chain is right by itself, so it still counts.
- **The chain is different:** it's a real object that bends round things, so it isn't a matter of seeing.
- Seeing past things is then a puzzle of its own (see "Puzzle and mission ideas").

### The map and the journal

**Tab** (View button on a controller) brings up the map or the journal, and pauses the game. The backpack has its own button.

- **Map page:** the player's own map, plotted the way a surveyor plots a field book — only from what they recorded, never from the true world.
  - The Founding Triangle: the town square's corners (△), its sides labelled 24, 32 and 40 m, and a right-angle mark. The page is blank until it's drawn.
  - A stake with one reading from a plotted point: a short **compass arc** at that distance.
  - A stake with readings from two plotted points: drawn **where the two arcs cross**, using the readings. Bad readings put it in the wrong place, or the arcs don't meet. The short arcs stay on the page where they cross, as on a real plot: a crisp X is a strong fix; arcs that barely part (the two points nearly in line from the stake) are a weak one that won't count. The player learns to read this; nothing says it in words.
  - Every reading between plotted points: a pencil line labelled with the reading. Stakes in the world show none of this.
  - **Marks fade once a stake is pulled up:** its lines, distances, arcs and ring stay on the page as faint pencil, so the map keeps its history without the clutter. How faint is tunable ("Marks of pulled stakes").
  - A north arrow and a scale bar (it picks a round number of metres as you zoom).
  - Mapped land is coloured like the world's ground, but softer (like a hand-coloured plot): grass green, rocky slopes grey-brown, the town square stone.
  - The page looks made by hand, all generated in code (no painted assets needed): aged paper with grain, fibres, stains, browned edges and fold creases; ink lines that wander slightly and overshoot their corners; a watercolour wash that's uneven and darker where it dried at its edges; scalloped tree symbols with shadows; and **hachures** — short strokes running downhill on steep ground, the way old maps showed hills. Hachures start at about the steepest slope the chain can measure, so they quietly mark where the chain won't work. All tunable on the panel's Map page tab.
  - **The map paints the world (lore).** The island's colour comes from the map, which is why it must be drawn and painted accurately. So mapped land in the world takes the map page's own softened, watercolour palette (the same Paint softness and Watercolour settings), the two share one colour for everything. The world's light follows the sun and the moon. The page can draw shadows by a fixed light of its own, but they're **off (decided)**, so they never disagree with the world's.
  - **Open question:** a hand-lettering font for labels (free open-licence fonts exist; needs a download).
  - **Explore mode only:** the real buildings (dark gray), walls, hedges, trees, paths and river, wherever the land is mapped (full color), and a "you are here" arrow for the player.
  - **Cartographer mode:** no "you are here" and no objects for free. Buildings, trees and other objects have to be surveyed before they appear (**Open question:** how — offsets from a chain line, as real chain surveyors did?).
  - Zoom with the mouse wheel or D-pad; move the page by dragging, WASD or the left stick; middle click or R3 puts it back.

### Map, journal and backpack in the player's hands

Nothing opens as a flat menu. The camera comes in close on something the player really has:

- **Journal:** held in the player's hands. **A / D** turn its pages: what Grandfather has drawn about each tool, and later the player's own pictures (see "Art and audio direction").
- **Map:** also in their hands. Going between journal and map, the camera stays still: one goes down and the other comes up.
- **Backpack:** the camera moves round to the pack on the player's back, and its grid shows in the pack itself.
- **Two buttons (decided).** **Tab** is always the map or the journal, whichever was used last (the very first time, the journal), and **Q / E** go from one to the other. **I** is always the backpack. Wanting the map should never bring up the backpack. Each goes straight to its own from the other, and pressed again goes back out.
- On a controller the backpack is D-pad up. That zooms the map, moves about in the pack and picks what to say, so it opens the pack only while walking about.

### The backpack

Choosing what to take is part of the puzzle, so space is tight on purpose. Not physics-based, and our own design.

- A modern-style pack on the player's back, always visible.
- **The one on the tripod keeps its space in the pack.** To look back along a slope, the clinometer has to be the one on it.
- **Things with their own place, which never use up space:** stakes in a side pocket, as many showing as are left; the tripod on the other side; the chain, hung on the outside when it isn't in the player's hands.
- **Everything else goes in a grid,** 3 x 3 to start. The grid's size and how much room each tool takes are in the tuning panel, to be settled by playing.
- **One tripod for every tool.** Each tool is separate and goes on the same tripod; the open pack is where the player picks which. The tripod comes with the first tool found. Nobody explains that it fits them all, unless playtesting shows it's needed.
- **A tool that doesn't fit goes home,** to a chest near Grandfather in the square, where tools can be swapped. It moves into his house once he has one. Nothing is ever lost.
- Later the horse and buggy, then the airship, have storage of their own for more tools, working the same way.

### Levels of "finished"

How finished an area looks depends on **how well it is surveyed**:

| Band | Look | What it takes |
|---|---|---|
| Full | Full color and texture; paths and roads visible | Inside a triangle of **fixed** points whose sides are all good measurements (or two town landmarks) |
| Faded | Desaturated toward black and white; paths still visible | Along good measurements tied back to the town |
| Sketched | Ink outlines on white, like an unfinished drawing | The edges of surveyed ground; good measurements not tied to the town |
| Blank | Pure white, flat: nothing shows through | Unsurveyed, or measured badly. A stake on its own reveals nothing. |

- **A single distance is not enough for color.** A measured distance only brings the land along it to Faded or Sketched.
- **Full color needs verified triangulation.** A stake becomes **fixed** when it has been measured from **two known points** (town landmarks or other fixed stakes). Two distances from two known points pin down exactly where a point is. Land inside a triangle of fixed points comes back in full color.
- **Color only comes from the town.** Work not tied back to the founding triangle can only reach Sketched.
- **A wrong measurement keeps the land white.** If a stake that isn't fixed yet has a wrong measurement, everything measured to it goes blank, good measurements included, until the wrong one is taken again. So the player sees at once that something is off, though not what (that's Grandfather's job). A stake that good measurements still fix is never wiped.
- **A triangle hung from one stake doesn't fill.** Three good sides fix its shape but not which way it points: it could swing round that stake. It keeps its normal shading, and Grandfather calls out that it needs pinning from a second stake.
- Bands blend smoothly into each other.
- **Decided (to be confirmed by playing):** Faded is enough for islanders to travel, because paths are visible there. The whole route must be visible, end to end; if part of it disappears while someone is walking, they stop until it's back.

### The sky comes back with the map

The sky starts as blank paper too. It comes back **from straight up, downwards**, as the island is mapped:

- **Map completion** = the share of the **whole island** in full color (mapped), hills, forests and river included. **Decided:** the whole island, on purpose — the sky not yet reaching the horizon is a reason to keep exploring, and the island should be beautiful enough that people want to.
- The sky shows from straight up (90°) down to an angle of 90° × (1 − completion): a small patch overhead at first, down to 45° at 50%, the whole sky at 100%. A faint pencil line marks where it stops.
- It's the game's only sense of overall progress, and it's in the world, not a number on screen.
- The camera can tilt up far enough to see straight up.

### Two ways to play: Explore and Cartographer

The player picks how much of the paperwork they want to do. **The fieldwork is nearly the same in both:** the chain, stakes, obstacles and the hidden rules of real surveying all apply. Apart from pulling the chain tight, the modes differ only in what happens on the map.

**Explore mode** (for players who just want to drive stakes):
- **As relaxed as it can be without being tedious (decided).** The chain is always tight, with no button to hold. Nothing in this mode mentions pulling it.
- The map draws itself from the field book.
- A stake measured from two known points is fixed. That's the whole job.
- Land fills in when it's **closed all the way round** by measured sides between fixed points (the founding triangle's sides count). It can have any number of corners: a four-sided patch with a house blocking both diagonals still fills. An open shape, such as two sides meeting at a corner, never fills, even though the missing side could be worked out. Working out missing sides is Cartographer mode's job.

**Cartographer mode** (for map lovers and mathematicians):
- The chain hangs loose until the player pulls it tight, and a loose one reads long.
- The field book records readings, but the map stays the player's own drawing. They plot each stake themselves from its readings.
- They rule lines between plotted points and enter each line's length themselves, working it out from the triangles (law of cosines, and angles once angle tools exist).
- Land fills in only where the player's drawing is right. A wrong plot or a wrong length leaves it blank, and the game never says which one is wrong (same rule as in the field).
- **Ruled lines:** a line can only be ruled between two fixed points, closing a triangle whose other two sides were measured, so drawing never invents anything the survey doesn't already pin down.

**Decided:** both modes exist; the math is required only in Cartographer mode, which the player opts into.

**Open questions:**
- Can the player switch modes mid-game, and what happens to land already filled in? (Proposal: switch any time from Grandfather or the settings; filled land stays filled.)
- What exactly does the player draw in Cartographer mode: compass arcs with dividers, or typed distances, or both?
- Does Cartographer mode earn anything extra (a finer-looking map, a title from the town), or is the satisfaction the reward?

### The Founding Triangle

- **The town square is a triangle.** Its three corners are marked by old carved stone pillars with brass caps. They are permanent, and every survey on the island starts from them.
- **Lore and culture:** the town was founded on this triangle. Its sides are known by heart, and its shape runs through the town's traditions, buildings and sayings (**Open question:** festivals, the town crest, a founding story, the "first surveyors").
- **Proposed shape:** a 3-4-5 right triangle (24, 32 and 40 m), the simplest right triangle there is, which suits a town (and a game) built on trigonometry. Easy to change.
- **The first thing the player does, with Grandfather:** draw the founding triangle on their map. This brings the town square back into view and makes its corners known points. Until then nothing is known and nothing is revealed.
- The founding triangle's sides count as known; the player never has to measure them.

### Grandfather's survey stones

- When he made the great map, Grandfather set **carved stones with brass caps**, like the founding markers, **in pairs** at places worth coming back to. The white hides them until the player comes close (or maps the land they stand on); a stone found stays found. The pair on the river's far bank only shows once its land is mapped. Grandfather says roughly where they are.
- A stone starts out unknown. Once it's been measured in properly it's **known for good**: it can't be pulled up, and a bad reading later doesn't undo it. From a pair of known stones the player can start a new survey, so no one has to measure all the way from the founding triangle again.
- So each pair works as a foothold, and reaching the next one is a natural goal. Now: along the west road, each side of the river, two pairs along the farm road, and at the farm. Every new region gets a pair.
- **Some are lamps (decided, not built yet).** Some of these permanent markers carry a light, like a lamp post, and light the land round them at night once it's mapped (see "Day and night").
  - **Never a solid post:** the player has to be able to stand an instrument on the exact spot and look out from it, and sight to it from elsewhere, so the middle stays open at eye height.
  - **Proposed shape:** three slim legs, like a tall tripod, with the lamp hung from the top exactly over the brass cap and its red point. A leg can still be in the way from some directions, which is a small puzzle in itself.
  - One of each pair is a lamp. **Other lamps, which aren't markers, light the roads and villages (decided).**
- On the map page they're △, like the founding corners. Grandfather tells the player about them.

### Trapped by your tools

The player is limited by their abilities and instruments, not by locked doors.

- At the start the player has only the measuring chain. A chain is laid along the ground, so on a slope it gives the wrong horizontal distance: **without a height-measuring tool, the chain can't measure across steep ground.** The player is confined to the gentle land around the town.
- Finding a **height tool** (for example a clinometer or surveying telescope) lets measurements cross slopes, opening the hills.
- **Contour lines** appear on the map only once the player has a height tool.
- Each later tool opens new terrain in the same way (water crossings, cliffs, distant islands seen only from towers).

## Setting: Renaissance mechanical fantasy

A fictional world inspired by the Renaissance and by inventor-engineers such as Leonardo da Vinci, with clockpunk elements. Civilization advanced through mathematics, geometry, natural forces and mechanical engineering — **no combustion, electricity or steam** (no engines; lamps and hearths do burn, and so can a house). Devices are incredibly precise but made mostly of wood, brass and canvas.

The world might feature:
- Windmills and watermills, pulley-powered elevators, aqueducts and suspension bridges.
- Mechanical computers and calculating wheels.
- Observatories, lighthouses and navigation towers.
- Wood-and-canvas flying machines and small pedal-powered airships.
- Mountain villages and largely uncharted territory beyond the island's known roads.

Mood: curiosity, discovery, craftsmanship, invention. (The disappearing world is the one fantastical rule; **Open question:** is there an in-world explanation for why mapping makes places visible?)

The look and feel draws on classic third-person adventure games — exploration, a living town, areas that open up as you gain tools — with an entirely original world, characters and art.

## Story

### A page for each tool

Every tool the player has gets a page in the journal, the chain from the start. At first it only shows the tool. **Grandfather draws how it's used**: the chain when the player asks him about it, the staff and the clinometer on the first visit with them. Under the drawing are **notes that fill in with what he has really told the player**, when asked or when he calls out a mistake. So the page is a record of what's been learned, never a manual handed over at the start. Later tools get a page the same way.

### Grandfather

The player's **grandfather** is the cartographer who made the island's great map. He mapped it 60 years ago, and **keeping the map safe has been his main work ever since (decided).** Now he's getting old, and the player is coming to take over from him. When the map is destroyed he can't survey the island again himself.

- **His house burns down on the first night (decided)**, so at the start he has none, and tools that don't fit in the pack are kept in a chest near him in the square. Once he has a house again it becomes home base (**Open question:** where — a workshop near the town hall? a house with a view over the square?).
- **At the start he helps the player draw the Founding Triangle on their map**, which brings the town square back. Everything after that builds on its corners.
- **He calls out while the player works near town.** When a reading is spoiled, a speech bubble appears on the side of the screen he's on, saying what went wrong: the chain is loose, it's caught round something, the ground slopes, the clinometer wasn't on the mark, something stood in the way of it, or there's a hump between the stakes. When he's in view the bubble hangs by him. He says it in full the first time, then only now and then. It shows the player he's always there to teach. Far from town they're out of earshot and on their own.
- **He knows where the next tool is,** and says so when visited. When the land beats the tool in hand, he calls the player over: "Come and see me. I know what you need."
- **He can come along.** From the start, the player can ask him to walk with them, and send him home whenever they like. He follows slowly, a few steps behind. Asked about the stake the player is standing at, he says how it stands: sure, tied to only one sure place, or something written down wrong. On foot he can't leave the valley the town is in: he waits at its edge a while, then goes home by himself, so "he's in the square" stays true for everyone who says so. He isn't afraid of the white, unlike the islanders. Later the horse's buggy can take him further. Always the player's choice.
- **People say which way.** Whenever someone sends the player somewhere, they name the compass direction, in bold in the speech bubble. The farmer can be talked to from the start, and says the farm is southeast; the river is west.
- **The player can visit him at any time.** He'll explain how to survey, how to use a newly found tool, or give a hint about a problem. He's where the hidden rules come out: "pull the chain tight or it reads long", "a chain bent round a tree measures the tree, not the distance", "you need two known points to fix a stake", "don't make your triangles too thin".
- **Talking is a choice of questions (decided).** People say their piece, then the player picks what to ask, or leaves. Everyone on the island has something to say, if only good luck; more comes later. Speech bubbles are small, go by themselves, and can be closed.
- This replaces forced tutorials: experienced players can ignore him; anyone stuck knows where to go.
- His health and spirits could improve as the island comes back to life.

### The first night (opening, decided; not built yet)

1. **Arrival.** The player comes by boat, at night, to the fishing town on the coast. The whole island is still mapped, but in the dark they can't see much of it.
2. **The dock.** Their grandfather meets them with the horse and buggy, to take them to his house for the night.
3. **The ride.** They talk on the way. He asks his grandchild questions, and tells them about the island: how he mapped it 60 years ago, and how keeping the map safe is his main work. He's getting old, and the player has come to take over from him.
4. **The fire.** As they pull up, his house is on fire. It burns down, and the map with it.
5. **The dark.** The world goes dark around them as the map is lost, and he laments that they'll have to map the entire island once again.

What makes it work:
- **The player never sees the island whole.** They only glimpse it by lamplight, so everything they bring back later is new to them too.
- At night, lost land is black (see "Day and night"). **Proposed:** the player first sees the white when the sun comes up the next morning, and that's where play begins, with the founding triangle.
- **Proposed:** the lamps along the road light the ride out, and go out one after another as the map burns.
- **Proposed:** his questions are answered the way people are talked to everywhere else, by picking a reply, so the player says a little about who they are.

**Open questions:**
- What starts the fire? It's **an accident, not a villain** (decided).
- Where is his house? The ride has to end close enough to the town square to walk there.
- Where is the fishing town? It isn't the town with the square, so it's a region of its own to win back, and a good place for the boat.
- What becomes of the horse and buggy, and the boat, after that night? They're meant to come later in the game.
- How much is played and how much is watched? (Proposal: the player can look around all through the ride.)
### The quest

The islanders are trapped where they are: without the map they can't see the roads to get food or travel, and they're too frightened to walk into the blank world. The player takes up Grandfather's tools and sets out to remap the island.

**The player is a visitor (decided).** They have never been to the island before. They've come to take over from their grandfather as keeper of the map, and it's lost on the night they arrive (see "The first night"). He enlists his grandchild to help him make it again, because he can no longer do everything it takes. So nobody on the island knows them, and nothing should suggest they know the place. More story to come.

**Open questions:**
- Who is the player character (name, age)?
- How does the story end — the whole island remapped, the great map redrawn, Grandfather recovered?

## The player's tools

**The rule (decided):** the chain and the clinometer are enough to finish the island (see "Every tool, never one tool"); every other tool is a better way to do something, not a key.

**The natural path:** the well chain maps the flat town plain and the flat road southeast to the farm. The farmer, home again, gives the player a sighting staff. That makes the river, out west, easy to measure across, and on the far bank is Grandfather's old hut with his clinometer. With that, the hills open up.

Grandfather's instruments, found as new areas are surveyed and opened. Each opens new ground and quietly brings in a new idea.

| Tool | What it does in play | The idea behind it |
|---|---|---|
| The old well chain (20 m) | Measure distances between points on gentle ground | Distance, scale, triangulation by distances |
| The farmer's sighting staff | Straight lines, by eye, far further than the chain | Straight lines crossing at a point |
| Groma or cross-staff (later) | Right angles; plant it and walk away from it | Perpendiculars, congruent triangles |
| Scope (built, not yet on the island; see "The scope") | See further, and sight further with the alidade | Magnification, small angles |
| Compass | Shows which way is north; take bearings. How it works in play is still to be figured out (see "The compass") | Direction and bearings |
| Angle finder | Measure angles between landmarks | Angles and degrees |
| Height tool (clinometer / surveying telescope) | Measure across slopes; reveals contours | Angles of elevation, cosine, tangent |
| Triangulation instrument | Fix far-off points from two stations without walking there | Laws of sines and cosines |
| Mechanical calculating wheel | Navigation over long distances | Unit circle and trigonometric functions |

**Open question:** Where is each tool found, and in what order?

### The scope

**Decided:**
- Used by itself, it lets the player look further into the distance. It gets a D-pad button of its own: D-pad down is the one still free (the compass was going to have it, so that needs another way in).
- With the scope and the alidade both in the backpack, the alidade can map **twice as far** (160 m rather than 80 m by day).

**Built (Jan 2027), to be judged in play:**
- V or D-pad down raises it to the player's eye and lowers it again. They stand still and look round through a round brass-rimmed view, 4 times bigger. It's held in the hand, so it never takes the tripod, and it works with the chain hooked.
- Through it, stakes, stones and people show twice as far off, in the haze and the white too. By eye alone nothing changes: seeing further takes looking through something.
- With both in the pack the alidade's own view is twice as big, so a stake at 160 m looks as one at 80 m did. It's twice as far at night too: 100 m by a lamp or the torch, and two chains' lengths without.
- It does nothing from Grandfather's chest, and says where it is.
- It takes 2 x 1 squares, so alidade, clinometer and scope just fill the pack.
- Grandfather has his own words for "too far" when the scope is on the alidade.

**Open questions:** where it's found, and when. Until then it's switched on in the tuning window's Backpack page. Its page in the journal, with Grandfather's drawing, waits for that.

### The compass (to be figured out)

**Decided:** a compass is a tool the player finds along the way, a real thing they take out and look at. **It's never on screen all the time**, as the strip along the top is in many games.

**Open questions**, all still to be figured out before it's built:
- How is it used? (Proposal: hold a button to raise it in the player's hand and look down at it while walking, and let go to put it away. The scope takes the last free D-pad button, so it needs another.)
- Is it only for finding the way, or for surveying too? Taking a bearing to something could be one more accurate measurement, with its own hidden rules.
- Where is it found, and when? People already name compass directions when they send the player somewhere, and the map has a north arrow, so it helps from the first journey out of town.
- Does it take up room in the backpack, or have a place of its own like the chain and the stakes?

### Sighting a slope (the clinometer)

Every part of real map making should have its own step in play, so the clinometer is used, not just carried (decided):

- Every stake and founding pillar has one white band 0.95 m up, and the clinometer stands on a tripod exactly as tall. Stakes are red rods and stones are thick pillars, but both are 1.2 m tall with a brass cap and the same small red point on top, exactly over the centre (**decided**): it's what the chain hooks over, and what the alidade is lined up with. Because the two heights match, the line of sight runs parallel to the slope and the angle read is the slope's angle.
- In play: hook the chain, walk to the next stake, pull tight, then look back with the clinometer. First person: tilt until the cross-wires sit on the band; a weighted string shows the angle on a brass scale. Read it, and the field book gets the flat distance, chain length x cos(angle).
- Explore mode does that sum for the player. **Proposed:** Cartographer mode gives them the chain length and the angle and leaves the sum to them.
- Flat ground doesn't need it: the chain alone is good enough up to about a 10% slope. Skipping it on a hill spoils the reading.
- What can go wrong, and Grandfather explains: not on the mark (it matters more the steeper the ground), something in the way of the view, or a hump between the stakes, which needs a stake on top and a measurement down each side.

### Long straight lines (the sighting staff)

- **Decided:** a very simple tool with one direction only, found before the clinometer. It replaced a groma, which was too complicated this early and only ever used for one line. The groma (or cross-staff) can come later, for right angles, as something you plant and walk away from. A **scope** is a separate tool, found later somewhere on the island.
- The farmer gives it to the player once they're home (they plough straight by it).
- **It's an alidade (decided):** the same bar, slit and thread, but off its pole and onto the tripod like every other tool. It's the first tool found, so the tripod comes with it.
- It's a real kind of instrument: a bar with a slit at one end and a thread at the other, which surveyors call an alidade when it lies on a drawing table. Here it's on a pole. It measures nothing: it shows whether things are in one straight line, as far as the eye can see.
- In play (first person): stand it at a stake or on open ground, and shuffle until two things sit on the thread, one behind the other. Write it down. That drives a stake where the staff stands, and the prompt says so.
- **The map only cares whether it's accurate, not how it was done.** Every reading or sighting is a line the point must be on: a chain reading is a circle, a sighting is a straight line. Where any two cross at 20° or more, the point is fixed. So a stake in line with the far one from two places, or a line and one chain reading, both work.
- A good sighting between two fixed points counts as a known side, so land can fill in across water nobody has crossed. A sighting that's off (more than 0.5°, tunable) keeps the land white, like a wrong reading.
- **Grandfather draws it.** The first time the player visits him with the staff, he sketches the whole method in four small pictures. It opens at once and stays on the staff's page in the journal, to look at by the river.
- In Explore mode an accurate sighting draws its line on the map page as soon as it's taken; an inaccurate one leaves nothing.
- Grandfather explains: not two things on the thread, two things not in line, lines that cross too thinly, and something too far off to make out.
- Its limits: no distances, no angles, and only as far as the eye can make out (**decided:** about 80 m). Stakes and stones fade away as they near that, walking about as well as through the staff (**decided**), so what can be seen can be sighted. The scope, found later, is what sees further (see "The scope").

### The sea

- **It's a real island (decided):** water all the way round, about 470 m across, with a beach. The sea stops the player as the river does, until there's a boat, so nobody can walk off the edge of the world. Anyone who ends up in the water or under the ground anyway is put back where they last stood on mapped land.
- **The sea comes back with the land beside it** (to be judged in play): nobody can survey water, so it shows up to 60 m past mapped land, further as the map is completed, and all of it at the end. In the white it can't be seen, like the river.
- Completion counts only the land.

### The river

- About 25 m wide, more than the 20 m chain. Nobody can walk into water; crossing it freely waits for the boat.
- **The bridge is always there to walk over,** mapped or not, level with the banks. The hamlet folk won't cross a bridge they can't see, so two of them stand on the far bank, the only sign from this side that there's anything there.
- **The first bold step (decided):** there's nothing on the far bank to measure to, so the player has to walk out over the bridge into the white and drive a stake there. This is where the game teaches, early on, that a map begins by going somewhere you can't see. Grandfather says so when the player first reaches the river, cheers when the far stake goes in, and draws it. The two old stones on that bank stay hidden until its land is mapped, so they can't stand in for the stake.
- Two ways to measure across, once a stake stands over there: sight lines to it from this bank with the staff, or, more slowly, the chain with stakes driven into the bridge in short zigzag pairs. Both are honest measuring, so both count.
- The boat comes later, for the coast and longer trips. **Open question:** the rest of the river's design.

### Stakes: a limited bag

- The player carries a limited bag of survey stakes (10 to start; tunable). Every stake standing in the ground comes out of the bag.
- Standing at one of their own stakes, they can **pull it up** to carry it again. Its readings stay in the field book, so land it helped map stays mapped; but it can't be hooked to or measured to any more. (Real surveyors work this way: once a point is written down, the numbers matter, not the peg.) The founding markers never move.
- So the bag limits how many points you can work from at once. Crossing big ground with a chain takes a lot of stakes, and that's part of why better tools are worth finding: instruments that fix far-off points without walking there need far fewer.
- Better equipment and transport raise how many stakes you can carry (**Open question:** which upgrades, and how many each — a bigger bag, a handcart, a pack animal, a boat?).
- Looking into the backpack shows how many are in the bag and in the ground.

## Transportation

The island is large. Transport improves as the game progresses, but the island should stay **open-ended enough that it could, in principle, be mapped entirely on foot** — faster transport saves time rather than being strictly required.

| Mode | Opens up |
|---|---|
| On foot | The town and nearby land |
| Horse | Long roads and inland regions |
| Boat | Coastline, rivers, other shores |
| Pedal-powered airship (one-person) | Mountains, cliffs, hidden valleys |

**The horse pulls a buggy (later).** The player rides in it on the first night. It can take Grandfather out of the valley to help, if the player wants him, and carries more equipment: the backpack won't hold every tool.

The airship is the final and most advanced vehicle: a small balloon and propeller the player pedals like a bicycle and steers with mechanical surfaces. The player can upgrade and personalize it.

## Learning by accident

The math is never the point, but it is always real:

- The player meets situations where understanding the math helps them do something they want to do.
- Instruments start simple and grow more capable; the ideas behind them come along naturally.
- Grandfather can explain the "why" to anyone who asks; nobody has to.
- No quizzes, no grades, no "solve this to open the door".
- The one exception is opt-in: in **Cartographer mode** the player chose to do the map's math themselves (see "Two ways to play"). Explore mode never asks for a number.

## Puzzle and mission ideas

- Fix a stake's position from two known points (the core chain loop).
- Get around a hedge or building that blocks the chain.
- Height of a tower or cliff from a distance and an angle (tangent).
- Width of a river without crossing it.
- Find a place to stand where two things can be seen past whatever is in the way.
- Work at night from one lit marker to the next.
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
| Town plain | Well chain | Foot | Gentle ground; first surveying |
| The farm (southeast) | Well chain | Foot | A flat road through the hills. The farmer gives the sighting staff |
| River and the hamlet (west) | Sighting staff, or the chain over the bridge | Foot, over the bridge | Flat. The clinometer is at Grandfather's old hut on the far bank |
| The hills | Clinometer | Foot | Everywhere away from the roads |
| The fishing town (on the coast) | **Open question** | **Open question** | Where the player lands on the first night |
| | | | |

## Controls and camera

Controller or keyboard and mouse.

| Action | Controller | Keyboard and mouse |
|---|---|---|
| Move (relative to the camera) | Left stick | W A S D |
| Rotate the camera (horizontally and vertically) | Right stick | Mouse |
| Sprint | Click left stick (until it's let go) | Hold Shift |
| Walk slowly | Hold RB, or push the stick less | Hold Ctrl |
| Pick what to say | Left stick or D-pad | W / S or wheel |
| Close a speech bubble, leave a conversation | B | X |
| Go back, when lost in the white (hold) | D-pad left | B |
| Zoom the camera (off for now, a tuning option) | None yet (the D-pad zooms only the map) | Scroll wheel |
| Swing the camera behind the player | Click right stick | Middle mouse |
| Use tool (hook, read the chain, drive a stake) | A | E or left click |
| Pull the chain tight (hold; Cartographer mode only) | RT | Right mouse or F |
| Take out / put away the tool | Y | Q |
| Pull up one of your stakes | X | G |
| Light the torch, or put it out | D-pad right | T |
| Game menu | Menu (Start) | Esc |
| Look at the map or the journal (the last one used), and back out | View | Tab |
| Switch between journal and map | LB / RB | Q / E |
| Look into the backpack, and back out | D-pad up (B to go back out) | I |
| Turn the journal's pages | Left stick or D-pad | A / D |
| In the backpack: pick up or put down a tool | A | Click or Space |
| In the backpack: turn a tool on its side | X | R |
| In the backpack: put a tool on the tripod | Y | F |

- **Camera:** third-person, orbiting the player like classic 3D adventure games. The player rotates it freely, independent of which way the character is moving.
- It turns and follows smoothly rather than sticking rigidly to the hand, and stays at a fixed distance. How much and how far are tunable.
- **Obstacles (decided):** the camera never jumps to a new place. It looks a little to each side for walls, trees and hills about to get between it and the player, and glides in before they do and back out after. How early and how quickly are in the tuning window's Camera page.
- **Being tried:** the character always facing where the camera looks, so they're only seen from behind (a switch in the tuning panel).
- Carrying the alidade slows the player down, for getting into line.
- Movement is relative to the camera: pushing forward walks away from the camera.

## Art and audio direction

- Stylized, bright, low-poly 3D, seen from a third-person orbiting camera.
- Wood, brass and canvas; warm Renaissance colors in mapped areas against the stark white of unmapped ones.
- **Distance looks soft (decided):** far land, buildings, trees and people pale gently toward a soft blue-grey, like the far washes of a watercolour. Nearby things stay clear, and blank paper stays pure white however far off. **The haze clears as the island is mapped (decided),** by the same completion as the sky, so the finished island is seen clear to its far hills, with just a little left to keep them far off. A very light blur of the far distance goes with it and stays. All tunable.
- The inking-in moment is the signature visual and deserves the most polish.
- Original characters and art throughout.
- **The player's own pictures (later):** a "screenshot" is the character painting what they're looking at, as a watercolour in the same style as the map, not a photo. How to do it is still to be worked out.
- Audio: _to be written_ (clockwork ticks, chain rattle, quill scratches, period-inspired music).

## Developer tools (testing builds only)

Tools for tuning the game while it is being made. They appear only in debug/testing builds, never in released ones.

- **Tuning window:** every slider, in a window of its own beside the game (on the other screen if there is one), so the game can be seen while things change.
- **Automatic moves:** the player and the camera move by themselves, over and over if wanted (turning, walking, running, round a house, between trees), so settings can be changed while it happens. The player is put back afterwards.
- **Reveal page of the window:** sliders for how far each band spreads, chain length, the town map's radius, the steepest slope allowed without a height tool, and a switch to unlock the height tool.
- **Coverage view:** a heat map showing why an area looks the way it does.
- **Measurement truth:** draws every measurement in the world, green if good and red if bad, with its reading and the true distance.
- A way to save tuned values so the best settings become the game's defaults.

- **Start the game over / swap with the game set aside:** begin again without losing the game in progress.

## Saving

- **Decided:** the game saves by itself, all the time, and carries on from there next time. No save points, and nothing on screen about it.
- It keeps what the player did: stakes, field book, tools, who has said what, how far the farmer has got, and where the player stands (and the time of day). The chain comes back unhooked.
- What's mapped is worked out again on loading, so a saved game keeps up with changes to the island and the rules.
- The game opens on a **title page**: Continue, New game, Quit. New game asks first, and sets the old game aside.
- **Esc or the controller's Menu button** pauses, with Resume, Tuning (testing only), Save and go to title, Save and quit.
- **Later:** more than one saved game.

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
