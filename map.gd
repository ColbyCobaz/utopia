# The world: a buried kingdom, from the gate in the desert down to what's under it.
#
#                               [ Gate ]
#            [      Flue      ]    |                  (dig in under the doors)
#   [ Kiln ] [Cistern][Sluice] [ Hall ] - [ Wells ] - [ Breach ] - [ Shrine ]
#                                  |                  (the seal in the floor)
#                      [ Pipes ][ Aqueduct ] [ Undercroft ]   (up to the Hall and the Wells)
#                           |        [ Roots ]
#           [ Cloister ] - [ Undergrowth ] - [ Falls ] - [ Spire ] - [ Nest ] - [ Edge ]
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
const Wings := preload("res://wings.gd")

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
const PUZZLE_ROOM := Vector2i(0, 1) # nor is this: puzzles about stepping through portals
const SMASH_ROOM := Vector2i(0, 2)  # and this: becoming the ball yourself
const TESTS: Array[Vector2i] = [TEST_ROOM, PUZZLE_ROOM, SMASH_ROOM]
const KILN := Vector2i(5, 2)        # west of the Hall: where you learn to throw it all at once
const CLOISTER := Vector2i(5, 3)    # west of the Undergrowth: where you learn to go through
# In between, for each thing you learn, rooms to use it in. (See wings.gd.)
const FLUE := Vector2i(6, 1)
const BREACH := Vector2i(7, 1)
const SLUICE := Vector2i(6, 2)
const CISTERN := Vector2i(7, 2)
const AQUEDUCT := Vector2i(6, 3)
const PIPES := Vector2i(7, 3)
const FALLS := Vector2i(6, 4)
const SPIRE := Vector2i(7, 4)
const CROFT := Vector2i(8, 2)       # under the Hall and the Wells: another way down...
const ROOTS := Vector2i(8, 3)       # ...and the way back up from the Undergrowth
const HIVE := Vector2i(8, 4)        # between the Spire and the Nest: something alive can be thrown too
const START_ROOM := GATE
const START_POS := Vector2i(120, 300)
# Where each room is in the world (left, top) and how big it is (width, height).
# Rooms that touch are joined wherever both have a way out at that spot.
const PLACES := {
	GATE: Rect2i(920, 0, 1000, 420),
	HALL: Rect2i(1400, 420, 760, 560),
	WELLS: Rect2i(2160, 560, 700, 420),
	SHRINE: Rect2i(3280, 630, 420, 280),
	UNDER: Rect2i(900, 1540, 900, 470),
	HIVE: Rect2i(2960, 1640, 360, 300),
	NEST: Rect2i(3320, 1734, 520, 280),
	EDGE: Rect2i(3840, 1670, 560, 340),
	KILN: Rect2i(0, 500, 480, 480),
	CLOISTER: Rect2i(340, 1540, 560, 470),
	SLUICE: Rect2i(920, 740, 480, 340),
	CISTERN: Rect2i(480, 740, 440, 340),
	FLUE: Rect2i(480, 500, 920, 240),
	BREACH: Rect2i(2860, 590, 420, 280),
	AQUEDUCT: Rect2i(1400, 980, 500, 260),
	PIPES: Rect2i(1160, 1240, 500, 300),
	FALLS: Rect2i(1800, 1600, 500, 350),
	SPIRE: Rect2i(2300, 1600, 660, 350),
	CROFT: Rect2i(1900, 980, 480, 260),
	ROOTS: Rect2i(1660, 1240, 440, 300),
	TEST_ROOM: Rect2i(0, 0, 320, 180), PUZZLE_ROOM: Rect2i(1980, 60, 2010, 324),
	SMASH_ROOM: Rect2i(2960, 340, 580, 244)}
const ON_MAP := Rect2i(0, 0, 4400, 2014)         # the part of the world the big map shows
const TEST_ON_MAP := Rect2i(2500, 380, 320, 180)   # the test room isn't really anywhere
const NAMES := {GATE: "The Gate", HALL: "The Hall of Hands", WELLS: "The Wells", SHRINE: "The Shrine",
	UNDER: "The Undergrowth", NEST: "The Nest", EDGE: "The Edge", KILN: "The Kiln", CLOISTER: "The Cloister", TEST_ROOM: "Glass Room", PUZZLE_ROOM: "Portal Puzzles",
	SMASH_ROOM: "Charged Launch", SLUICE: "The Sluice", CISTERN: "The Cistern", FLUE: "The Flue", BREACH: "The Breach",
	AQUEDUCT: "The Aqueduct", PIPES: "The Pipes", FALLS: "The Falls", SPIRE: "The Spire",
	CROFT: "The Undercroft", ROOTS: "The Roots", HIVE: "The Hive"}
const TEST_POS := Vector2i(52, 106)
# Where teleporting drops you in each one.
const ARRIVE := {GATE: START_POS, HALL: Vector2i(214, 300), WELLS: Vector2i(8, 340), SHRINE: Vector2i(10, 104),
	UNDER: Vector2i(296, 100), NEST: Vector2i(4, 114), EDGE: Vector2i(8, 154), KILN: Vector2i(464, 406), CLOISTER: Vector2i(540, 316), TEST_ROOM: TEST_POS,
	PUZZLE_ROOM: Vector2i(30, 156), SMASH_ROOM: Vector2i(92, 156), SLUICE: Vector2i(460, 166), CISTERN: Vector2i(424, 160), FLUE: Vector2i(10, 166), BREACH: Vector2i(10, 148),
	AQUEDUCT: Vector2i(380, 196), PIPES: Vector2i(300, 136), FALLS: Vector2i(10, 248), SPIRE: Vector2i(12, 248),
	CROFT: Vector2i(340, 180), ROOTS: Vector2i(330, 180), HIVE: Vector2i(8, 208)}
# The rest spots: how far across the room, and the floor they stand on.
const RESTS := {HALL: Vector2i(303, 464), WELLS: Vector2i(628, 360), SHRINE: Vector2i(46, 122),
	UNDER: Vector2i(236, 200), SPIRE: Vector2i(570, 262)}
# What you must have found to get to each one.
const NEEDS := {WELLS: ["can_charge"], SHRINE: ["can_charge"], UNDER: ["can_charge", "has_sticky"],
	CLOISTER: ["can_charge", "has_sticky"], NEST: ["can_charge", "has_sticky", "can_step"], EDGE: ["can_charge", "has_sticky", "can_step"],
	FLUE: ["can_charge"], BREACH: ["can_charge"], AQUEDUCT: ["can_charge", "has_sticky"], PIPES: ["can_charge", "has_sticky"],
	FALLS: ["can_charge", "has_sticky", "can_step"], SPIRE: ["can_charge", "has_sticky", "can_step"],
	HIVE: ["can_charge", "has_sticky", "can_step"], CROFT: ["can_charge", "has_sticky"], ROOTS: ["can_charge", "has_sticky"]}

var w  # the world, which owns the cells
var wings

func _init(world) -> void:
	w = world
	wings = Wings.new(self)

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
		if not room in TESTS and place(room).has_point(spot):
			return room
	return w.NOWHERE

# Draws a room into the world's cells and returns what's special about it: veils (you can
# walk through, sand and water can't), doors, creatures and so on.
func build(room: Vector2i) -> Dictionary:
	var info := {"veils": [], "doors": [], "pickup": Rect2i(), "gift": "has_sticky", "gem": Rect2i(),
		"birds": [], "bugs": [], "critters": [], "cracks": [], "plugs": [], "mends": [], "shards": [], "ledges": [], "boss": null, "beams": [],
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
	next_seed = 1   # so a room always comes out the same, whichever way you got here
	match room:
		GATE: build_gate(info)
		HALL: build_hall(info)
		WELLS: build_wells(info)
		SHRINE: build_shrine(info)
		UNDER: build_under(info)
		EDGE: build_edge(info)
		KILN: build_kiln(info)
		CLOISTER: build_cloister(info)
		SLUICE: wings.build_sluice(info)
		CISTERN: wings.build_cistern(info)
		FLUE: wings.build_flue(info)
		BREACH: wings.build_breach(info)
		AQUEDUCT: wings.build_aqueduct(info)
		PIPES: wings.build_pipes(info)
		FALLS: wings.build_falls(info)
		SPIRE: wings.build_spire(info)
		CROFT: wings.build_croft(info)
		ROOTS: wings.build_roots(info)
		HIVE: wings.build_hive(info)
		NEST:
			walls()
			build_nest(info)
		TEST_ROOM:
			walls()
			build_glass_room(info)
		PUZZLE_ROOM: build_puzzles(info)
		SMASH_ROOM: build_smash(info)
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
		# In a way out only the very last cell is stone. You walk through it, sand doesn't.
		w.fill(0, y, 1, 1, STONE)
		w.fill(w.W - 1, y, 1, 1, STONE)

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

# Soft rock in a doorway. Only a blast will do, but once a good bite is out of it, the rest
# comes down too, and it stays open.
func add_plug(info: Dictionary, wall: Rect2i) -> void:
	w.fill(wall.position.x, wall.position.y, wall.size.x, wall.size.y, ROCK)
	info.plugs.append({"wall": wall, "broken": false})

# Living stone: it grows back too fast for anything but you, launched. (See mend.gd.)
const Mend := preload("res://mend.gd")
func add_mend(info: Dictionary, wall: Rect2i, inside := Rect2i()) -> void:
	info.mends.append(Mend.new(w, wall, inside))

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
	# Over the doors, higher than anything you can throw at the ground will take you.
	w.fill(692, 98, 36, 8, STONE)
	info.shards.append({"at": Vector2(710, 88), "taken": false})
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
	# Something came down in the doorway. It's only soft rock, but digging won't move it.
	add_plug(info, Rect2i(634, 460, 15, 40))
	# West: the way to the kiln.
	w.fill(0, 460, 24, 40, EMPTY)
	open_left(info, 460, 500)
	# And higher up, where you come back from it.
	w.fill(0, 220, 24, 40, EMPTY)
	open_left(info, 220, 260)
	# Secret: a light in a stone, round a corner. Only something alive can get in there.
	w.fill(458, 498, 112, 2, EMPTY)
	w.fill(458, 500, 112, 10, STONE)
	w.fill(512, 470, 44, 30, STONE)
	w.fill(512, 487, 32, 13, EMPTY)
	w.fill(529, 474, 15, 13, EMPTY)
	info.cracks.append({"wall": Rect2i(532, 474, 9, 7), "broken": false, "orb": true, "zone": Rect2i(526, 475, 23, 25), "lure": true,
		"path": [Vector2(536, 480), Vector2(536, 494), Vector2(492, 494)]})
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
	# A hatch in the floor. It only opens from below: the short way back from under everything.
	w.fill(560, 460, 44, 40, EMPTY)
	w.fill(602, 494, 3, 6, STONE)
	w.fill(562, 500, 28, 60, EMPTY)
	open_down(info, 562, 590)
	info.ledges.pop_back()
	info.ledges.append(Rect2i(562, 500, 28, 2))
	info.ledges.append(Rect2i(562, 527, 28, 2))
	info.ledges.append(Rect2i(562, 552, 28, 2))
	w.fill(562, 502, 28, 10, STONE)
	info.doors.append({"door": Rect2i(562, 502, 28, 10), "cup": Rect2i(), "kind": AETHER, "need": 0, "open": 0,
		"plate": Rect2i(562, 513, 28, 14), "wire": [Vector2(592, 512), Vector2(592, 526)]})
	# The map, just past the fire.
	info.pickup = Rect2i(350, 482, 12, 18)
	info.gift = "has_map"
	# A cage on ropes. You fall right past it, and can't get at what's in it.
	w.fill(146, 300, 56, 40, STONE)
	w.fill(146, 306, 50, 28, EMPTY)
	w.fill(146, 319, 4, 2, STONE)
	info.ropes = [Rect2i(149, 97, 1, 203), Rect2i(198, 60, 1, 240)]
	info.shards.append({"at": Vector2(176, 322), "taken": false})
	info.birds.append(Beetle.new(w, Vector2(610, 190)))
	info.birds.append(Beetle.new(w, Vector2(38, 440)))
	# This one wants to get at the light in the stone, and can't work out the corner.
	info.birds.append(Beetle.new(w, Vector2(520, 456), Rect2(424, 390, 150, 112)))
	info.hives = [{"area": Rect2(424, 390, 170, 112), "at": Vector2(520, 456), "crack": 0}]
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
	# A gate in the floor, and what it wants is out over the lake. It only stays open while
	# water runs in, and nobody can run that fast.
	w.fill(164, 360, 24, 60, EMPTY)
	open_down(info, 164, 188)
	info.ledges.pop_back()
	info.ledges.append(Rect2i(164, 386, 24, 2))
	info.ledges.append(Rect2i(164, 412, 24, 2))
	w.fill(470, 300, 36, 14, STONE)
	w.fill(473, 300, 30, 10, EMPTY)
	w.fill(470, 256, 36, 6, STONE)
	info.ropes = [Rect2i(471, 72, 1, 228), Rect2i(504, 72, 1, 228)]
	add_gate(info, Rect2i(164, 360, 24, 10), Rect2i(473, 300, 30, 10))
	info.doors.back().latch = Rect2i(164, 372, 24, 14)
	info.sights.append([Rect2i(290, 320, 44, 40), Vector2(440, 290)])
	info.doors.back().wire = [Vector2(472, 70), Vector2(472, 50), Vector2(176, 50), Vector2(176, 360)]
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
	w.fill(325, 4, 48, 116, EMPTY)   # right down into the cave, or you would be boxed in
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
	info.ledges.append(Rect2i(154, 304, 38, 2))
	info.ledges.append(Rect2i(150, 272, 28, 2))
	info.ledges.append(Rect2i(166, 240, 28, 2))
	info.ledges.append(Rect2i(178, 214, 22, 2))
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
	# West, over the pool: the way to the cloister.
	w.fill(0, 292, 80, 38, EMPTY)
	open_left(info, 292, 330)
	# East: bars in front of the way on. A portal fits through. You don't.
	# Once you've been through, they're gone for good.
	w.fill(850, 60, 46, 190, STONE)   # and no way over the top
	for y in range(262, 310, 15):
		w.fill(858, y, 4, 2, STONE)
	info.bars = {"door": Rect2i(858, 250, 4, 72), "cup": Rect2i(), "kind": AETHER, "need": 0, "open": 0, "plate": Rect2i(866, 290, 28, 32), "bars": true}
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
	for k in 5:   # and on the west side
		w.fill(48 + k * 3, 334 + k * 4, 3, 40 - k * 4, STONE)
	w.fill(150, 212, 66, 100, EMPTY)   # headroom, to climb back up
	w.fill(240, 284, 90, 46, EMPTY)
	info.doors.append({"door": Rect2i(224, 304, 10, 26), "cup": Rect2i(37, 200, 26, 8), "kind": WATER, "need": 120, "open": 0,
		"wire": [Vector2(50, 211), Vector2(26, 224), Vector2(26, 340), Vector2(44, 378), Vector2(194, 378), Vector2(228, 332)]})
	w.fill(224, 296, 10, 34, STONE)
	info.shards.append({"at": Vector2(318, 320), "taken": false})
	info.doors.append(info.bars)
	# Up through the roof by the drowned towers: the roots, and the short way home.
	w.fill(792, 1, 28, 130, EMPTY)
	open_up(info, 792, 820)
	for y in range(10, 305, 29):
		info.ledges.append(Rect2i(792, y, 22, 2))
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

# Where they burned things to see what was in them. The one who worked here is still in
# there, behind a door that wants sand, and soft rock that wants something harder.
func build_kiln(info: Dictionary) -> void:
	w.cells.fill(STONE)
	slab(20, 84, 440, 80, EMPTY, 4.0, 22.0)
	w.fill(20, 110, 440, 310, EMPTY)
	open_right(info, 380, 420)
	w.fill(460, 380, 20, 40, EMPTY)
	# The kiln: a block of stone with a room in it.
	w.fill(150, 340, 120, 80, STONE)
	w.fill(166, 376, 88, 44, EMPTY)
	add_plug(info, Rect2i(254, 384, 16, 36))
	info.ledges.append(Rect2i(326, 394, 36, 2))
	info.ledges.append(Rect2i(284, 368, 30, 2))
	info.ledges.append(Rect2i(118, 394, 30, 2))
	info.ledges.append(Rect2i(124, 367, 26, 2))
	# Too high, until you can throw yourself up there: the way back over everything.
	w.fill(460, 140, 20, 40, EMPTY)
	open_right(info, 140, 180)
	info.ledges.append(Rect2i(284, 258, 36, 2))
	info.ledges.append(Rect2i(334, 230, 32, 2))
	info.ledges.append(Rect2i(380, 203, 32, 2))
	info.ledges.append(Rect2i(424, 180, 38, 2))
	# The bowl over the pit on the far side. You can pour into it from the roof of the kiln.
	w.fill(62, 354, 44, 16, STONE)
	w.fill(66, 354, 36, 11, EMPTY)
	info.ropes = [Rect2i(63, 110, 1, 244), Rect2i(104, 110, 1, 244)]
	add_door(info, Rect2i(150, 384, 16, 36), Rect2i(66, 354, 36, 11), SAND, 170)
	pile(info, Rect2i(384, 404, 46, 16))
	pile(info, Rect2i(30, 404, 30, 16), 420)
	pile(info, Rect2i(172, 412, 30, 8), 200)
	info.pickup = Rect2i(222, 396, 6, 16)
	info.gift = "can_charge"
	info.signs.append({"area": Rect2i(150, 300, 60, 40), "what": "shoot"})
	info.sights = [[Rect2i(270, 330, 200, 90), Vector2(230, 300)], [Rect2i(150, 300, 120, 40), Vector2(120, 330)]]
	patches(Rect2i(24, 60, 430, 48), STONE, ROCK, 0.40, 30.0, 14.0, 8.0)
	for k in 4:
		info.critters.append(Critter.new(w, Critter.MOTH, Vector2(300 + k * 9, 250)))
	for x: int in [310, 440]:
		info.critters.append(Critter.new(w, Critter.HOPPER, Vector2(x, 400)))

# Two doors, and no way between them for anyone who only walks. Once you've dropped in here
# you have to learn what the portals were really for.
func build_cloister(info: Dictionary) -> void:
	w.cells.fill(STONE)
	# The way in, and the drop.
	w.fill(400, 262, 146, 68, EMPTY)
	w.fill(546, 292, 14, 38, EMPTY)
	open_right(info, 292, 330)
	w.fill(400, 330, 40, 110, EMPTY)
	# Someone is waiting at the bottom, with what you need to get out.
	w.fill(306, 384, 134, 56, EMPTY)
	info.pickup = Rect2i(349, 412, 6, 16)
	info.gift = "can_step"
	# Bars. A portal fits through. You don't.
	w.fill(300, 384, 6, 56, EMPTY)
	for y in range(396, 440, 15):
		w.fill(300, y, 6, 2, STONE)
	info.grates = [Rect2i(300, 384, 6, 56)]
	# The long hall, and a chimney with soft rock in it.
	w.fill(20, 300, 280, 140, EMPTY)
	w.fill(86, 130, 46, 170, EMPTY)
	add_plug(info, Rect2i(86, 262, 46, 24))
	for k in 12:   # it opens out at the bottom, so you find your way in
		w.fill(74 + k, 300 - k, 70 - k * 2, 1, EMPTY)
	w.fill(172, 440, 62, 14, EMPTY)   # sunk into the floor, so portals fly over it
	pile(info, Rect2i(172, 441, 62, 13), 800)
	# The gallery over everything, and back down to where you came in.
	w.fill(132, 160, 408, 60, EMPTY)
	w.fill(500, 220, 40, 42, EMPTY)
	# Secret: over the gallery, behind soft rock.
	w.fill(300, 118, 34, 26, EMPTY)
	w.fill(304, 144, 26, 16, ROCK)
	info.shards.append({"at": Vector2(317, 130), "taken": false})
	info.sights = [[Rect2i(310, 384, 130, 56), Vector2(290, 390)], [Rect2i(20, 380, 270, 60), Vector2(130, 330)]]
	for k in 5:
		info.critters.append(Critter.new(w, Critter.MOTH, Vector2(330 + k * 9, 400)))
	for k in 3:
		info.critters.append(Critter.new(w, Critter.MOTH, Vector2(240 + k * 30, 190)))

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
	# Old beams in the roof: flat, so a portal sticks to them.
	for beam: Vector2i in [Vector2i(64, 38), Vector2i(124, 26), Vector2i(180, 26), Vector2i(326, 26), Vector2i(370, 28), Vector2i(432, 34)]:
		w.fill(beam.x, 4, 26, beam.y - 4, STONE)
	info.ledges.append(Rect2i(100, 117, 46, 2))
	info.ledges.append(Rect2i(374, 117, 46, 2))
	info.ledges.append(Rect2i(168, 88, 42, 2))
	info.ledges.append(Rect2i(310, 88, 42, 2))
	# Water, for bogging her down: a pool in the far bank and a hanging basin.
	# Both slowly fill up again.
	w.fill(490, 128, 16, 10, WATER)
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
	# Nothing sticks to a glass shelf: you have to come flying to get up here. The shaft in
	# the near ledge is long enough to fall into a portal at full speed.
	w.fill(204, 92, 38, 4, GLASS)
	info.gem = Rect2i(282, 110, 6, 6)

# Four puzzles in a row about stepping through your own portals. Portals stick to stone, never
# to glass, so glass shows where the easy way is shut. You keep the speed you go in with.
func build_puzzles(info: Dictionary) -> void:
	w.fill(0, 0, w.W, w.H, STONE)
	# 1. Too far to jump: stick one on the far wall and step in.
	w.fill(12, 84, 288, 86, EMPTY)
	w.fill(90, 170, 140, 62, EMPTY)
	w.fill(300, 146, 40, 24, EMPTY)
	# 2. The tower is out of reach unless you come flying: fall into the pit first.
	w.fill(340, 40, 160, 86, EMPTY)
	w.fill(340, 126, 75, 44, EMPTY)
	w.fill(372, 170, 43, 78, EMPTY)
	w.fill(500, 102, 30, 24, EMPTY)
	w.fill(512, 126, 18, 114, EMPTY)
	w.fill(512, 216, 36, 24, EMPTY)
	# 3. The cup hangs too high to throw sand into. Pour first, then go.
	w.fill(548, 68, 272, 172, EMPTY)
	w.fill(770, 150, 50, 90, STONE)
	w.fill(600, 230, 40, 10, SAND)
	w.fill(690, 130, 32, 20, STONE)
	w.fill(719, 68, 3, 62, STONE)
	w.fill(693, 130, 26, 14, EMPTY)
	w.fill(820, 126, 46, 24, EMPTY)
	w.fill(848, 150, 18, 160, EMPTY)
	w.fill(848, 286, 28, 24, EMPTY)
	add_door(info, Rect2i(820, 126, 6, 24), Rect2i(693, 130, 26, 14), SAND, 280)
	# 4. No pit here. Fall from the ceiling, and move the way out before you land.
	w.fill(876, 24, 40, 286, EMPTY)
	w.fill(924, 60, 119, 250, EMPTY)
	w.fill(924, 170, 36, 120, STONE)
	w.fill(916, 290, 8, 20, EMPTY)
	w.fill(916, 60, 8, 110, EMPTY)
	for y in range(73, 168, 15):
		w.fill(916, y, 3, 2, STONE)   # bars: a portal fits through, you don't
	glaze(Rect2i(372, 36, 176, 212), [Rect2i(372, 248, 43, 8)])
	glaze(Rect2i(826, 120, 50, 196), [])
	glaze(Rect2i(866, 16, 192, 300), [Rect2i(876, 16, 40, 8), Rect2i(876, 310, 40, 8), Rect2i(1043, 84, 8, 48)])
	# Standing up there opens the way on, down at the bottom.
	build_launches(info)
	add_door(info, Rect2i(1043, 286, 8, 24), Rect2i(), AETHER, 0)
	info.doors[-1].plate = Rect2i(932, 150, 20, 20)
	info.doors[-1].wire = [Vector2(942, 173), Vector2(942, 318), Vector2(1047, 318), Vector2(1047, 311)]
	info.tough = true   # blasting the glass off would be cheating
	# Where the middle of the screen may be in each one, so you can see all of the puzzle.
	info.frames = [[Rect2i(0, 0, 320, 324), Rect2(156, 150, 0, 0)], [Rect2i(320, 0, 200, 324), Rect2(435, 130, 0, 28)],
		[Rect2i(520, 0, 306, 324), Rect2(684, 153, 0, 0)], [Rect2i(826, 0, 217, 324), Rect2(960, 114, 0, 120)],
		[Rect2i(1043, 0, 207, 324), Rect2(1145, 104, 0, 124)], [Rect2i(1250, 0, 414, 324), Rect2(1404, 104, 100, 124)],
		[Rect2i(1664, 0, 346, 324), Rect2(1840, 130, 0, 98)]]
	# Restarting puts you back at the start of the puzzle you're on.
	info.marks = [[Rect2i(12, 80, 300, 160), Vector2i(30, 156)], [Rect2i(330, 36, 90, 220), Vector2i(346, 156)],
		[Rect2i(530, 60, 280, 190), Vector2i(556, 226)], [Rect2i(860, 16, 183, 300), Vector2i(860, 296)],
		[Rect2i(1051, 14, 180, 300), Vector2i(1064, 296)], [Rect2i(1250, 10, 390, 304), Vector2i(1266, 216)],
		[Rect2i(1664, 40, 340, 280), Vector2i(1676, 296)]]

# The last three are about being the ball: whirl up a full pocket and step through.
func build_launches(info: Dictionary) -> void:
	# 5. Straight up the chimney and through the soft rock in it, from a portal on the floor.
	w.fill(1051, 286, 9, 24, EMPTY)
	w.fill(1060, 230, 140, 80, EMPTY)
	w.fill(1150, 20, 36, 210, EMPTY)
	w.fill(1150, 150, 36, 30, ROCK)
	w.fill(1186, 20, 64, 80, EMPTY)
	pile(info, Rect2i(1076, 294, 46, 16))
	# 6. The wall is too high for sand to carry you over. What hangs from the roof here falls up.
	w.fill(1226, 100, 24, 130, EMPTY)
	w.fill(1194, 206, 32, 24, EMPTY)
	w.fill(1196, 176, 28, 30, AETHER)
	info.flows.append({"at": Vector2i(1210, 205), "mat": AETHER, "every": 1, "most": 4000, "home": Rect2i(1196, 176, 28, 30), "fills": 780})
	w.fill(1250, 206, 10, 24, EMPTY)
	w.fill(1260, 14, 380, 216, EMPTY)
	w.fill(1350, 230, 162, 40, EMPTY)
	w.fill(1512, 56, 18, 174, STONE)
	w.fill(1640, 192, 24, 118, EMPTY)
	# 7. Smash your way in, fill up again, and fly back out over the top.
	w.fill(1664, 286, 26, 24, EMPTY)
	w.fill(1690, 50, 160, 260, EMPTY)
	w.fill(1874, 50, 116, 260, EMPTY)
	w.fill(1850, 56, 24, 80, EMPTY)
	w.fill(1850, 250, 24, 60, ROCK)
	w.fill(1690, 140, 70, 12, STONE)
	pile(info, Rect2i(1770, 294, 46, 16))
	w.fill(1946, 290, 44, 20, STONE)
	pile(info, Rect2i(1884, 294, 40, 16))
	glaze(Rect2i(1051, 12, 199, 306), [Rect2i(1060, 310, 140, 8)])
	glaze(Rect2i(1250, 6, 414, 312), [Rect2i(1250, 158, 10, 26), Rect2i(1260, 230, 90, 8), Rect2i(1350, 270, 162, 8)])
	glaze(Rect2i(1664, 42, 340, 276), [Rect2i(1680, 232, 10, 50), Rect2i(1690, 310, 160, 8), Rect2i(1874, 310, 72, 8), Rect2i(1946, 290, 44, 8), Rect2i(1990, 66, 8, 64)])
	info.gem = Rect2i(1742, 128, 6, 6)

# A heap of sand that grows back, so you can always try again.
func pile(info: Dictionary, heap: Rect2i, most := 700) -> void:
	w.fill(heap.position.x, heap.position.y, heap.size.x, heap.size.y, SAND)
	w.fill(heap.get_center().x - 7, heap.position.y - 42, 14, 7, STONE)   # the spout it runs out of
	info.flows.append({"at": Vector2i(heap.get_center().x, heap.position.y - 34), "mat": SAND, "every": 2, "most": 9000,
		"wide": 6, "home": heap.grow_individual(12, 12, 12, 0), "fills": most})

# Much too wide even for a flying start, with a thick wall of soft rock on the other side.
# Fill your pocket, whirl it up and step through: you go across as the ball, and through.
func build_smash(info: Dictionary) -> void:
	w.fill(0, 0, w.W, w.H, STONE)
	w.fill(12, 30, 556, 140, EMPTY)
	w.fill(122, 170, 218, 62, EMPTY)
	w.fill(340, 30, 60, 140, ROCK)
	w.fill(20, 158, 60, 12, SAND)
	glaze(Rect2i(12, 22, 556, 8), [])
	glaze(Rect2i(340, 22, 236, 214), [])
	info.gem = Rect2i(500, 160, 6, 6)
	info.tough = true

# Coats bare stone in this area with glass, except in these spots.
const COAT := 4
func glaze(area: Rect2i, bare: Array) -> void:
	var before: PackedByteArray = w.cells.duplicate()
	var wide: int = w.W
	for y in range(maxi(area.position.y, COAT), mini(area.end.y, w.H - COAT)):
		for x in range(maxi(area.position.x, COAT), mini(area.end.x, wide - COAT)):
			var i := y * wide + x
			if before[i] != STONE or bare.any(func(spot: Rect2i) -> bool: return spot.has_point(Vector2i(x, y))):
				continue
			for k in range(1, COAT + 1):
				if before[i - k] == EMPTY or before[i + k] == EMPTY or before[i - k * wide] == EMPTY or before[i + k * wide] == EMPTY:
					w.cells[i] = GLASS
					break
