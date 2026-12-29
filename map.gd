# The world: a buried kingdom, from the gate in the desert down to what's under it.
#
#   [ Gate ]
#      |            (dig in under the doors)
#   [ Hall ] - [ Wells ] - [ Shrine ]
#      |            (the seal in the floor)
#   [ Undergrowth ] - [ Nest ] - [ Edge ]
#
# Each build_ function draws one room: fill() for cut stone, and blob(), slab() and vein()
# for anything natural, which comes out with uneven edges. STONE is for ever; ROCK can be
# blasted. You jump about 37 pixels high and 60 far, so a ledge taller than that needs a trick.
extends RefCounted

const Beetle := preload("res://beetle.gd")
const Crawler := preload("res://crawler.gd")
const Critter := preload("res://critter.gd")
const Boss := preload("res://boss.gd")
const Watcher := preload("res://watcher.gd")

enum { EMPTY, STONE, SAND, WATER, WET, BIRD, GLASS, ROCK, WOOD, OIL, FIRE, LAVA, AETHER, STEAM, VINE, MELT, OBSIDIAN }

const SCREEN := Vector2i(320, 180)
const GATE := Vector2i(1, 1)
const HALL := Vector2i(1, 2)
const WELLS := Vector2i(2, 2)
const SHRINE := Vector2i(3, 2)
const UNDER := Vector2i(1, 3)
const NEST := Vector2i(3, 1)
const EDGE := Vector2i(4, 1)
const TEST_ROOM := Vector2i(0, 0)   # not joined to anything: the pause menu takes you there
const START_ROOM := GATE
const START_POS := Vector2i(120, 300)
# Where each room is in the world (left, top) and how big it is (width, height).
# Rooms that touch are joined wherever both have a way out at that spot.
const PLACES := {
	GATE: Rect2i(0, 0, 1000, 420),
	HALL: Rect2i(480, 420, 760, 560),
	WELLS: Rect2i(1240, 560, 700, 420),
	SHRINE: Rect2i(1940, 630, 420, 280),
	UNDER: Rect2i(560, 980, 900, 470),
	NEST: Rect2i(1460, 1174, 520, 280),
	EDGE: Rect2i(1980, 1110, 560, 340),
	TEST_ROOM: Rect2i(0, 0, 320, 180)}
const ON_MAP := Rect2i(0, 0, 2540, 1454)         # the part of the world the big map shows
const TEST_ON_MAP := Rect2i(0, 1200, 320, 180)   # the test room isn't really anywhere
const NAMES := {GATE: "The Gate", HALL: "The Hall of Hands", WELLS: "The Wells", SHRINE: "The Shrine",
	UNDER: "The Undergrowth", NEST: "The Nest", EDGE: "The Edge", TEST_ROOM: "Glass Room"}
const TEST_POS := Vector2i(52, 106)
# Where teleporting drops you in each one.
const ARRIVE := {GATE: START_POS, HALL: Vector2i(214, 300), WELLS: Vector2i(8, 340), SHRINE: Vector2i(10, 104),
	UNDER: Vector2i(296, 100), NEST: Vector2i(4, 114), EDGE: Vector2i(8, 154), TEST_ROOM: TEST_POS}
# The rest spots: how far across the room, and the floor they stand on.
const RESTS := {HALL: Vector2i(303, 464), WELLS: Vector2i(628, 360), SHRINE: Vector2i(46, 122),
	UNDER: Vector2i(236, 200)}
const NEEDS_STICKY: Array[Vector2i] = [UNDER, NEST, EDGE]

var w  # the world, which owns the cells

func _init(world) -> void:
	w = world

func start() -> Vector2i:
	return START_POS

func arrive(room: Vector2i) -> Vector2i:
	return ARRIVE[room]

# Zero if there isn't one in this room.
func rest(room: Vector2i) -> Vector2i:
	return RESTS.get(room, Vector2i.ZERO)

func place(room: Vector2i) -> Rect2i:
	return PLACES[room]

func on_map(room: Vector2i) -> Rect2i:
	return TEST_ON_MAP if room == TEST_ROOM else place(room)

# Which room is at this spot in the world?
func room_at(spot: Vector2i) -> Vector2i:
	for room: Vector2i in NAMES:
		if room != TEST_ROOM and place(room).has_point(spot):
			return room
	return w.NOWHERE

# Draws a room into the world's cells and returns what's special about it: veils (you can
# walk through, sand and water can't), doors, creatures and so on.
func build(room: Vector2i) -> Dictionary:
	var info := {"veils": [], "doors": [], "pickup": Rect2i(), "gem": Rect2i(),
		"birds": [], "bugs": [], "critters": [], "cracks": [], "shards": [], "ledges": [], "boss": null, "beams": [],
		"size": place(room).size,
		"sights": [],     # where the camera looks up if you stand still: the area, and what to look at
		"skies": [],      # edges of the room that look open, not like stone
		"flows": [],      # where something keeps welling up: x, y, what, how often, and how much there may be
		                  # (in the whole room, or only in its "home" if it has one)
		"path": Rect2i(), # where stone made from lava is saved
		"signs": []}      # places where a little picture of a mouse button shows, until you've done it
	w.set_size(info.size)
	w.cells.resize(w.W * w.H)
	w.cells.fill(EMPTY)
	match room:
		GATE: build_gate(info)
		HALL: build_hall(info)
		WELLS: build_wells(info)
		SHRINE: build_shrine(info)
		UNDER: build_under(info)
		EDGE: build_edge(info)
		NEST:
			walls()
			build_nest(info)
		TEST_ROOM:
			walls()
			build_glass_room(info)
	close_edges(info)
	return info

# Rough caves can eat through the edge of the room. Only the real ways out stay open.
func close_edges(info: Dictionary) -> void:
	var open := {}
	for veil: Rect2i in info.veils:
		if veil.size.x == 1 and (veil.position.x == 0 or veil.position.x == w.W - 1):
			for y in range(veil.position.y, veil.end.y):
				open[Vector2i(veil.position.x, y)] = true
	for y in w.H:
		if not open.has(Vector2i(0, y)):
			w.fill(0, y, 4, 1, STONE)
		if not open.has(Vector2i(w.W - 1, y)):
			w.fill(w.W - 4, y, 4, 1, STONE)

func walls() -> void:
	w.fill(0, 0, w.W, 4, STONE)
	w.fill(0, w.H - 8, w.W, 8, STONE)
	w.fill(0, 0, 4, w.H, STONE)
	w.fill(w.W - 4, 0, 4, w.H, STONE)

# --- Natural shapes ---
var next_seed := 1

func shape(kind: int, x: float, y: float, a: float, b: float, thick: float, mat: int, only: int, rough: float, big: float) -> void:
	next_seed += 13
	SandCore.shape(w.cells, w.W, PackedFloat64Array([kind, x, y, a, b, thick, mat, only, rough, big, next_seed]))

# A round shape: its middle, and half its width and height.
func blob(x: float, y: float, a: float, b: float, mat := EMPTY, rough := 7.0, big := 22.0, only := -1) -> void:
	shape(0, x, y, a, b, 0, mat, only, rough, big)

# A box with uneven sides: left, top, width, height.
func slab(x: float, y: float, wide: float, high: float, mat := EMPTY, rough := 3.0, big := 14.0, only := -1) -> void:
	shape(1, x + wide / 2.0, y + high / 2.0, wide / 2.0, high / 2.0, 0, mat, only, rough, big)

# A tunnel (or a root, or a crack) from one spot to another.
func vein(x: float, y: float, to_x: float, to_y: float, thick: float, mat := EMPTY, rough := 4.0, big := 16.0, only := -1) -> void:
	shape(2, x, y, to_x, to_y, thick, mat, only, rough, big)

# Turns part of one thing into another, in patches. much: 0 = none of it, 1 = all.
func patches(area: Rect2i, from: int, to: int, much: float, wide := 24.0, high := 18.0, soft_edge := 0.0) -> void:
	next_seed += 5
	SandCore.roughen(w.cells, w.W, PackedFloat64Array([area.position.x, area.position.y, area.size.x, area.size.y,
		from, to, wide, high, much, next_seed, soft_edge]))

# Vines growing up from the ground (or down from the roof), wherever there's a surface.
func greenery(area: Rect2i, many: int, tall: int, hanging := false) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = many * 31 + area.position.x
	for k in many:
		var x := dice.randi_range(area.position.x, area.end.x - 1)
		var y := area.end.y - 1 if hanging else area.position.y
		var step := -1 if hanging else 1
		while area.has_point(Vector2i(x, y + step)) and not w.cells[(y + step) * w.W + x] in [STONE, ROCK]:
			y += step
		if not area.has_point(Vector2i(x, y + step)):
			continue
		var sway := dice.randf() * 6.0
		for n in dice.randi_range(3, tall):
			var at := Vector2i(x + int(sin(n * 0.35 + sway) * 1.6), y - n * step)
			if at.x < 5 or at.x > w.W - 6 or at.y < 5 or at.y > w.H - 9 or w.cells[at.y * w.W + at.x] != EMPTY:
				break
			w.cells[at.y * w.W + at.x] = VINE
			if n % 3 == 0:
				var leaf: int = at.y * w.W + at.x + (1 if n % 2 else -1)
				if w.cells[leaf] == EMPTY:
					w.cells[leaf] = VINE

# --- Ways out. A thin veil keeps sand and water from leaving the screen. ---
func open_left(info: Dictionary, top: int, bottom: int) -> void:
	w.fill(1, top, 3, bottom - top, EMPTY)
	info.veils.append(Rect2i(0, top, 1, bottom - top))

func open_right(info: Dictionary, top: int, bottom: int) -> void:
	w.fill(w.W - 4, top, 3, bottom - top, EMPTY)
	info.veils.append(Rect2i(w.W - 1, top, 1, bottom - top))

func open_up(info: Dictionary, left: int, right: int) -> void:
	w.fill(left, 1, right - left, 3, EMPTY)
	info.veils.append(Rect2i(left, 0, right - left, 1))

# The ledge over the hole lets you up through it, and down if you press down.
func open_down(info: Dictionary, left: int, right: int) -> void:
	info.ledges.append(Rect2i(left, w.H - 8, right - left, 2))
	info.veils.append(Rect2i(left, w.H - 8, right - left, 8))

# A door that opens for good once its cup holds enough of the right thing.
func add_door(info: Dictionary, door: Rect2i, cup: Rect2i, kind: int, need: int) -> void:
	w.fill(door.position.x, door.position.y, door.size.x, door.size.y, STONE)
	info.doors.append({"door": door, "cup": cup, "kind": kind, "need": need, "open": 0})

# A gate that's only up while water runs into its drain. It locks open for good
# once you've walked through.
func add_gate(info: Dictionary, door: Rect2i, drain: Rect2i) -> void:
	w.fill(door.position.x, door.position.y, door.size.x, door.size.y, STONE)
	info.doors.append({"door": door, "cup": drain, "kind": WATER, "need": 0, "open": 0,
		"gate": true, "running": 0, "locked": false})

# A wall that only something fast can break.
func add_crack(info: Dictionary, wall: Rect2i) -> void:
	w.fill(wall.position.x, wall.position.y, wall.size.x, wall.size.y, STONE)
	info.cracks.append({"wall": wall, "broken": false})

# Loose sand in soft waves. It's all real, so you can suck up every bit.
func dunes(left: int, right: int, ground: int, high: float) -> void:
	for x in range(left, right):
		var wave := 0.55 + 0.45 * sin(x * 0.031 + 0.6) + 0.22 * sin(x * 0.083 + 2.0)
		var edge := minf(minf(x - left, right - 1 - x) / 30.0, 1.0)
		var tall := int(high * maxf(wave, 0.0) * edge)
		w.fill(x, ground - tall, 1, tall, SAND)

# --- The rooms ---
# Evening in the desert, in front of doors made for somebody much bigger than you. They
# haven't opened for a very long time. But small things live here, and they know a way in.
func build_gate(info: Dictionary) -> void:
	walls()
	info.skies = [Rect2i(0, 0, 1000, 4), Rect2i(0, 0, 4, 300)]
	w.fill(0, 350, 1000, 70, STONE)
	# Dunes, higher toward the west.
	for x in range(4, 996):
		var tall := 22.0 + 12.0 * sin(x * 0.012 + 1.0) + 6.0 * sin(x * 0.041) + 40.0 * smoothstep(110.0, 0.0, x)
		if x > 560:
			tall = lerpf(tall, 9.0 + 3.0 * sin(x * 0.05), smoothstep(560.0, 660.0, x))
		w.fill(x, 350 - int(tall), 1, int(tall), SAND)
	# The steps up to the doors, worn round. They're drawn as part of the front, behind you.
	w.fill(590, 344, 240, 6, STONE)
	w.fill(610, 338, 200, 6, STONE)
	# Under the doors the stone has sunk, and sand has run in. This is the way.
	for y in range(338, 412):
		var half := 24 if y > 372 else 24 + (372 - y) / 2
		w.fill(710 - half, y, half * 2, 1, SAND)
	open_down(info, 686, 734)
	info.ledges.pop_back()   # nothing to stand on: you dig through and drop
	info.signs.append({"area": Rect2i(670, 300, 90, 70), "what": "dig"})
	info.signs.append({"area": Rect2i(230, 270, 120, 90), "what": "suck"})
	# A fallen column on the way, half buried, and the top of another one: too high to jump.
	slab(330, 318, 74, 14, ROCK, 1.5)
	w.fill(456, 230, 38, 10, STONE)
	info.shards.append({"at": Vector2(475, 220), "taken": false})
	info.sights = [[Rect2i(500, 200, 400, 200), Vector2(710, 180)], [Rect2i(60, 200, 160, 140), Vector2(330, 200)]]
	# Cliffs shut the place in.
	slab(934, 40, 70, 330, STONE, 9.0, 30.0)
	slab(900, 250, 60, 110, ROCK, 8.0, 20.0)
	for x: int in [250, 290, 520, 640, 690, 860]:
		info.critters.append(Critter.new(w, Critter.HOPPER, Vector2(x, 300)))
	info.critters[4].errand = Vector2(712, 336)   # shows you the way in

# You drop in through the roof, a very long way up. Giants kneel along the walls, holding
# out their hands. The one in the middle still wants something: a bowl that's upside
# down, so only magic stays in it.
func build_hall(info: Dictionary) -> void:
	w.cells.fill(STONE)
	slab(18, 40, 724, 462, EMPTY, 3.0, 26.0)
	w.fill(18, 440, 724, 60, EMPTY)
	open_up(info, 206, 254)
	w.fill(206, 4, 48, 50, EMPTY)
	# What fell in with the roof.
	for y in 74:
		var half := int(y * 1.5)
		w.fill(maxi(230 - half, 18), 426 + y, mini(half * 2, 330 - maxi(230 - half, 18)), 1, SAND)
	w.fill(286, 480, 34, 20, EMPTY)   # but not on the fire
	w.fill(320, 470, 6, 30, STONE)
	w.fill(280, 470, 6, 30, STONE)
	w.fill(280, 464, 46, 6, STONE)
	w.fill(286, 470, 34, 30, EMPTY)
	# The bowl. It has a last bit of magic in it.
	w.fill(398, 398, 62, 5, STONE)
	w.fill(394, 398, 5, 20, STONE)
	w.fill(459, 398, 5, 20, STONE)
	w.fill(399, 403, 60, 1, AETHER)
	# The seal in the floor it's joined to.
	w.fill(405, 500, 48, 52, EMPTY)
	open_down(info, 405, 453)
	info.ledges.pop_back()
	add_door(info, Rect2i(405, 500, 48, 12), Rect2i(399, 403, 60, 14), AETHER, 160)
	info.doors[0].seal = true
	# Along the walls: ledges, and stairs that lost most of their steps.
	for k in 11:
		info.ledges.append(Rect2i(20 if k % 2 == 0 else 74, 468 - k * 34, 44, 2))
	w.fill(18, 90, 170, 7, STONE)
	patches(Rect2i(18, 88, 172, 10), STONE, EMPTY, 0.36, 9.0, 5.0)
	slab(560, 210, 184, 16, STONE, 3.0)
	slab(640, 226, 104, 90, ROCK, 6.0, 18.0)
	info.shards.append({"at": Vector2(700, 270), "taken": false})
	blob(700, 272, 20, 14, EMPTY, 2.0)
	info.sights = [[Rect2i(330, 400, 220, 110), Vector2(429, 260)], [Rect2i(60, 380, 260, 120), Vector2(200, 340)]]
	# East, a doorway that sand has half filled.
	w.fill(620, 452, 124, 8, STONE)
	w.fill(620, 440, 30, 12, STONE)
	open_right(info, 460, 500)
	w.fill(742, 460, 18, 40, EMPTY)
	w.fill(756, 460, 4, 40, EMPTY)
	for x in range(560, 740):
		var tall := int(13.0 * sin((x - 560) / 180.0 * PI) + 4.0 * sin(x * 0.11))
		w.fill(x, 500 - maxi(tall, 0), 1, maxi(tall, 0), SAND)
	# Secret: a light in a stone, round a corner. Only something alive can get in there.
	w.fill(458, 498, 112, 2, EMPTY)
	w.fill(458, 500, 112, 10, STONE)
	w.fill(512, 470, 44, 30, STONE)
	w.fill(512, 487, 32, 13, EMPTY)
	w.fill(529, 474, 15, 13, EMPTY)
	info.cracks.append({"wall": Rect2i(532, 474, 9, 7), "broken": false, "orb": true})
	w.fill(532, 474, 9, 7, STONE)
	w.fill(464, 508, 92, 38, EMPTY)
	info.ledges.append(Rect2i(464, 523, 30, 2))
	info.ledges.append(Rect2i(466, 500, 24, 2))   # a grate: press down to go through
	info.doors.append({"door": Rect2i(466, 500, 24, 8), "cup": Rect2i(), "kind": AETHER, "need": 0, "open": 0, "orb": 0,
		"wire": [Vector2(536, 472), Vector2(552, 472), Vector2(552, 502), Vector2(490, 502)]})
	info.shards.append({"at": Vector2(544, 538), "taken": false})
	# Secret: the bowl over the east door moves a stone in the next room, for as long as
	# water runs into it. You can't be in both rooms. Your portal can.
	w.fill(691, 452, 24, 5, EMPTY)
	info.ledges.append(Rect2i(592, 474, 26, 2))
	info.doors.append({"door": Rect2i(), "cup": Rect2i(691, 452, 24, 5), "kind": WATER, "need": 0, "open": 0, "tide": true, "last": -9999,
		"wire": [Vector2(703, 458), Vector2(757, 458)]})
	info.birds.append(Beetle.new(w, Vector2(610, 190)))
	info.birds.append(Beetle.new(w, Vector2(38, 440)))
	for k in 5:
		info.critters.append(Critter.new(w, Critter.MOTH, Vector2(430 + k * 9, 430)))
	for x: int in [500, 530, 660]:
		info.critters.append(Critter.new(w, Critter.HOPPER, Vector2(x, 470)))

# Where they mixed things. Oil and a fire that never went out; then a lake of melted
# stone, with water beside it.
func build_wells(info: Dictionary) -> void:
	w.cells.fill(STONE)
	# The corridor in.
	w.fill(4, 300, 270, 60, EMPTY)
	slab(4, 286, 268, 30, EMPTY, 5.0, 18.0)
	open_left(info, 320, 360)
	w.fill(0, 320, 4, 40, EMPTY)
	# The oil well, and the pipe that still drips into it.
	w.fill(92, 360, 62, 26, OIL)
	info.flows.append({"at": Vector2i(122, 300), "mat": OIL, "every": 14, "most": 1700})
	# The fire bowl.
	w.fill(196, 348, 22, 3, STONE)
	w.fill(204, 351, 6, 9, STONE)
	info.flows.append({"at": Vector2i(207, 347), "mat": FIRE, "every": 1, "most": 34, "wide": 16})
	# Somebody walled themselves in.
	w.fill(244, 280, 14, 80, WOOD)
	w.fill(252, 280, 22, 80, EMPTY)
	w.fill(244, 280, 14, 80, WOOD)
	# The cavern.
	blob(440, 220, 190, 150, EMPTY, 16.0, 40.0)
	slab(262, 270, 60, 90, EMPTY, 2.0)
	w.fill(258, 300, 60, 60, EMPTY)
	# A spring of water comes down the wall into a pool.
	w.fill(266, 360, 44, 22, WATER)
	w.fill(258, 382, 60, 38, STONE)
	info.flows.append({"at": Vector2i(286, 240), "mat": WATER, "every": 5, "most": 5000, "home": Rect2i(266, 360, 44, 22), "fills": 960})
	# The lake.
	w.fill(330, 336, 236, 84, STONE)
	w.fill(334, 362, 226, 40, LAVA)
	w.fill(334, 336, 226, 26, EMPTY)
	w.fill(318, 360, 16, 60, STONE)
	info.path = Rect2i(334, 340, 226, 34)   # stone you make here stays
	w.fill(318, 336, 16, 24, EMPTY)
	info.signs.append({"area": Rect2i(300, 300, 34, 62), "what": "shoot"})
	# Islands hanging over it, for anyone who can fly.
	slab(400, 240, 56, 18, ROCK, 5.0, 12.0)
	slab(300, 176, 50, 16, ROCK, 5.0, 12.0)
	# The far shore, and the way up.
	w.fill(560, 360, 136, 60, STONE)
	blob(620, 300, 66, 62, EMPTY, 7.0)
	w.fill(560, 330, 110, 30, EMPTY)
	slab(640, 330, 44, 30, ROCK, 2.0)
	slab(562, 301, 46, 9, ROCK, 1.6)
	slab(636, 272, 44, 9, ROCK, 1.6)
	slab(562, 244, 50, 9, ROCK, 1.6)
	w.fill(600, 150, 100, 42, EMPTY)
	blob(596, 180, 44, 44, EMPTY, 5.0)
	w.fill(606, 192, 54, 50, EMPTY)
	slab(616, 219, 36, 9, ROCK, 1.0)
	w.fill(660, 192, 40, 8, STONE)
	# Water on this side too, for the way back.
	w.fill(568, 360, 40, 14, WATER)
	info.flows.append({"at": Vector2i(588, 318), "mat": WATER, "every": 5, "most": 5000, "home": Rect2i(568, 360, 40, 14), "fills": 550})
	w.fill(546, 350, 14, 52, STONE)
	open_right(info, 152, 192)
	# A room behind soft rock, with a mage who never left it.
	slab(486, 60, 80, 46, EMPTY, 3.0)
	vein(470, 86, 490, 86, 11, ROCK, 2.0)
	info.shards.append({"at": Vector2(540, 92), "taken": false})
	w.fill(486, 104, 80, 6, STONE)
	# Metal and roots in the walls.
	patches(Rect2i(330, 60, 260, 270), STONE, ROCK, 0.42, 30.0, 24.0, 12.0)
	greenery(Rect2i(262, 200, 70, 162), 18, 20)
	# The stone the bowl in the Hall moves. (See there.)
	w.fill(14, 368, 70, 44, EMPTY)
	w.fill(22, 360, 24, 8, STONE)
	info.ledges.append(Rect2i(40, 390, 28, 2))
	info.ledges.append(Rect2i(22, 372, 24, 2))
	info.doors.append({"door": Rect2i(22, 360, 24, 8), "cup": Rect2i(), "kind": WATER, "need": 0, "open": 0, "moon": HALL, "locked": false, "on": false,
		"wire": [Vector2(4, 362), Vector2(22, 362)]})
	info.shards.append({"at": Vector2(74, 404), "taken": false})
	info.birds.append(Beetle.new(w, Vector2(400, 150)))
	for k in 4:
		info.critters.append(Critter.new(w, Critter.MOTH, Vector2(200 + k * 8, 330)))
	info.critters.append(Critter.new(w, Critter.HOPPER, Vector2(290, 340)))
	info.critters.append(Critter.new(w, Critter.HOPPER, Vector2(590, 340)))

# A round room under a dome. One of them is still sitting here, holding something out to
# you. The magic has gathered under the roof and in an upturned bowl.
func build_shrine(info: Dictionary) -> void:
	w.cells.fill(STONE)
	blob(224, 170, 168, 142, EMPTY, 2.0, 30.0)
	w.fill(0, 236, 420, 44, STONE)
	w.fill(4, 70, 90, 40, EMPTY)
	open_left(info, 82, 122)
	w.fill(0, 82, 4, 40, EMPTY)
	w.fill(4, 70, 90, 52, EMPTY)
	w.fill(0, 122, 100, 114, STONE)
	# Steps down (and not quite back up).
	w.fill(100, 156, 22, 80, STONE)
	w.fill(122, 190, 22, 46, STONE)
	# The bowl, low enough to reach.
	w.fill(296, 160, 62, 5, STONE)
	w.fill(292, 160, 5, 22, STONE)
	w.fill(357, 160, 5, 22, STONE)
	w.fill(297, 165, 60, 17, AETHER)
	info.flows.append({"at": Vector2i(326, 181), "mat": AETHER, "every": 2, "most": 2300, "home": Rect2i(297, 165, 60, 17), "fills": 940})
	w.fill(170, 30, 110, 12, AETHER)
	# Sand has come in here too.
	for x in range(240, 385):
		w.fill(x, 236 - int(12.0 * sin((x - 240) / 145.0 * PI)), 1, int(12.0 * sin((x - 240) / 145.0 * PI)), SAND)
	info.pickup = Rect2i(221, 186, 6, 6)
	info.sights = [[Rect2i(20, 60, 380, 200), Vector2(224, 130)]]
	for k in 7:
		info.critters.append(Critter.new(w, Critter.MOTH, Vector2(200 + k * 9, 120)))

# Under the kingdom it's warm and wet, and full of things that have never heard of it.
func build_under(info: Dictionary) -> void:
	w.cells.fill(STONE)
	open_up(info, 325, 373)
	w.fill(325, 4, 48, 60, EMPTY)
	blob(300, 150, 150, 92, EMPTY, 14.0, 34.0)
	blob(120, 250, 100, 110, EMPTY, 16.0, 34.0)
	blob(620, 220, 270, 150, EMPTY, 20.0, 44.0)
	vein(400, 180, 480, 230, 46, EMPTY, 10.0, 26.0)
	# The shelf you land on.
	slab(200, 200, 230, 60, STONE, 3.0)
	w.fill(204, 200, 190, 30, STONE)
	w.fill(204, 150, 190, 50, EMPTY)
	# West: a pool under hanging roots.
	w.fill(20, 330, 190, 100, STONE)
	w.fill(48, 330, 140, 44, WATER)
	info.flows.append({"at": Vector2i(90, 170), "mat": WATER, "every": 5, "most": 8500})
	# The way back up from it.
	info.ledges.append(Rect2i(164, 298, 28, 2))
	info.ledges.append(Rect2i(150, 266, 28, 2))
	info.ledges.append(Rect2i(166, 234, 28, 2))
	vein(200, 230, 150, 300, 16, EMPTY, 3.0)
	slab(196, 300, 24, 32, ROCK, 3.0)
	# Down to the sand.
	vein(420, 220, 470, 300, 24, EMPTY, 5.0)
	slab(436, 246, 40, 12, ROCK, 3.0)
	# The bed of sand. Something sleeps in it.
	w.fill(450, 330, 380, 110, SAND)
	w.fill(450, 280, 380, 50, EMPTY)
	blob(640, 452, 230, 34, SAND, 6.0, 26.0, STONE)
	w.fill(0, 456, 900, 14, STONE)
	for x in range(450, 830):
		var high := 6.0 * sin(x * 0.05) + 4.0 * sin(x * 0.13 + 1.0)
		if high > 0.0:
			w.fill(x, 330 - int(high), 1, int(high), SAND)
	# Safe places: the tops of drowned towers.
	w.fill(560, 312, 34, 140, STONE)
	w.fill(558, 306, 38, 6, STONE)
	w.fill(690, 312, 30, 140, STONE)
	w.fill(688, 306, 34, 6, STONE)
	w.fill(830, 300, 70, 170, STONE)
	w.fill(806, 250, 90, 50, EMPTY)
	w.fill(860, 268, 40, 32, EMPTY)
	open_right(info, 300, 322)
	w.fill(840, 300, 60, 22, EMPTY)
	w.fill(830, 322, 70, 148, STONE)
	w.fill(812, 322, 20, 148, STONE)
	info.shards.append({"at": Vector2(66, 362), "taken": false})
	# High up, a ledge that only drifting things pass by.
	slab(600, 120, 90, 14, ROCK, 4.0)
	info.shards.append({"at": Vector2(646, 108), "taken": false})
	patches(Rect2i(4, 60, 890, 260), STONE, ROCK, 0.40, 36.0, 26.0, 10.0)
	greenery(Rect2i(20, 120, 420, 250), 70, 26)
	greenery(Rect2i(20, 60, 800, 200), 90, 42, true)
	# Secret: a dry bowl, much too high to pour into from down here. A portal can go up there.
	w.fill(20, 146, 50, 6, STONE)
	w.fill(20, 152, 14, 62, STONE)
	w.fill(34, 200, 32, 12, STONE)
	w.fill(37, 200, 26, 8, EMPTY)
	w.fill(34, 152, 40, 48, EMPTY)
	w.fill(160, 300, 90, 30, EMPTY)
	w.fill(188, 330, 160, 60, STONE)
	for k in 11:   # stairs, so you can walk out of the water
		w.fill(188 - (k + 1) * 5, 334 + k * 4, 5, 56 - k * 4, STONE)
	w.fill(240, 284, 90, 46, EMPTY)
	info.doors.append({"door": Rect2i(224, 304, 10, 26), "cup": Rect2i(37, 200, 26, 8), "kind": WATER, "need": 120, "open": 0,
		"wire": [Vector2(50, 211), Vector2(26, 224), Vector2(26, 340), Vector2(44, 378), Vector2(194, 378), Vector2(228, 332)]})
	w.fill(224, 296, 10, 34, STONE)
	info.shards.append({"at": Vector2(318, 320), "taken": false})
	info.watcher = Watcher.new(w, [Vector3(418, 170, 0.3), Vector3(110, 264, -0.4), Vector3(520, 196, 0.0), Vector3(668, 222, 0.5), Vector3(806, 262, -0.3), Vector3(748, 268, 0.2)])
	for spot: Vector2 in [Vector2(480, 200), Vector2(560, 236), Vector2(640, 180), Vector2(740, 230), Vector2(120, 240)]:
		info.critters.append(Critter.new(w, Critter.JELLY, spot))
	for x: int in [220, 260, 350, 470, 520]:
		info.critters.append(Critter.new(w, Critter.HOPPER, Vector2(x, 180 if x < 400 else 310)))
	info.critters[9].errand = Vector2(640, 322)   # it won't get there
	for k in 6:
		info.critters.append(Critter.new(w, Critter.MOTH, Vector2(230 + k * 12, 160)))
	info.bugs.append(Crawler.new(w, Vector2(650, 400)))
	info.bugs.append(Crawler.new(w, Vector2(780, 390), true))
	info.bugs.append(Crawler.new(w, Vector2(500, 390), true))

# The kingdom stops here. So does the sand.
func build_edge(info: Dictionary) -> void:
	w.cells.fill(EMPTY)
	info.skies = [Rect2i(0, 0, 560, 4), Rect2i(556, 0, 4, 340), Rect2i(300, 332, 260, 8)]
	walls()
	slab(0, 0, 130, 130, STONE, 8.0, 24.0)
	slab(0, 192, 330, 150, STONE, 5.0, 20.0)
	w.fill(0, 192, 316, 60, STONE)
	w.fill(0, 130, 130, 62, EMPTY)
	open_left(info, 170, 192)
	w.fill(0, 128, 4, 42, STONE)
	for x in range(30, 300):
		var tall := int(5.0 + 4.0 * sin(x * 0.06))
		w.fill(x, 192 - tall, 1, tall, SAND)
	info.finish = 262
	info.sights = [[Rect2i(30, 100, 230, 100), Vector2(320, 150)]]

# A low, rough ceiling that comes down at the sides, with old stalactites that never fall.
# The ones that do fall are in boss.gd.
func carve_cave() -> void:
	for x in range(4, 516):
		var deep := 13.0 + 5.0 * sin(x * 0.033 + 1.0) + 3.0 * sin(x * 0.087) + 1.5 * sin(x * 0.23)
		var side := maxf(1.0 - minf(x - 4, 515 - x) / 64.0, 0.0)
		deep += side * side * 52.0
		for tooth: Vector3 in [Vector3(98, 22, 7), Vector3(163, 15, 5), Vector3(214, 24, 7), Vector3(309, 20, 6), Vector3(352, 13, 5), Vector3(414, 25, 8)]:
			var near := 1.0 - absf(x - tooth.x) / tooth.z
			if near > 0.0:
				deep += pow(near, 1.4) * tooth.y
		w.fill(x, 4, 1, int(deep), STONE)

# The end: a deep bed of sand with something under it. The gem is only bait.
func build_nest(info: Dictionary) -> void:
	open_left(info, 106, 128)
	# A deep pit of sand between two banks.
	w.fill(4, 128, 44, 144, STONE)
	w.fill(472, 128, 44, 144, STONE)
	w.fill(48, 148, 424, 124, SAND)
	carve_cave()
	info.ledges.append(Rect2i(100, 117, 46, 2))
	info.ledges.append(Rect2i(374, 117, 46, 2))
	info.ledges.append(Rect2i(168, 88, 42, 2))
	info.ledges.append(Rect2i(310, 88, 42, 2))
	# Water, for bogging her down: a pool in the far bank and a hanging basin.
	# Both slowly fill up again.
	w.fill(482, 128, 24, 10, WATER)
	w.fill(238, 62, 44, 13, STONE)
	w.fill(241, 62, 38, 10, WATER)
	info.ropes = [Rect2i(239, 14, 1, 48), Rect2i(280, 14, 1, 48)]
	info.springs = [Vector2i(494, 128), Vector2i(260, 62)]
	info.boss = Boss.new(w)

# For trying out glass. A lens in the ceiling makes a hot sunbeam, and a mirror in
# the far ledge turns it along the gap, level with the ground. Sand shot into the
# beam melts onto the end of the ledge, so a bridge grows out from under you.
func build_glass_room(info: Dictionary) -> void:
	w.fill(4, 120, 60, 52, STONE)
	w.fill(252, 120, 64, 52, STONE)
	# A hopper: as you take sand from the bottom, more slides down.
	w.fill(27, 42, 3, 62, STONE)
	w.fill(4, 46, 23, 74, SAND)
	w.fill(64, 164, 188, 8, SAND)
	# Fell in? A shaft inside the ledge leads back up, even under a finished bridge.
	w.fill(44, 123, 14, 49, EMPTY)
	w.fill(58, 146, 6, 26, EMPTY)
	info.veils.append(Rect2i(44, 120, 14, 3))
	info.ledges.append(Rect2i(44, 120, 14, 2))
	info.ledges.append(Rect2i(44, 146, 14, 2))
	# The mirror is set in glass, and so is the light's way out of the ledge, so
	# spilled sand can't bury it.
	w.fill(252, 120, 55, 5, GLASS)
	info.beams.append({"lens": Vector2i(301, 4), "wide": 4, "mirror": 120})
	info.gem = Rect2i(282, 110, 6, 6)
