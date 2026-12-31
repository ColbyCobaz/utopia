# The rooms between the big rooms: for everything you learn, two places to use it before the
# next one. map.gd says where they are and calls these; it also has all the tools (m).
#
#   Sluice, Cistern    only your hands: pile up sand, let water in, hover on your own spray
#   Flue, Breach       the charge: throw yourself up walls and over gaps, break things open
#   Aqueduct, Pipes    the thrown portal: pour where you aren't, and ride what comes out
#   Falls, Spire       going through: gather speed by falling, then be the ball
#   Hive           something alive in your pocket: only that opens these doors
#   Undercroft, Roots  the other way down, and the short way back up
extends RefCounted

enum { EMPTY, STONE, SAND, WATER, WET, BIRD, GLASS, ROCK, WOOD, OIL, FIRE, LAVA, AETHER }

var m   # the map
var w   # the world

func _init(the_map) -> void:
	m = the_map
	w = m.w

# Steps in the wall beside a drop, so that falling in only costs you the climb. There's a
# grate over the top one.
func way_back(info: Dictionary, left: int, wide: int, top: int, bottom: int) -> void:
	w.fill(left, top, wide, bottom - top, EMPTY)
	for y in range(top, bottom - 14, 29):
		info.ledges.append(Rect2i(left, y, wide, 2))

# --- Only your hands ---
# You slide in from the Hall and can't get back up. The wall here is a bit too high: carry
# sand to it. Then put some in the bowl, and the water they kept up there comes down to you.
func build_sluice(info: Dictionary) -> void:
	w.cells.fill(STONE)
	w.fill(396, 96, 84, 84, EMPTY)
	m.open_right(info, 140, 180)
	w.fill(336, 96, 60, 234, EMPTY)
	w.fill(236, 214, 160, 116, EMPTY)
	m.pile(info, Rect2i(300, 306, 50, 24))
	# Up on the shelf: the bowl, sunk into the floor.
	w.fill(110, 214, 126, 64, EMPTY)
	w.fill(156, 278, 36, 11, EMPTY)
	# The tall shaft. Water can't get out at the bottom, but you can get in.
	w.fill(60, 110, 40, 168, EMPTY)
	w.fill(100, 238, 10, 40, EMPTY)
	w.fill(104, 238, 1, 40, STONE)
	info.veils.append(Rect2i(104, 238, 1, 40))
	# The water over it, behind a slab.
	w.fill(112, 126, 110, 74, EMPTY)
	w.fill(112, 170, 110, 30, WATER)
	m.add_door(info, Rect2i(100, 184, 12, 16), Rect2i(156, 278, 36, 11), SAND, 150)
	info.doors[0].wire = [Vector2(174, 292), Vector2(228, 292), Vector2(228, 204), Vector2(106, 204)]
	info.forces = [Rect2i(104, 238, 1, 40)]   # so you can see what's holding it
	info.flows.append({"at": Vector2i(80, 202), "mat": WATER, "every": 1, "most": 9000, "home": Rect2i(60, 200, 40, 78), "fills": 2700, "after": 0})
	# The way on, at the top.
	w.fill(0, 130, 60, 60, EMPTY)
	m.open_left(info, 150, 190)
	# Something you can hear is hollow, when you come back with more than your hands.
	w.fill(410, 290, 44, 40, EMPTY)
	m.add_plug(info, Rect2i(396, 290, 14, 40))
	info.shards.append({"at": Vector2(436, 320), "taken": false})
	# Straight across from where you come in: a hole much too small for you, and a light behind it.
	w.fill(250, 150, 62, 32, EMPTY)
	w.fill(312, 166, 24, 11, EMPTY)
	info.shards.append({"at": Vector2(268, 170), "taken": false})
	m.add_door(info, Rect2i(286, 182, 20, 32), Rect2i(), AETHER, 0)
	info.doors.back().plate = Rect2i(252, 168, 24, 14)
	info.doors.back().wire = [Vector2(264, 184), Vector2(264, 190), Vector2(284, 190)]
	info.sights = [[Rect2i(240, 260, 140, 70), Vector2(220, 260)], [Rect2i(60, 230, 170, 60), Vector2(140, 170)]]
	for k in 4:
		info.critters.append(m.Critter.new(w, m.Critter.MOTH, Vector2(170 + k * 9, 240)))
	for x: int in [280, 370]:
		info.critters.append(m.Critter.new(w, m.Critter.HOPPER, Vector2(x, 310)))

# Too far to jump. But shoot down while you're in the air, and you stay there a little longer.
func build_cistern(info: Dictionary) -> void:
	w.cells.fill(STONE)
	m.slab(20, 64, 400, 40, EMPTY, 4.0, 20.0)
	w.fill(4, 84, 432, 96, EMPTY)
	m.open_right(info, 150, 190)
	m.open_left(info, 140, 180)
	w.fill(330, 180, 110, 10, EMPTY)
	w.fill(238, 180, 92, 150, EMPTY)
	w.fill(150, 180, 88, 6, EMPTY)
	w.fill(60, 180, 90, 150, EMPTY)
	for left: int in [238, 60]:
		w.fill(left, 304, 92 if left > 100 else 90, 26, WATER)
	# Fell in? Swim under, and climb back up to where you jumped.
	w.fill(330, 272, 26, 32, EMPTY)
	way_back(info, 344, 28, 190, 304)
	w.fill(150, 272, 20, 32, EMPTY)
	way_back(info, 156, 28, 186, 304)
	m.pile(info, Rect2i(388, 176, 36, 14), 480)
	m.pile(info, Rect2i(196, 172, 32, 14), 420)
	# Halfway across, under the lip.
	w.fill(34, 202, 26, 38, EMPTY)
	info.shards.append({"at": Vector2(44, 230), "taken": false})
	info.sights = [[Rect2i(330, 140, 110, 50), Vector2(270, 200)]]
	m.greenery(Rect2i(24, 70, 390, 100), 16, 16, true)
	for spot: Vector2 in [Vector2(290, 284), Vector2(100, 284)]:
		info.critters.append(m.Critter.new(w, m.Critter.JELLY, spot))

# --- The charge ---
# Where the smoke went. Throw everything down, and you go up; throw it back, and you go on.
func build_flue(info: Dictionary) -> void:
	w.cells.fill(STONE)
	m.open_left(info, 140, 180)
	m.open_right(info, 140, 180)
	w.fill(4, 96, 126, 84, EMPTY)
	m.slab(20, 24, 330, 70, EMPTY, 4.0, 22.0)
	w.fill(60, 40, 190, 56, EMPTY)
	m.pile(info, Rect2i(46, 164, 44, 16))
	# Up...
	w.fill(250, 60, 170, 120, EMPTY)
	m.pile(info, Rect2i(176, 82, 40, 14), 560)
	m.pile(info, Rect2i(320, 164, 44, 16))
	# ...over...
	w.fill(420, 70, 124, 156, EMPTY)
	info.ledges.append(Rect2i(420, 203, 34, 2))
	w.fill(544, 84, 146, 96, EMPTY)
	w.fill(580, 180, 110, 33, EMPTY)   # sunk, so that your own blast doesn't kick you back over
	info.ledges.append(Rect2i(580, 197, 16, 2))
	m.pile(info, Rect2i(602, 197, 40, 16))
	# ...through...
	w.fill(654, 84, 36, 89, STONE)
	m.add_plug(info, Rect2i(654, 173, 28, 40))
	# ...and up again.
	w.fill(690, 40, 96, 140, EMPTY)
	w.fill(682, 173, 28, 40, EMPTY)
	info.ledges.append(Rect2i(690, 197, 20, 2))
	m.pile(info, Rect2i(722, 164, 44, 16))
	w.fill(786, 40, 80, 56, EMPTY)
	m.pile(info, Rect2i(800, 82, 36, 14), 560)
	w.fill(846, 40, 70, 140, EMPTY)
	m.pile(info, Rect2i(848, 168, 24, 12))   # nobody gets stuck down here
	w.fill(888, 40, 28, 100, STONE)
	m.add_plug(info, Rect2i(890, 140, 15, 40))
	# Over the first step, behind soft rock.
	w.fill(140, 4, 44, 22, EMPTY)
	m.add_plug(info, Rect2i(150, 26, 24, 16))
	info.shards.append({"at": Vector2(162, 17), "taken": false})
	m.patches(Rect2i(260, 30, 600, 60), STONE, ROCK, 0.36, 30.0, 14.0, 8.0)
	# Down in the pit: a blast opens it, and it closes in your face. For much later.
	w.fill(330, 190, 66, 36, EMPTY)
	m.add_mend(info, Rect2i(396, 188, 24, 38), Rect2i(330, 190, 66, 36))
	info.shards.append({"at": Vector2(352, 213), "taken": false})
	info.sights = [[Rect2i(4, 120, 120, 60), Vector2(130, 90)], [Rect2i(370, 120, 60, 60), Vector2(490, 150)]]
	for x: int in [110, 290, 640, 740]:
		info.critters.append(m.Critter.new(w, m.Critter.HOPPER, Vector2(x, 160)))

# Lava from wall to wall, and nothing in reach to cool it with. But look up.
func build_breach(info: Dictionary) -> void:
	w.cells.fill(STONE)
	m.open_left(info, 122, 162)
	m.open_right(info, 122, 162)
	w.fill(4, 96, 412, 66, EMPTY)
	m.slab(10, 86, 118, 30, EMPTY, 4.0, 18.0)
	m.slab(296, 86, 112, 30, EMPTY, 4.0, 18.0)
	w.fill(130, 162, 160, 40, EMPTY)
	w.fill(130, 172, 160, 30, LAVA)
	info.path = Rect2i(130, 162, 160, 24)
	w.fill(150, 24, 120, 60, EMPTY)
	w.fill(150, 60, 120, 24, WATER)   # enough to cool it, not enough to swim in
	w.fill(130, 84, 160, 12, STONE)
	m.add_plug(info, Rect2i(194, 84, 32, 12))
	info.flows.append({"at": Vector2i(210, 26), "mat": WATER, "every": 2, "most": 2600, "home": Rect2i(150, 24, 120, 60), "fills": 2700})
	m.pile(info, Rect2i(36, 146, 40, 16))
	m.pile(info, Rect2i(344, 146, 40, 16))
	# Under the far shore.
	w.fill(306, 186, 84, 40, EMPTY)
	m.add_plug(info, Rect2i(306, 162, 24, 24))
	info.ledges.append(Rect2i(306, 195, 24, 2))
	info.shards.append({"at": Vector2(372, 214), "taken": false})
	info.sights = [[Rect2i(80, 100, 50, 62), Vector2(210, 80)], [Rect2i(290, 100, 50, 62), Vector2(210, 80)]]
	for k in 4:
		info.critters.append(m.Critter.new(w, m.Critter.MOTH, Vector2(60 + k * 8, 120)))

# --- The thrown portal ---
# The gate is only up while water runs into the basin, and the basin is high up behind you.
func build_aqueduct(info: Dictionary) -> void:
	w.cells.fill(STONE)
	m.open_up(info, 405, 453)
	w.fill(405, 4, 48, 60, EMPTY)
	w.fill(346, 56, 144, 154, EMPTY)
	w.fill(410, 210, 62, 14, WATER)
	info.flows.append({"at": Vector2i(396, 58), "mat": WATER, "every": 2, "most": 3000, "home": Rect2i(410, 206, 62, 18), "fills": 860})
	# The basin.
	w.fill(462, 112, 28, 8, STONE)
	w.fill(460, 102, 3, 18, STONE)
	w.fill(336, 174, 10, 36, EMPTY)
	m.add_gate(info, Rect2i(336, 174, 10, 36), Rect2i(463, 102, 27, 10))
	info.doors[0].back = true   # you go through it to the left
	info.doors[0].wire = [Vector2(476, 116), Vector2(494, 116), Vector2(494, 232), Vector2(341, 232), Vector2(341, 212)]
	# A wall no jump will get you up. Stand on what comes out of the floor.
	w.fill(116, 24, 220, 186, EMPTY)
	w.fill(116, 148, 14, 62, STONE)
	m.pile(info, Rect2i(236, 194, 50, 16))
	w.fill(36, 70, 80, 78, EMPTY)
	w.fill(40, 70, 48, 186, EMPTY)
	w.fill(88, 148, 42, 62, STONE)
	m.open_down(info, 40, 88)
	info.ledges.pop_back()
	info.sights = [[Rect2i(346, 150, 140, 60), Vector2(440, 110)], [Rect2i(130, 150, 200, 60), Vector2(180, 100)]]
	m.greenery(Rect2i(140, 30, 330, 170), 22, 20, true)
	for spot: Vector2 in [Vector2(380, 120), Vector2(200, 90)]:
		info.critters.append(m.Critter.new(w, m.Critter.JELLY, spot))

# The bowl hangs over nothing. Your portal doesn't mind.
func build_pipes(info: Dictionary) -> void:
	w.cells.fill(STONE)
	m.open_up(info, 280, 328)
	w.fill(280, 4, 48, 60, EMPTY)
	w.fill(262, 40, 130, 110, EMPTY)
	w.fill(20, 24, 242, 126, EMPTY)
	w.fill(146, 150, 116, 138, EMPTY)
	w.fill(146, 262, 116, 26, WATER)
	info.flows.append({"at": Vector2i(156, 26), "mat": WATER, "every": 6, "most": 5200, "home": Rect2i(146, 262, 116, 26), "fills": 2750})
	w.fill(262, 230, 20, 32, EMPTY)
	way_back(info, 268, 28, 150, 262)
	m.pile(info, Rect2i(336, 134, 46, 16))
	# The bowl, on its ropes.
	w.fill(168, 70, 44, 16, STONE)
	w.fill(172, 70, 36, 11, EMPTY)
	info.ropes = [Rect2i(169, 24, 1, 46), Rect2i(210, 24, 1, 46)]
	# The hatch.
	w.fill(65, 150, 48, 142, EMPTY)
	m.open_down(info, 65, 113)
	info.ledges.pop_back()
	m.add_door(info, Rect2i(65, 150, 48, 10), Rect2i(172, 70, 36, 11), SAND, 170)
	info.doors[0].wire = [Vector2(190, 87), Vector2(190, 94), Vector2(56, 94), Vector2(56, 154), Vector2(64, 154)]
	w.fill(392, 58, 36, 34, EMPTY)
	info.shards.append({"at": Vector2(414, 80), "taken": false})
	info.sights = [[Rect2i(262, 90, 130, 60), Vector2(200, 100)]]
	m.greenery(Rect2i(24, 44, 360, 100), 18, 18, true)
	for k in 5:
		info.critters.append(m.Critter.new(w, m.Critter.MOTH, Vector2(300 + k * 9, 100)))

# --- Going through ---
# First just across. Then up on that tower, and for that you have to come flying: fall into
# the pit, and come out of the wall as fast as you fell.
func build_falls(info: Dictionary) -> void:
	w.cells.fill(STONE)
	m.open_left(info, 240, 262)
	w.fill(4, 180, 66, 82, EMPTY)
	w.fill(70, 150, 220, 112, EMPTY)
	w.fill(70, 262, 180, 68, EMPTY)
	w.fill(70, 312, 180, 18, WATER)
	w.fill(50, 280, 20, 32, EMPTY)
	way_back(info, 32, 28, 262, 312)
	w.fill(250, 304, 30, 26, EMPTY)
	info.shards.append({"at": Vector2(266, 318), "taken": false})
	w.fill(290, 238, 20, 24, EMPTY)
	w.fill(310, 132, 160, 86, EMPTY)
	w.fill(310, 218, 75, 44, EMPTY)
	w.fill(342, 262, 43, 76, EMPTY)
	w.fill(470, 194, 26, 24, EMPTY)
	w.fill(474, 218, 22, 44, EMPTY)
	m.open_right(info, 240, 262)
	info.ledges.append(Rect2i(474, 240, 10, 2))
	m.glaze(Rect2i(342, 124, 158, 218), [Rect2i(342, 338, 43, 8)])
	info.tough = true
	info.marks = [[Rect2i(4, 150, 290, 180), Vector2i(20, 248)], [Rect2i(300, 120, 90, 220), Vector2i(316, 248)]]
	info.sights = [[Rect2i(4, 220, 64, 42), Vector2(170, 220)], [Rect2i(310, 220, 32, 42), Vector2(400, 200)]]
	for k in 6:
		info.critters.append(m.Critter.new(w, m.Critter.MOTH, Vector2(120 + k * 22, 200)))

# All of it at once: whirl, step in, and be thrown. Up a chimney that's shut, and then over a
# wall that only what falls upward will carry you over.
func build_spire(info: Dictionary) -> void:
	w.cells.fill(STONE)
	m.open_left(info, 240, 262)
	w.fill(4, 238, 6, 24, EMPTY)
	w.fill(9, 182, 140, 80, EMPTY)
	w.fill(99, 30, 36, 152, EMPTY)
	m.add_mend(info, Rect2i(99, 104, 36, 30))
	w.fill(135, 30, 81, 70, EMPTY)
	m.pile(info, Rect2i(25, 246, 46, 16))
	w.fill(192, 100, 24, 162, EMPTY)
	w.fill(160, 238, 32, 24, EMPTY)
	w.fill(162, 208, 28, 30, AETHER)
	info.flows.append({"at": Vector2i(176, 237), "mat": AETHER, "every": 1, "most": 4000, "home": Rect2i(162, 208, 28, 30), "fills": 780})
	w.fill(216, 238, 10, 24, EMPTY)
	w.fill(226, 46, 380, 216, EMPTY)
	w.fill(316, 262, 162, 28, EMPTY)
	w.fill(478, 110, 18, 152, STONE)
	w.fill(606, 206, 54, 56, EMPTY)
	m.open_right(info, 240, 262)
	w.fill(656, 206, 4, 34, STONE)
	m.glaze(Rect2i(8, 22, 210, 246), [Rect2i(9, 262, 140, 8)])
	m.glaze(Rect2i(216, 38, 282, 270), [Rect2i(216, 190, 10, 26), Rect2i(226, 262, 90, 8), Rect2i(316, 290, 162, 8)])
	# The way back opens once you've been over the top.
	m.add_door(info, Rect2i(149, 238, 11, 24), Rect2i(), AETHER, 0)
	info.doors[0].plate = Rect2i(194, 250, 18, 12)
	info.doors[0].wire = [Vector2(196, 264), Vector2(154, 264), Vector2(154, 262)]
	info.tough = true
	info.marks = [[Rect2i(4, 20, 190, 244), Vector2i(12, 248)], [Rect2i(192, 40, 290, 264), Vector2i(202, 248)], [Rect2i(498, 40, 150, 224), Vector2i(516, 248)]]
	info.sights = [[Rect2i(9, 220, 140, 42), Vector2(117, 120)], [Rect2i(226, 200, 250, 100), Vector2(400, 130)], [Rect2i(500, 200, 150, 62), Vector2(560, 180)]]
	for k in 6:
		info.critters.append(m.Critter.new(w, m.Critter.MOTH, Vector2(530 + k * 9, 220)))

# Two lights and two doors. Sand goes right past a light, and so do you. A beetle doesn't.
# There's always another one: they come out of the walls for as long as the light is there.
func build_hive(info: Dictionary) -> void:
	w.cells.fill(STONE)
	m.slab(8, 74, 160, 70, EMPTY, 5.0, 20.0)
	w.fill(4, 110, 166, 112, EMPTY)
	m.slab(196, 84, 140, 60, EMPTY, 4.0, 18.0)
	w.fill(194, 100, 144, 122, EMPTY)
	# The wall in the middle: a light in a niche, and a door under it.
	w.fill(170, 60, 24, 162, STONE)
	w.fill(170, 124, 16, 22, EMPTY)
	light(info, Rect2i(177, 131, 9, 8), Rect2i(167, 122, 22, 26), [Vector2(180, 135), Vector2(140, 150)])
	w.fill(170, 184, 24, 38, EMPTY)
	info.doors.append({"door": Rect2i(176, 184, 12, 38), "cup": Rect2i(), "kind": AETHER, "need": 0, "open": 0, "orb": 0,
		"wire": [Vector2(182, 148), Vector2(182, 184)]})
	# The next one looks down from the roof.
	w.fill(236, 60, 60, 40, STONE)
	w.fill(255, 80, 22, 20, EMPTY)
	light(info, Rect2i(262, 80, 8, 9), Rect2i(252, 77, 28, 25), [Vector2(266, 86), Vector2(266, 124)])
	w.fill(338, 200, 20, 22, EMPTY)
	info.doors.append({"door": Rect2i(339, 200, 12, 22), "cup": Rect2i(), "kind": AETHER, "need": 0, "open": 0, "orb": 1,
		"wire": [Vector2(266, 76), Vector2(345, 76), Vector2(345, 200)]})
	# Deep sand under it all, and something young asleep in each half. The slabs are for you.
	w.fill(22, 222, 146, 64, SAND)
	w.fill(204, 222, 122, 64, SAND)
	w.fill(66, 219, 34, 9, STONE)
	w.fill(250, 219, 34, 9, STONE)
	info.bugs.append(m.Crawler.new(w, Vector2(128, 252), false, true))
	info.bugs.append(m.Crawler.new(w, Vector2(302, 254), false, true))
	info.frames = [[Rect2i(0, 100, 360, 200), Rect2(0, 0, 360, 158)]]   # so you still see the lights
	m.open_left(info, 200, 222)
	m.open_right(info, 200, 222)
	info.birds.append(m.Beetle.new(w, Vector2(126, 124), Rect2(40, 60, 132, 164)))
	info.birds.append(m.Beetle.new(w, Vector2(300, 126), Rect2(196, 60, 142, 164)))
	info.hives = [{"area": Rect2(4, 60, 166, 164), "at": Vector2(126, 124), "crack": 0},
		{"area": Rect2(194, 60, 146, 164), "at": Vector2(300, 126), "crack": 1}]
	info.sights = [[Rect2i(4, 180, 160, 42), Vector2(120, 150)], [Rect2i(196, 180, 140, 42), Vector2(266, 130)]]
	for k in 4:
		info.critters.append(m.Critter.new(w, m.Critter.MOTH, Vector2(60 + k * 60, 140)))

func light(info: Dictionary, wall: Rect2i, zone: Rect2i, path: Array) -> void:
	w.fill(wall.position.x, wall.position.y, wall.size.x, wall.size.y, STONE)
	info.cracks.append({"wall": wall, "broken": false, "orb": true, "zone": zone, "path": path})

# --- The other way down ---
# Under the Hall, where they put away whoever was left. The wall in the middle has a slot
# in it, and what you need to reach is on the far side. Once you've been on that side, it
# stays open, and so do the hatch in the Hall and the gate in the Wells.
func build_croft(info: Dictionary) -> void:
	w.cells.fill(STONE)
	# Down from the Wells.
	m.open_up(info, 424, 448)
	w.fill(424, 4, 24, 60, EMPTY)
	w.fill(248, 64, 212, 136, EMPTY)
	for y in range(26, 64, 29):
		info.ledges.append(Rect2i(424, y, 24, 2))
	for y in range(84, 190, 29):
		info.ledges.append(Rect2i(432, y, 28, 2))
	m.pile(info, Rect2i(350, 184, 54, 16))
	# The wall, the slot, and the step in front of it.
	info.ledges.append(Rect2i(276, 171, 30, 2))
	info.ledges.append(Rect2i(264, 143, 34, 2))
	# The far side: up to the Hall, and down.
	m.open_up(info, 62, 90)
	w.fill(62, 4, 28, 60, EMPTY)
	w.fill(20, 64, 216, 136, EMPTY)
	w.fill(236, 128, 12, 12, EMPTY)
	w.fill(194, 110, 6, 48, STONE)
	w.fill(200, 150, 36, 12, STONE)
	w.fill(203, 150, 33, 9, EMPTY)
	info.ropes = [Rect2i(196, 64, 1, 46), Rect2i(232, 64, 1, 86)]
	for y in range(26, 190, 29):
		info.ledges.append(Rect2i(62, y, 28, 2))
	m.add_door(info, Rect2i(236, 160, 12, 40), Rect2i(203, 150, 33, 9), SAND, 36)
	info.doors[0].plate = Rect2i(206, 186, 24, 14)
	info.doors[0].wire = [Vector2(216, 163), Vector2(216, 180), Vector2(236, 180)]
	w.fill(120, 200, 32, 60, EMPTY)
	info.ledges.append(Rect2i(120, 200, 32, 2))
	info.ledges.append(Rect2i(120, 226, 32, 2))
	m.open_down(info, 120, 152)
	info.sights = [[Rect2i(260, 90, 60, 110), Vector2(200, 130)]]
	for k in 5:
		info.critters.append(m.Critter.new(w, m.Critter.MOTH, Vector2(330 + k * 9, 110)))

# What holds the kingdom up now. All of it can be climbed again.
func build_roots(info: Dictionary) -> void:
	w.cells.fill(STONE)
	m.blob(280, 110, 140, 74, EMPTY, 10.0, 30.0)
	m.vein(220, 150, 80, 210, 74, EMPTY, 8.0, 26.0)
	m.blob(80, 200, 66, 74, EMPTY, 8.0, 26.0)
	# Flat enough to stand on, going down to the left.
	w.fill(270, 194, 166, 100, STONE)
	w.fill(270, 150, 130, 44, EMPTY)
	w.fill(190, 220, 80, 74, STONE)
	w.fill(190, 176, 80, 44, EMPTY)
	w.fill(110, 246, 80, 50, STONE)
	w.fill(110, 200, 80, 46, EMPTY)
	w.fill(4, 272, 106, 28, STONE)
	w.fill(20, 220, 90, 52, EMPTY)
	w.fill(206, 220, 48, 22, WATER)
	info.flows.append({"at": Vector2i(230, 60), "mat": WATER, "every": 6, "most": 5200, "home": Rect2i(206, 214, 48, 28), "fills": 1000})
	# Up to the Undercroft.
	m.open_up(info, 360, 392)
	w.fill(360, 4, 32, 190, EMPTY)
	for y in range(20, 180, 29):
		info.ledges.append(Rect2i(360, y, 32, 2))
	# Down to the Undergrowth.
	w.fill(32, 272, 28, 28, EMPTY)
	info.ledges.append(Rect2i(32, 272, 28, 2))
	m.open_down(info, 32, 60)
	m.patches(Rect2i(70, 40, 280, 150), STONE, ROCK, 0.36, 30.0, 20.0, 10.0)
	m.greenery(Rect2i(20, 60, 330, 180), 40, 40, true)
	m.greenery(Rect2i(20, 150, 330, 120), 18, 14)
	info.sights = [[Rect2i(270, 140, 90, 60), Vector2(220, 100)]]
	for spot: Vector2 in [Vector2(260, 100), Vector2(120, 190), Vector2(60, 180)]:
		info.critters.append(m.Critter.new(w, m.Critter.JELLY, spot))
	for x: int in [300, 140]:
		info.critters.append(m.Critter.new(w, m.Critter.HOPPER, Vector2(x, 180)))
