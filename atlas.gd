# The map on M: every cave you've been in, drawn small as if by hand. Only the hollow
# parts are filled in, each room in its own color with a thin bright edge, so rooms run
# into each other where there's a way through. What you haven't seen is only mist.
extends RefCounted

const Look := preload("res://look.gd")
const Biome := preload("res://biome.gd")

const SHRINK := 15          # one dot on the map is this many pixels in the world
const TOP := 26             # room for the name above it
const OTHERS := Color(0.66, 0.62, 0.70)   # rooms you aren't in are dimmer
const NIGHT := Color("0c080c")
const FLAME: Array[Color] = [Color("ffe9a0"), Color("ff9a3a"), Color("c04a22")]
const HOOD: Array[Color] = [Color("d8403a"), Color("1a0c10"), Color("e8c890")]
const SAMPLES: Array[Vector2i] = [Vector2i(7, 7), Vector2i(3, 3), Vector2i(10, 3), Vector2i(3, 10), Vector2i(10, 10)]

# The hall is all grey shadow, so on paper it gets the color of its lamps.
const TINTS := {Vector2i(1, 2): Color("6e5240"), Vector2i(2, 2): Color("4a4660")}

enum { SOLID, OPEN, SAND, WATER, OIL, LAVA, AETHER }
const FILLS := {SAND: Color("c98a3e"), WATER: Color("3f9aa8"), OIL: Color("33261f"), LAVA: Color("ff6a24"), AETHER: Color("b79cff")}

var world
var pictures := {}          # room: its picture
var mists := {}
var changed := {}           # rooms something may have happened in since they were painted

func _init(the_world) -> void:
	world = the_world

# --- Where things go ---
func corner() -> Vector2:
	return Vector2(floorf((world.SCREEN.x - world.map.ON_MAP.size.x / float(SHRINK)) / 2.0), TOP)

# The long row of puzzles only fits if it is drawn smaller.
func shrink(at: Vector2i) -> int:
	return 15 if at == world.Map.PUZZLE_ROOM else SHRINK

func spot(at: Vector2i) -> Rect2i:
	var real: Rect2i = world.map.on_map(at)
	if shrink(at) != SHRINK:
		return Rect2i(real.position / SHRINK, real.size / shrink(at))
	var from := real.position / SHRINK
	return Rect2i(from, real.end / SHRINK - from)

func box(at: Vector2i) -> Rect2:
	return Rect2(corner() + Vector2(spot(at).position), spot(at).size)

# --- Painting ---
func open_up() -> void:
	for at: Vector2i in world.rooms:
		if changed.has(at) or not pictures.has(at):
			paint(at)
	changed.clear()

# Every tick: only where you are, and where your portal is, can anything change.
func watch() -> void:
	changed[world.room] = true
	if world.placed:
		changed[world.placed_room] = true

func kind_of(mat: int) -> int:
	match mat:
		world.STONE, world.ROCK, world.WOOD, world.GLASS, world.OBSIDIAN:
			return SOLID
		world.SAND, world.WET:
			return SAND
		world.WATER:
			return WATER
		world.OIL:
			return OIL
		world.LAVA, world.MELT:
			return LAVA
		world.AETHER:
			return AETHER
	return OPEN

# What most of this little square is.
func look_at(grid: PackedByteArray, real: Vector2i, where: Dictionary, x: int, y: int, size: Vector2i, small: int) -> int:
	# Outer walls are thin, so the very edge decides there.
	if x == 0 or y == 0 or x == size.x - 1 or y == size.y - 1:
		var edge := Vector2i(1 if x == 0 else real.x - 2 if x == size.x - 1 else x * small + small / 2,
			1 if y == 0 else real.y - 2 if y == size.y - 1 else y * small + small / 2)
		if not world.in_sky(edge, where) and kind_of(grid[edge.y * real.x + edge.x]) == SOLID:
			return SOLID
	var count := PackedInt32Array([0, 0, 0, 0, 0, 0, 0])
	var best := OPEN
	for off in SAMPLES:
		var kind := kind_of(grid[mini(y * small + off.y, real.y - 1) * real.x + mini(x * small + off.x, real.x - 1)])
		count[kind] += 1
		if count[kind] == 3:
			return kind
		if count[kind] > count[best]:
			best = kind
	return best

# Crumbs too small to mean anything on paper are left out.
func tidy(kinds: PackedByteArray, size: Vector2i) -> void:
	for y in range(1, size.y - 1):
		for x in range(1, size.x - 1):
			var kind := kinds[y * size.x + x]
			if kind == OPEN:
				continue
			var same := 0
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					same += int(kinds[(y + dy) * size.x + x + dx] == kind)
			if same <= 2:
				kinds[y * size.x + x] = OPEN

func paint(at: Vector2i) -> void:
	var where: Dictionary = world.rooms[at]
	var grid: PackedByteArray = world.cells if at == world.room else where.cells
	var real: Vector2i = where.size
	var size := spot(at).size
	var small := shrink(at)
	var kinds := PackedByteArray()
	for y in size.y:
		for x in size.x:
			kinds.append(look_at(grid, real, where, x, y, size, small))
	tidy(kinds, size)
	var air: Color = TINTS.get(at, Biome.AIR.get(at, Biome.ANY_AIR))
	air.s = minf(air.s * 1.25, 1.0)
	# How far each solid spot is from something hollow, up to 3.
	var edges := PackedByteArray()
	edges.resize(size.x * size.y)
	edges.fill(9)
	for y in size.y:
		for x in size.x:
			var i := y * size.x + x
			if kinds[i] != SOLID:
				edges[i] = 0
			else:
				edges[i] = mini(edges[i], mini(edges[i - 1] if x > 0 else 9, edges[i - size.x] if y > 0 else 9) + 1)
	for y in range(size.y - 1, -1, -1):
		for x in range(size.x - 1, -1, -1):
			var i := y * size.x + x
			edges[i] = mini(edges[i], mini(edges[i + 1] if x < size.x - 1 else 9, edges[i + size.x] if y < size.y - 1 else 9) + 1)
	var line := air.lightened(0.55)
	var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	for y in size.y:
		for x in size.x:
			var kind := kinds[y * size.x + x]
			var color := air
			if kind == SOLID:
				# An edge where it touches something hollow, a shadow behind that, then nothing.
				var near := edges[y * size.x + x]
				if near > 3:
					continue
				color = line if near == 1 else Color(air.darkened(0.45), 0.75 if near == 2 else 0.35)
			else:
				var above := kinds[(y - 1) * size.x + x] if y > 0 else kind
				if kind != OPEN:
					color = FILLS[kind]
					if above == OPEN:
						color = color.lightened(0.3)   # the surface catches the light
					elif kind == SAND:
						color = color.darkened(0.18)
				elif above == SOLID:
					color = air.darkened(0.22)
			# Under the open sky there's no edge: it just fades.
			var middle := Vector2i(mini(x * small + small / 2, real.x - 1), mini(y * small + small / 2, real.y - 1))
			if world.in_sky(Vector2i(middle.x, 1), where):
				color.a *= smoothstep(0.0, 16.0, y)
			if world.in_sky(Vector2i(middle.x, real.y - 2), where):
				color.a *= smoothstep(0.0, 10.0, size.y - 1 - y)
			if world.in_sky(Vector2i(1, middle.y), where):
				color.a *= smoothstep(0.0, 14.0, x)
			if world.in_sky(Vector2i(real.x - 2, middle.y), where):
				color.a *= smoothstep(0.0, 14.0, size.x - 1 - x)
			img.set_pixel(x, y, color)
	for ledge: Rect2i in where.ledges:
		for x in range(ledge.position.x / small, ledge.end.x / small):
			var y := ledge.position.y / small
			if x < size.x and y < size.y and kinds[y * size.x + x] == OPEN:
				img.set_pixel(x, y, air.lightened(0.25))
	pictures[at] = ImageTexture.create_from_image(img)

# Somewhere you haven't been: a patch of mist, thinner toward the edge.
func mist(at: Vector2i) -> ImageTexture:
	if not mists.has(at):
		var size := spot(at).size
		var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
		for y in range(0, size.y, 2):
			for x in range((y / 2) % 2, size.x, 2):
				var far := ((Vector2(x, y) + Vector2(0.5, 0.5)) / Vector2(size) * 2.0 - Vector2.ONE).length()
				var thick := 1.0 - far + 0.18 * sin(x * 0.5 + at.x * 3.0) * cos(y * 0.6)
				if thick > 0.0:
					img.set_pixel(x, y, Color(1, 1, 1, clampf(thick * 1.6, 0.0, 1.0)))
		mists[at] = ImageTexture.create_from_image(img)
	return mists[at]

# --- Drawing it ---
func draw(pen: CanvasItem) -> void:
	var choosing: bool = world.rings.choosing
	var pick: Vector2i = world.rings.at if choosing else world.map_pick()
	var picked: bool = pick != world.NOWHERE
	pen.draw_rect(Rect2(Vector2.ZERO, world.SCREEN), Color(NIGHT, 0.8))
	Look.panel(pen, Rect2(8, 3, 304, 174))
	Look.write(pen, Vector2(0, 16), world.Map.NAMES[pick if picked else world.room], world.SCREEN.x, 11,
		world.IN_COLOR.lightened(0.45) if picked else Look.INK)
	Look.flourish(pen, Vector2(world.SCREEN.x / 2.0, 22), 60)
	if world.cheats and not choosing:
		for at: Vector2i in world.map.ARRIVE:
			if not world.rooms.has(at):
				pen.draw_texture(mist(at), box(at).position, Color(Look.FAINT, 0.5 if at == pick else 0.17))
	for at: Vector2i in pictures:
		if world.rooms.has(at) and (world.has_map or world.woken.has(at)):
			var glow := Color.WHITE if at == world.room else OTHERS
			if at == pick:
				glow = Color(1.35, 1.25, 1.5)
			pen.draw_texture(pictures[at], box(at).position, glow)
	if world.has_map:
		draw_ways_on(pen)
	for at: Vector2i in world.rooms:
		var fire: Vector2i = world.map.rest(at)
		if fire != Vector2i.ZERO and not world.testing():
			draw_ring(pen, on_paper(at, fire) - Vector2(0, 2), world.woken.has(at), world.rest == at)
	if world.placed:
		draw_portal(pen, on_paper(world.placed_room, world.placed_at))
	if choosing:
		world.rings.draw_choice(pen)
	draw_you(pen, on_paper(world.room, Vector2(world.pos) + Vector2(world.PW / 2.0, world.PH)))

func on_paper(at: Vector2i, where: Vector2) -> Vector2:
	return (box(at).position + where / shrink(at)).floor()

# Ways out that you haven't taken yet: three dots running off into the mist.
func draw_ways_on(pen: CanvasItem) -> void:
	if world.testing():
		return
	for at: Vector2i in world.rooms:
		var size: Vector2i = world.rooms[at].size
		for veil: Rect2i in world.rooms[at].veils:
			var way := Vector2i.LEFT if veil.position.x == 0 else Vector2i.RIGHT if veil.end.x == size.x \
				else Vector2i.UP if veil.position.y == 0 else Vector2i.DOWN if veil.end.y == size.y else Vector2i.ZERO
			if way == Vector2i.ZERO:
				continue
			var other: Vector2i = world.map.room_at(world.map.place(at).position + veil.get_center() + way * 12)
			if other == world.NOWHERE or world.rooms.has(other):
				continue
			var from := on_paper(at, veil.get_center())
			for k in 3:
				var bright := 0.35 + 0.65 * maxf(sin(world.ticks * 0.09 - k * 0.9), 0.0)
				pen.draw_rect(Rect2(from + Vector2(way) * (2 + k * 3), Vector2.ONE), Color(Look.INK, bright))

# A stone ring: hollow until you've woken it, with a flame in the one you come back to.
func draw_ring(pen: CanvasItem, middle: Vector2, awake: bool, home: bool) -> void:
	for y in range(-3, 4):
		for x in range(-3, 4):
			var far := Vector2(x, y).length()
			if far < 3.4:
				var color := Color(NIGHT, 0.85)
				if far > 1.5 and far < 2.5:
					color = FLAME[1] if home else world.IN_COLOR.lightened(0.35) if awake else Look.FAINT.darkened(0.35)
				pen.draw_rect(Rect2(middle + Vector2(x, y), Vector2.ONE), color)
	if home:
		pen.draw_rect(Rect2(middle + Vector2(0, -1 + (world.ticks / 12) % 2), Vector2(1, 2)), FLAME[0])

func draw_portal(pen: CanvasItem, middle: Vector2) -> void:
	for y in range(-3, 4):
		for x in range(-3, 4):
			var far := Vector2(x, y).length()
			if far < 3.3:
				pen.draw_rect(Rect2(middle + Vector2(x, y), Vector2.ONE), world.OUT_COLOR if far > 1.3 and far < 2.4 else Color(NIGHT, 0.7))

# A tiny red hood, with a ring that spreads out from it now and then.
func draw_you(pen: CanvasItem, foot: Vector2) -> void:
	var t := fmod(world.ticks / 80.0, 1.0)
	pen.draw_arc(foot + Vector2(0.5, -2), 3.0 + t * 8.0, 0, TAU, 20, Color(Look.INK, 0.6 * (1.0 - t)), 1.0)
	pen.draw_rect(Rect2(foot + Vector2(-2, -6), Vector2(5, 7)), NIGHT)
	pen.draw_rect(Rect2(foot + Vector2(0, -5), Vector2(1, 1)), HOOD[0])
	pen.draw_rect(Rect2(foot + Vector2(-1, -4), Vector2(3, 2)), HOOD[0])
	pen.draw_rect(Rect2(foot + Vector2(0, -3), Vector2(1, 1)), HOOD[1])
	pen.draw_rect(Rect2(foot + Vector2(-1, -2), Vector2(3, 2)), HOOD[2])
