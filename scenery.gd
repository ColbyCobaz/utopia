# Everything you look at but can't touch: the ruins behind the rooms, dry plants, torn
# cloth, lanterns, blowing sand, and the dark shapes up front. It also draws the world's
# cells as stone, sand and water.
#
# From back to front: dusty sky, cliffs, temple, (blur), something big far off, near ruins,
# the broken wall, lamplight, terrain, plants, [you and the birds], sunbeams and wind,
# foreground, glow and dark edges, [meters and text].
# Colors come from biome.gd.
extends Node2D

const Ember := preload("res://ember.gd")
const Spike := preload("res://spike.gd")
const Ruins := preload("res://ruins.gd")
const Relics := preload("res://relics.gd")
const Biome := preload("res://biome.gd")
const Depths := preload("res://depths.gd")

# Try changing these!
const SWAY := 26.0          # how far the background slides as you cross a room
const LAMPS := 0.78          # how strong every light is, all at once
const COLORFUL := 0.55       # how strong their colors are (0 = all the same plain light)
const SHAFT := 0.20         # how bright the sun through the roof is
const GLOW := 0.12           # how much bright things glow
const DARK_EDGES := 0.45    # how dark the corners of the screen get
const GUSTS := 1.0          # how hard the wind blows (0 = still air). Only for looks.
const LAMP := Color("ffb866")
const SHINING := Color("ccffa6")  # the light of the shining plants
const SOAK := 0.34                # how much light bends round corners (more = softer shadows)
const BEAM := 1.0                 # how much goes straight and leaves shadows
const REACH := 1.7                # how far lamps shine
const PORTAL_LIGHT := 0.45        # how much the portals light what's around them
const SHINE := 0.55                # how bright they are
const MOON := Color("b8d4ff")
const DEAD := Color("4a2a2e")    # thorns and roots
const CAP := Color("a84a62")     # mushrooms
const BANNER := Color("a8452f")  # what's left of the temple's cloth

const MARGIN := 32
const WORLD := Rect2i(0, 0, 1000, 560)   # as big as the biggest room: how much of the ruins gets painted

# Where the lanterns hang: the spot on the stone above, and how long the chain is.
const LANTERNS := {
	Vector2i(8, 2): [Vector3(400, 64, 50), Vector3(270, 64, 40), Vector3(140, 64, 60), Vector3(44, 64, 40)],
	Vector2i(8, 3): [Vector3(350, 40, 60)],
	Vector2i(8, 4): [Vector3(28, 110, 26), Vector3(148, 74, 40), Vector3(212, 84, 46), Vector3(322, 84, 60)],
	Vector2i(6, 2): [Vector3(366, 96, 40), Vector3(420, 96, 36), Vector3(210, 214, 24), Vector3(28, 130, 20), Vector3(286, 214, 46)],
	Vector2i(7, 2): [Vector3(344, 72, 62), Vector3(200, 72, 66), Vector3(40, 76, 56)],
	Vector2i(6, 1): [Vector3(100, 30, 100), Vector3(270, 60, 60), Vector3(400, 60, 66), Vector3(566, 84, 50), Vector3(770, 40, 90), Vector3(870, 40, 80)],
	Vector2i(7, 1): [Vector3(98, 90, 36), Vector3(306, 96, 32)],
	Vector2i(6, 3): [Vector3(372, 56, 72), Vector3(318, 24, 120), Vector3(150, 24, 86)],
	Vector2i(7, 3): [Vector3(274, 40, 60), Vector3(130, 24, 70), Vector3(376, 40, 62)],
	Vector2i(6, 4): [Vector3(40, 180, 44), Vector3(274, 150, 70), Vector3(330, 132, 66), Vector3(456, 132, 40)],
	Vector2i(7, 4): [Vector3(84, 182, 40), Vector3(160, 30, 34), Vector3(250, 46, 150), Vector3(440, 46, 120), Vector3(520, 46, 140), Vector3(636, 206, 26)],
	Vector2i(1, 2): [Vector3(300, 40, 128), Vector3(540, 40, 74), Vector3(690, 460, 13), Vector3(90, 98, 60)],
	Vector2i(2, 2): [Vector3(66, 286, 20), Vector3(178, 286, 12), Vector3(640, 146, 20)],
	Vector2i(5, 2): [Vector3(400, 110, 222), Vector3(276, 110, 180), Vector3(136, 110, 190), Vector3(178, 376, 8)],
	Vector2i(5, 3): [Vector3(480, 262, 18), Vector3(250, 160, 22), Vector3(400, 160, 22), Vector3(240, 300, 40)],
	Vector2i(3, 1): [Vector3(74, 4, 40), Vector3(446, 4, 40), Vector3(260, 75, 9)]}

var world
var layers: Array[Dictionary] = []   # each has node, far (0 = here, 1 = the sky)
var sky: ShaderMaterial
var sky_sheet: Node2D
var finish_sheet: Node2D
var sheets: Array[Node2D] = []
var stone: ShaderMaterial
var lit_things: Array[ShaderMaterial] = []   # what the lamps shine on
var cell_image: Image
var signs: Node2D
var cell_picture: ImageTexture
var halo: GradientTexture2D
var lights: Array[Dictionary] = []   # at, radius, strength, color
var beams := PackedFloat32Array()    # lamps that leave shadows (see cast() in native/sand.c)
var blocks := PackedFloat32Array()   # what stands in their light: x, y, radius, how solid
var moon := PackedFloat32Array()
var glows := PackedFloat32Array()    # every light, big or small: x, y, red, green, blue
var light_bytes := PackedByteArray()
var light_picture: ImageTexture
var finish: ShaderMaterial
var dark := Vector3(0.5, 0.5, 0.5)
const GLOW_GRID := Vector2i(192, 122)   # the lit part of the room, in squares of 2 x 2 pixels
var plants := {}                     # room -> what grows there
var shining: Array[Dictionary] = []  # the plants here that give light
var shown := Vector2i(99, 99)
var sway := Vector2.ZERO
var caves: Node2D
var far_away: Node2D
var monster: Node2D
var rays: Node2D
var greens: Node2D
var dust: Node2D
var front: Node2D
var flying: Node2D
var clues: Node2D
var crawler: Node2D
var blown := 0.0                     # how far the wind has carried things
var fog := Biome.ANY_AIR             # the color of the air. It eases from one room's to the next

func _init(the_world) -> void:
	world = the_world

func _ready() -> void:
	make_halo()
	sky = full_screen("sky", -20)
	sky.set_shader_parameter("sun", Biome.SUN)
	for layer: Array in Biome.LAYERS:
		if layer[1] == -15:
			crawler = brush(-16, draw_crawler)
			cavern = full_screen("cavern", -15)
			cavern_sheet = sheets.back()
		add_layer(layer[0], layer[1], layer[2], layer[3], layer[4], layer[5])
	if world.use_map:   # takes a moment, so not when you walk in
		cave_rock = rough_rock(world.map.place(Vector2i(3, 1)).size.x, world.map.place(Vector2i(3, 1)).size.y)
		for kind in Depths.KINDS:
			halls[kind] = [Depths.new(kind, true).picture(), Depths.new(kind, false).picture()]
		for at: Vector2i in RELICS:
			var paint := Relics.new(world.map.place(at).size, at.x * 7 + at.y)
			paint.wall = Biome.CAVE_TONES.get(at, Biome.STONE)[2 if Biome.CAVE_TONES.has(at) else 0]
			paint.call(RELICS[at])
			relics[at] = paint.picture()
		var far_off := Relics.new(world.map.place(Vector2i(4, 1)).size, 3)
		far_off.paint_beyond()
		far_off.mage(430, 372, 304, Color("5a4a78"), "out")
		beyond = far_off.picture()
	far_away = brush(-15, draw_beyond)
	caves = brush(-14, draw_caves)
	caves.material = shader("carved")
	lit_things.append(caves.material)
	signs = brush(-14, func() -> void: world.signs.draw(signs))
	monster = brush(-13, func() -> void:
		if world.here.get("boss") != null:
			world.here.boss.draw(monster, lights)
		if world.here.get("watcher") != null:
			world.here.watcher.draw(monster))
	cell_image = Image.create(world.W, world.H, false, Image.FORMAT_R8)
	cell_picture = ImageTexture.create_from_image(cell_image)
	stone = full_screen("terrain", -12)
	stone.set_shader_parameter("cells", cell_picture)
	stone.set_shader_parameter("sands", PackedColorArray(Biome.SAND))
	stone.set_shader_parameter("sunlit", Biome.SUNLIT)
	stone.set_shader_parameter("inside_color", Biome.INSIDE)
	lit_things.append(stone)
	greens = brush(-11, draw_greens)
	rays = brush(1, draw_rays, true)
	dust = brush(2, draw_dust)
	front = brush(3, draw_front)
	clues = brush(3, func() -> void:
		if world.here.get("boss") != null:
			world.here.boss.draw_clues(clues))
	copy_screen(4)
	finish = full_screen("finish", 5)
	light_bytes.resize(GLOW_GRID.x * GLOW_GRID.y * 3)
	light_picture = ImageTexture.create_from_image(Image.create(GLOW_GRID.x, GLOW_GRID.y, false, Image.FORMAT_RGB8))
	finish.set_shader_parameter("light_map", light_picture)
	finish.set_shader_parameter("light_size", Vector2(GLOW_GRID * 2))
	flying = brush(6, func() -> void: world.draw_flying(flying))
	finish.set_shader_parameter("glow", GLOW)
	finish.set_shader_parameter("edges", DARK_EDGES)

# Every room its own stone, air and back wall.
func dress(room: Vector2i) -> void:
	var back: String = Biome.BACK.get(room, "ruin")
	sky_sheet.visible = back in ["open", "ruin"]
	for k in layers.size():
		layers[k].node.visible = back == "ruin" and k > 0 or back == "open" and k < 3
	crawler.visible = back == "open"
	cavern_sheet.visible = back == "cave"
	cavern.set_shader_parameter("tones", PackedColorArray(Biome.CAVE_TONES.get(room, Biome.CAVE_TONES[Vector2i(2, 2)])))
	if cavern_sheet.visible and world.use_map:
		var kind: String = Biome.HALLS.get(room, "works")
		cavern.set_shader_parameter("far_halls", halls[kind][0])
		cavern.set_shader_parameter("mid_halls", halls[kind][1])
		cavern.set_shader_parameter("falling", Biome.RUNS[kind])
		cavern.set_shader_parameter("cut", 0.0 if Biome.NATURAL.get(room, 0.42) > Biome.BUILT_OVER else 1.0)
		cavern.set_shader_parameter("broken", Biome.HOLES.get(room, Biome.ANY_HOLES))
		cavern.set_shader_parameter("size", Vector2(world.W, world.H))
		cavern.set_shader_parameter("place", fposmod(room.x * 191.0 + room.y * 83.0, 760.0))
	stone.set_shader_parameter("stones", PackedColorArray(Biome.STONES.get(room, Biome.STONE)))
	stone.set_shader_parameter("earth", PackedColorArray(Biome.EARTHS.get(room, Biome.EARTH)))
	stone.set_shader_parameter("carved", Biome.NATURAL.get(room, 0.42))
	stone.set_shader_parameter("drifts", Biome.BLOWN_IN.get(room, 1.0))
	stone.set_shader_parameter("moss", PackedColorArray(leaves(room)))
	stone.set_shader_parameter("mossy", mossy(room))
	caves.material.set_shader_parameter("hue", Biome.STONES.get(room, Biome.STONE)[2])
	caves.material.set_shader_parameter("moss", leaves(room)[1])
	caves.material.set_shader_parameter("mossy", mossy(room))
	var goal: Color = Biome.DARK.get(room, Biome.ANY_DARK) if world.use_map else Biome.ANY_DARK
	dark = Vector3(goal.r, goal.g, goal.b)

# --- Setting up ---
func shader(file: String) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = load("res://art/%s.gdshader" % file)
	return made

func full_screen(file: String, depth: int) -> ShaderMaterial:
	var sheet := Node2D.new()
	sheet.material = shader(file)
	sheet.z_index = depth
	# A little over the edges, for when the screen shakes.
	sheet.draw.connect(func() -> void: sheet.draw_rect(
		Rect2(Vector2(-4, -4), Vector2(world.SCREEN if sheet in [sky_sheet, finish_sheet] else Vector2i(world.W, world.H)) + Vector2(8, 8)), Color.WHITE))
	if file == "sky":
		sky_sheet = sheet
	elif file == "finish":
		finish_sheet = sheet
	sheets.append(sheet)
	add_child(sheet)
	return sheet.material

func copy_screen(depth: int) -> void:
	var copy := BackBufferCopy.new()
	copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	copy.z_index = depth
	add_child(copy)

func brush(depth: int, what: Callable, adds_light := false) -> Node2D:
	var node := Node2D.new()
	node.z_index = depth
	if adds_light:
		node.material = CanvasItemMaterial.new()
		node.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	node.draw.connect(what)
	add_child(node)
	return node



func add_layer(far: float, depth: int, paint: String, number: int, fade: float, rough: float) -> void:
	var size: Vector2i = Vector2i((Vector2(WORLD.size - world.SCREEN) * (1.0 - far)).round()) + world.SCREEN + Vector2i.ONE * MARGIN * 2
	var ruins := Ruins.new(size, number)
	ruins.call(paint)
	var node := Sprite2D.new()
	node.texture = ruins.picture()
	node.centered = false
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.z_index = depth
	node.material = shader("backdrop")
	node.material.set_shader_parameter("fade", fade)
	node.material.set_shader_parameter("rough", rough)
	node.material.set_shader_parameter("sand", Biome.SAND[2])
	node.material.set_shader_parameter("ink", Biome.INK)
	node.material.set_shader_parameter("sun", Biome.SUN)
	add_child(node)
	layers.append({"node": node, "far": far})

func make_halo() -> void:
	halo = GradientTexture2D.new()
	halo.width = 128
	halo.height = 128
	halo.fill = GradientTexture2D.FILL_RADIAL
	halo.fill_from = Vector2(0.5, 0.5)
	halo.fill_to = Vector2(1.0, 0.5)
	halo.gradient = Gradient.new()
	halo.gradient.offsets = PackedFloat32Array([0.0, 0.25, 0.55, 1.0])
	halo.gradient.colors = PackedColorArray([
		Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.17), Color(1, 1, 1, 0)])

# --- Every frame ---
func _process(_dt: float) -> void:
	var room: Vector2i = world.room
	var view := Vector2(world.view)
	var middle: Vector2 = Vector2(world.pos) + Vector2(4, 7) - view
	var lean := (middle / Vector2(world.SCREEN) - Vector2(0.5, 0.5)) * Vector2(SWAY, SWAY * 0.4)
	# Rooms that scroll get their depth from that instead.
	if world.W > world.SCREEN.x:
		lean.x *= 0.2
	var goal: Color = Biome.AIR.get(room, Biome.ANY_AIR) if world.use_map else Biome.ANY_AIR
	fog = goal if shown == Vector2i(99, 99) else fog.lerp(goal, 0.06)
	if room != shown:
		shown = room
		sway = lean
		dress(room)
		if not plants.has(room):
			plants[room] = grow()
		shining = plants[room].filter(func(thing: Dictionary) -> bool: return thing.kind == "shining")
		greens.queue_redraw()
		caves.queue_redraw()
		for sheet in sheets:
			sheet.queue_redraw()
		cell_image = Image.create(world.W, world.H, false, Image.FORMAT_R8)
		cell_picture.set_image(cell_image)
	else:
		sway = sway.lerp(lean, 0.08)
	for layer in layers:
		# Each layer slides past more slowly the farther away it is.
		var place := view + Vector2(0, WORLD.size.y - world.H)
		var corner: Vector2 = (place.clamp(Vector2.ZERO, Vector2(WORLD.size - world.SCREEN)) * (1.0 - layer.far)).round()
		layer.node.position = view + (sway * layer.far - corner - Vector2.ONE * MARGIN).round()
		layer.node.material.set_shader_parameter("fog", fog)
	cavern.set_shader_parameter("view", view)
	cavern.set_shader_parameter("fog", fog)
	sky_sheet.position = view
	finish_sheet.position = view
	sky.set_shader_parameter("fog", fog)
	sky.set_shader_parameter("drift", world.ticks * 0.10 + room.x * 60.0)
	cell_image.set_data(world.W, world.H, false, Image.FORMAT_R8, world.cells)
	cell_picture.update(cell_image)
	stone.set_shader_parameter("origin", origin())
	stone.set_shader_parameter("size", Vector2(world.W, world.H))
	for thing in lit_things:
		thing.set_shader_parameter("fog", fog)
	var ways := PackedVector4Array()
	for veil: Rect2i in world.here.get("veils", []) + world.here.get("skies", []):
		ways.append(Vector4(veil.position.x, veil.position.y, veil.size.x, veil.size.y))
	stone.set_shader_parameter("veil_count", ways.size())
	ways.resize(8)
	stone.set_shader_parameter("veils", ways)
	find_lights()
	spread_light()
	flying.queue_redraw()
	crawler.queue_redraw()
	far_away.queue_redraw()
	clues.queue_redraw()
	monster.queue_redraw()
	signs.queue_redraw()
	rays.queue_redraw()
	dust.queue_redraw()
	front.queue_redraw()
	if world.ticks % 3 == 0 or world.rings.going():
		greens.queue_redraw()

# Where this room is in the world.
func origin() -> Vector2:
	return Vector2(world.map.place(world.room).position) if world.use_map else Vector2.ZERO

# --- Light ---
func add_light(at: Vector2, radius: float, strength: float, color: Color) -> void:
	strength *= LAMPS
	color = calm(color)
	if strength > 0.01:
		# A little of it soaks round corners. The rest goes straight, and leaves shadows.
		add_glow(at, color, strength * radius / 62.0 * SOAK)
		beam(at, radius * REACH, color, strength * BEAM)
	if lights.size() < 16 and strength > 0.01:
		lights.append({"at": at, "radius": radius, "strength": strength, "color": color})

# Light that things stand in the way of. With a direction it only goes that way: narrow is
# 0 for a wide fan, and close to 1 for a thin beam.
func add_beam(at: Vector2, reach: float, color: Color, strength: float, way := Vector2.ZERO, narrow := 0.0) -> void:
	beam(at, reach, calm(color), strength * LAMPS, way, narrow)

# Closer to plain light, so different lamps on one screen don't fight each other.
func calm(color: Color) -> Color:
	return Color("d8d4cc").lerp(color, COLORFUL)

func beam(at: Vector2, reach: float, color: Color, strength: float, way := Vector2.ZERO, narrow := 0.0) -> void:
	if strength > 0.01:
		beams.append_array([at.x, at.y, color.r * strength, color.g * strength, color.b * strength, reach, way.x, way.y, narrow])

func add_block(at: Vector2, size: float, solid := 0.5) -> void:
	blocks.append_array([at.x, at.y, size, solid])

# Everything that moves and throws a shadow.
func find_blocks() -> void:
	blocks.clear()
	if world.death == null:
		add_block(Vector2(world.pos) + Vector2(4, 4), 3.5)
		add_block(Vector2(world.pos) + Vector2(4, 10), 3.5)
	for g in world.fly_pos.size():
		if not world.fly_kind[g] in [world.FIRE, world.LAVA, world.AETHER, world.MELT, world.WATER]:
			add_block(world.fly_pos[g], 1.0, 0.03)
	for comet: Dictionary in world.comets:
		add_block(comet.at, 4.0)
	if not world.use_map:
		return
	for thing in world.here.birds:
		add_block(thing.pos, 4.0)
	for bug in world.here.bugs:
		for spot: Vector2 in bug.body:
			if not bug.in_sand(spot):
				add_block(spot, 1.5 if bug.baby else 3.5)
	for thing in world.here.critters:
		add_block(thing.at + Vector2(0, -3), 8.0 if thing.kind == thing.JELLY else 2.5, 0.12 if thing.kind == thing.JELLY else 0.35)
	if world.here.boss != null:
		for spot: Vector2 in world.here.boss.body:
			if world.material(spot) == world.EMPTY:
				add_block(spot, 7.0, 0.4)

# Lava lights the room from below, in slow waves.
func light_lava() -> void:
	for k in 9:
		var x := int(world.view.x) - 20 + k * 45
		x -= posmod(x, 45)
		if x < 0 or x >= world.W:
			continue
		for y in range(maxi(world.view.y - 20, 1), mini(world.view.y + world.SCREEN.y + 20, world.H)):
			if world.cells[y * world.W + x] == world.LAVA:
				if world.cells[(y - 1) * world.W + x] == world.EMPTY:
					var heave := 0.75 + 0.25 * sin(world.ticks * 0.045 + x * 0.9) * sin(world.ticks * 0.028 + x)
					add_beam(Vector2(x, y - 2), 130.0, Color("ff6a2a"), 0.95 * heave, Vector2.UP, -0.3)
				break

# What comes out of the cyan portal lights the way ahead of it, in its own color.
func portal_light(at: Vector2, way: Vector2, open: float) -> void:
	var busy: bool = world.firing or world.flowing
	var hue: Color = world.OUT_COLOR
	if busy and world.shoot_kind != world.BIRD:
		hue = hue.lerp(world.FLYING[world.shoot_kind], 0.65)
	var full := 1.0 if busy else 0.55 if world.tank > 0 else 0.30
	var beat := 0.94 + 0.06 * sin(world.ticks * (0.5 if busy else 0.05))
	add_beam(at + way * 3.0, 190.0 if busy else 140.0, hue, 1.15 * full * open * beat * PORTAL_LIGHT, way, 0.45)

func add_glow(at: Vector2, color: Color, strength: float) -> void:
	glows.append_array([at.x, at.y, color.r * strength, color.g * strength, color.b * strength])

# Lets all the light spread through the part of the room you can see, and round corners.
func spread_light() -> void:
	var corner := Vector2i(world.view) - (GLOW_GRID * 2 - Vector2i(world.SCREEN)) / 2
	corner -= Vector2i(posmod(corner.x, 2), posmod(corner.y, 2))
	SandCore.light(world.cells, world.W, corner.x, corner.y, GLOW_GRID.x, GLOW_GRID.y, glows, beams, blocks, moon, light_bytes)
	light_picture.update(Image.create_from_data(GLOW_GRID.x, GLOW_GRID.y, false, Image.FORMAT_RGB8, light_bytes))
	finish.set_shader_parameter("light_corner", Vector2(world.view - corner))
	var goal: Color = Biome.DARK.get(world.room, Biome.ANY_DARK) if world.use_map else Biome.ANY_DARK
	dark = dark.lerp(Vector3(goal.r, goal.g, goal.b), 0.05)
	finish.set_shader_parameter("dark", dark)
	finish.set_shader_parameter("view", Vector2(world.view))

func lantern_at(hook: Vector3) -> Vector2:
	var swing := sin(world.ticks * 0.02 + hook.x) * (hook.z * 0.07 + 1.5)
	return Vector2(roundf(hook.x + swing), hook.y + hook.z)

func find_lights() -> void:
	lights.clear()
	glows.clear()
	beams.clear()
	moon.clear()
	find_blocks()
	# Your own little light. It comes first, and has no shadows.
	lights.append({"at": Vector2(world.pos) + Vector2(4, 6), "radius": 50, "strength": 0.12, "color": Color("ffe2bc")})
	if world.use_map and Biome.MOONLIT.has(world.room):
		var night: Array = Biome.MOONLIT[world.room]
		moon.append_array([night[0].r, night[0].g, night[0].b, night[1]])
	light_lava()
	add_glow(Vector2(world.pos) + Vector2(4, 4), Color("ffdcb4"), 0.26)
	for glow: Dictionary in world.flashes:
		add_light(glow.at, glow.radius, glow.time / glow.from, glow.color)
	for comet: Dictionary in world.comets:
		add_light(comet.at, 60, 0.8, world.FLYING[world.most_of(comet.load)])
	for g in range(0, world.fly_pos.size(), 5):
		if world.fly_kind[g] in [world.FIRE, world.LAVA, world.AETHER, world.MELT]:
			add_glow(world.fly_pos[g], world.FLYING[world.fly_kind[g]], 0.9)
	for hook: Vector3 in LANTERNS.get(world.room, []) if world.use_map else []:
		var flicker := 0.92 + 0.08 * sin(world.ticks * 0.13 + hook.x) * sin(world.ticks * 0.071)
		add_light(lantern_at(hook), 96, 0.95 * flicker, LAMP)
	if world.death != null:
		if world.death.hole_open() > 0.0:
			add_light(world.death.hole, 44, 0.35 * world.death.hole_open(), world.IN_COLOR)
		if world.death.door_open() > 0.0:
			add_light(world.death.door(), 40, 0.45 * world.death.door_open(), world.OUT_COLOR)
	if world.piece != null:
		add_light(world.piece.at, 34, 0.4, world.IN_COLOR)
	if world.in_open > 0.0:
		add_light(world.in_at, 38, 0.45 * PORTAL_LIGHT * world.in_open, world.IN_COLOR)
	if world.placed and world.placed_room == world.room:
		add_light(world.placed_at, 40, 0.22 * PORTAL_LIGHT, world.OUT_COLOR)
		portal_light(world.placed_at, world.placed_dir, 1.0)
	elif world.out_open > 0.0:
		add_light(world.out_at, 36, 0.22 * PORTAL_LIGHT * world.out_open, world.OUT_COLOR)
		portal_light(world.out_at, world.out_dir, world.out_open)
	if not world.won and world.gem.has_area():
		add_light(Vector2(world.gem.get_center()), 46, 0.8, Color("70f0c0"))
	if world.use_map:
		if world.here.boss != null and world.here.boss.bait:
			add_light(world.here.boss.bait_at(), 46, 0.8, Color("70f0c0"))
		for thing in world.here.critters:
			if thing.kind == thing.JELLY:
				add_light(thing.at, 48, thing.glow(), Color("8ac8ff"))
		for d: Dictionary in world.here.doors:
			if d.has("seal"):
				add_light(Vector2(d.cup.get_center()) + Vector2(0, 6), 60, 0.35 + 0.6 * d.get("shine", 0.0), Color("a8a4ff"))
		for bug in world.here.bugs:
			if not bug.baby and bug.state in [bug.HUNT, bug.LEAP] and not bug.in_sand(bug.head):
				add_light(bug.head, 26, 0.5, bug.EYE)
		if world.room == Vector2i(4, 1):
			add_light(Vector2(430, 211), 120, 0.8, Color("b48aff"))
		for thing in world.here.birds:
			if thing is Ember and not thing is Spike:
				add_light(thing.pos, 42, 0.7, Color("ff9a4a"))
		if world.here.boss != null and world.here.boss.state in [world.here.boss.DEN, world.here.boss.PIT]:
			add_light(world.here.boss.body[0], 60, 0.5 + 0.2 * sin(world.ticks * 0.12), world.here.boss.GLOW)
		if world.here.boss != null:
			for hole: Dictionary in world.here.boss.rift.holes:
				add_light(hole.at, 52, 0.55 * hole.open, world.IN_COLOR)
		if world.here.boss != null and world.here.boss.soft() and world.here.boss.safe <= 0.0:
			# Her shell is open: warm light spills out all the way down.
			for k in range(1, world.here.boss.body.size(), 3):
				if world.here.boss.showing(k):
					add_light(world.here.boss.body[k], 30, 0.75 + 0.25 * sin(world.here.boss.life * 9.0 - k * 0.8), Color("ff9a4a"))
		for i: int in world.lit:
			if world.cells[i] == world.GLASS:
				continue
			# A few lamps' worth of light, spread along the hot beam.
			if i % world.W % 34 == 10 and i / world.W == world.here.beams[0].mirror or i % world.W == world.here.beams[0].lens.x and i / world.W % 40 == 20:
				add_light(Vector2(i % world.W, i / world.W + 2), 34, 0.45, Color("ffd890"))
		if world.pickup_here():
			add_light(Vector2(world.here.pickup.get_center()), 58, 0.30 + 0.06 * sin(world.ticks * 0.06), world.Unlock.GIFTS[world.here.gift])
		if not world.testing():
			world.signs.lights(add_light)
		if world.map.rest(world.room) != Vector2i.ZERO and world.rest != world.room and not world.rings.going():   # a little, so you find it
			add_light(Vector2(world.map.rest(world.room)) - Vector2(4, 24), 44, 0.32, Color("b8c4e8"))
		if world.rings.going():
			add_light(Vector2(world.map.rest(world.room)) - Vector2(0, 19), 60, 0.8 * world.rings.wide(),
				world.OUT_COLOR if world.rings.time >= world.rings.THERE else world.IN_COLOR)
		if world.rest == world.room:
			var flare := maxf(1.0 - world.rest_time / 40.0, 0.0)
			add_light(Vector2(world.map.rest(world.room)) - Vector2(0, 20), 56 + 20 * flare,
				0.55 + 0.06 * sin(world.ticks * 0.21) * sin(world.ticks * 0.083) + 0.2 * flare, LAMP)
		for crack: Dictionary in world.here.cracks:
			if crack.has("orb") and not crack.broken:
				add_light(Vector2(crack.wall.get_center()) + Vector2(0, 5), 34 + 26 * crack.get("wake", 0.0), 0.6 + 0.4 * crack.get("wake", 0.0), world.IN_COLOR)
		for line: Rect2i in world.here.get("forces", []):
			add_light(Vector2(line.get_center()), 46, 0.55, world.IN_COLOR)
		for mend in world.here.get("mends", []):
			add_light(Vector2(mend.wall.get_center()), 40, 0.22 + 0.3 * mend.glow, mend.VEIN)
		for shard: Dictionary in world.here.shards:
			if not shard.taken:
				add_light(shard.at, 34, 0.6, Color("ffd070"))
	if world.use_map:
		for shaft: Vector4 in Biome.SHAFTS.get(world.room, []):
			add_light(Vector2(shaft.x + shaft.w * shaft.z, shaft.z - 14), 78, 0.35, MOON)
			add_beam(Vector2(shaft.x + shaft.w * 6.0, maxf(6.0, world.view.y - 20.0)), shaft.z * 1.5, MOON, 1.5, Vector2(shaft.w, 1.0).normalized(), 0.955)
	# Last, so they never push out a light that matters more.
	for thing: Dictionary in shining:
		ride(thing)
		var at := Vector2(thing.x, thing.y - 13)
		if Rect2(world.view, world.SCREEN).grow(70.0).has_point(at) and awake(thing):
			add_light(at, 92, SHINE * open_up(thing) * (0.94 + 0.06 * sin(world.ticks * 0.04 + thing.x)), SHINING)
	var places := PackedVector4Array()
	var colors := PackedVector4Array()
	for light in lights:
		places.append(Vector4(light.at.x, light.at.y, light.radius, light.strength))
		colors.append(Vector4(light.color.r, light.color.g, light.color.b, 1.0))
	var count := places.size()
	places.resize(16)
	colors.resize(16)
	for lit: ShaderMaterial in lit_things:
		lit.set_shader_parameter("light_count", count)
		lit.set_shader_parameter("lights", places)
		lit.set_shader_parameter("light_colors", colors)

func in_cave(_at: Vector2) -> bool:
	return world.use_map and world.room != Vector2i(1, 1)

# The back wall of the Sand Mother's cave: big rough facets, lit from the upper right,
# with darker hollows between them and old stalactites far back.
var cave_rock: ImageTexture
var cavern: ShaderMaterial
var cavern_sheet: Node2D
var halls := {}          # kind of place -> the two pictures of what's behind it
var relics := {}          # room -> the picture of what the mages left there
var beyond: ImageTexture  # what's waiting at the Edge
var streaming := 0.0
const RELICS := {
	Vector2i(8, 2): "paint_croft",
	Vector2i(8, 3): "paint_roots",
	Vector2i(8, 4): "paint_hive",
	Vector2i(6, 1): "paint_flue",
	Vector2i(7, 1): "paint_breach",
	Vector2i(6, 2): "paint_sluice",
	Vector2i(7, 2): "paint_cistern",
	Vector2i(6, 3): "paint_aqueduct",
	Vector2i(7, 3): "paint_pipes",
	Vector2i(6, 4): "paint_falls",
	Vector2i(7, 4): "paint_spire",
	Vector2i(1, 1): "paint_gate", Vector2i(1, 2): "paint_hall", Vector2i(2, 2): "paint_wells",
	Vector2i(3, 2): "paint_shrine", Vector2i(5, 2): "paint_kiln", Vector2i(5, 3): "paint_cloister", Vector2i(1, 3): "paint_under", Vector2i(4, 1): "paint_edge"}

func rough_rock(wide: int, high: int) -> ImageTexture:
	var lumps := FastNoiseLite.new()
	lumps.seed = 4
	lumps.noise_type = FastNoiseLite.TYPE_CELLULAR
	lumps.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	lumps.frequency = 0.028
	lumps.domain_warp_enabled = true
	lumps.domain_warp_amplitude = 14.0
	lumps.domain_warp_frequency = 0.03
	var rough := FastNoiseLite.new()
	rough.seed = 9
	rough.frequency = 0.05
	var tones: Array[Color] = [Color("0c0f1e"), Color("151a2e"), Color("20243a"), Color("322c40"), Color("4a3440"), Color("664844")]
	var img := Image.create(wide, high, false, Image.FORMAT_RGBA8)
	for x in wide:
		# Far-off stalactites hang in front of the deepest hollows.
		var hang := 34.0 + 16.0 * sin(x * 0.021 + 2.0)
		var beat := absf(fposmod(x + 9.0 * sin(x * 0.05), 37.0) - 18.5) / 18.5
		hang += pow(1.0 - beat, 3.0) * (26.0 + 22.0 * sin(x * 0.13))
		for y in high:
			var here_is := lumps.get_noise_2d(x, y * 1.5)
			var slope := here_is - lumps.get_noise_2d(x + 2, (y - 2) * 1.5)
			var hollow := rough.get_noise_2d(x * 0.32 + 90.0, y * 0.5)
			var light := 2.3 + slope * 7.0 + rough.get_noise_2d(x, y * 2.2) * 1.5 + (0.6 if here_is > -0.72 else -1.2)
			if hollow > 0.13:
				light = light * 0.35 + 0.1       # a side passage, lost in the dark
			if y < hang:
				light = 1.4 + (1.2 if fposmod(x + 9.0 * sin(x * 0.05), 37.0) > 20.0 else 0.0) + slope * 3.0
			elif y < hang + 3.0:
				light -= 1.2
			# Flat patches with clean edges.
			var tone := clampi(int(floorf(light + 0.25)), 0, 5)
			img.set_pixel(x, y, tones[tone])
	return ImageTexture.create_from_image(img)

func draw_caves() -> void:
	if not world.use_map:
		return
	if world.here.get("boss") != null:
		caves.draw_texture(cave_rock, Vector2.ZERO)
	elif relics.has(world.room):
		caves.draw_texture(relics[world.room], Vector2.ZERO)

# At the Edge: the last of them, and all the sand there is.
func draw_beyond() -> void:
	if world.room != Vector2i(4, 1) or not world.use_map:
		return
	far_away.draw_rect(Rect2(0, 0, world.W, world.H), Color("1c1430"))
	for k in 60:
		var star := Vector2(fposmod(k * 97.3, 560.0), fposmod(k * 53.7, 300.0))
		far_away.draw_rect(Rect2(star.floor(), Vector2.ONE), Color(0.7, 0.6, 1.0, 0.15 + 0.15 * sin(world.ticks * 0.03 + k)))
	far_away.draw_texture(beyond, Vector2(0, roundf(sin(world.ticks * 0.012) * 1.5)))
	var ring := Vector2(430, 372 - 304 + 304 * 0.47)
	var eyes := 0.0
	var flow := 1.0
	if world.ending != null:
		eyes = world.ending.eyes()
		flow = world.ending.flow()
	for turn in 90:
		var way := Vector2.from_angle(turn * TAU / 90.0 + world.ticks * 0.01)
		far_away.draw_rect(Rect2((ring + way * (17.0 + sin(turn * 1.7 + world.ticks * 0.09) * 1.5)).floor(), Vector2(2, 2)), Color(0.72, 0.52, 1.0, 0.85))
	for y in range(-14, 15):
		var half := sqrt(196.0 - y * y)
		far_away.draw_rect(Rect2(roundf(ring.x - half), ring.y + y, half * 2.0, 1), Color("0a0414"))
	if eyes > 0.0:
		for side: int in [-1, 1]:
			far_away.draw_rect(Rect2(430 + side * 9 - 3, 118 - 3.0 * eyes, 6, 6.0 * eyes), Color(0.9, 0.8, 1.0, eyes))
	streaming += flow * 0.006
	for k in 220:
		var way := fposmod(k * 0.6180339 + streaming * (0.7 + 0.6 * fposmod(k * 0.37, 1.0)), 1.0)
		var from := Vector2(fposmod(k * 71.7, 620.0) - 30.0, -10.0)
		var spot := from.lerp(ring, way * way)
		spot.x = lerpf(from.x, ring.x, pow(way, 3.0)) + sin(way * 9.0 + k) * 5.0 * (1.0 - way)
		if flow < -0.3:   # now it comes to you
			spot = ring.lerp(world.mouth(), 1.0 - way) + Vector2(sin(way * 14.0 + k), cos(way * 11.0 + k * 2.0)) * 16.0 * way * (1.0 - way) * 4.0
		var hue := Color("ffd890") if k % 5 == 0 else Color("c89a58")
		far_away.draw_rect(Rect2(spot.floor(), Vector2(1, 2 if absf(flow) > 0.2 else 1)), Color(hue, 0.35 + 0.6 * way))

# --- Things that grow and hang ---
# Every bit of stone or sand with air right above or below it, row by row. Looking at all
# the cells one at a time takes long enough to notice, so this skips along whole stretches.
var edges_here := PackedInt32Array()

func find_edges() -> PackedInt32Array:
	var found := PackedInt32Array()
	var cells: PackedByteArray = world.cells
	var wide: int = world.W
	var last: int = wide * (world.H - 1)
	var air: int = world.EMPTY
	for solid: int in [world.STONE, world.SAND]:
		var i := cells.find(solid, wide)
		while i >= 0 and i < last:
			if cells[i - wide] == air or cells[i + wide] == air:
				found.append(i)
				i += 1
			else:
				# Nothing here, and nothing until there's air above or below again.
				var up := cells.find(air, i - wide)
				var down := cells.find(air, i + wide)
				i = mini(up + wide if up >= 0 else last, down - wide if down >= 0 else last)
			if i < last and cells[i] != solid:
				i = cells.find(solid, i)
	found.sort()
	return found

# Looks over the room once and decides what goes where.
func grow() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(world.room) + 5
	var moss := mossy(world.room)
	edges_here = find_edges()
	for i in edges_here:
			var x: int = i % world.W
			@warning_ignore("integer_division")
			var y: int = i / world.W
			if y < 3 or x < 5 or x >= world.W - 5 or world.cells[i] != world.STONE or world.in_sky(Vector2i(x, y), world.here):
				continue
			var above: int = world.cells[(y - 1) * world.W + x]
			var below: int = world.cells[(y + 1) * world.W + x]
			if above == world.EMPTY:
				# Dry grass comes in patches, with thorns between them.
				var patch := sin(x * 0.11 + world.room.x * 3.0) + sin(x * 0.037 + y)
				if dice.randf() < ((0.04 + 0.5 * moss) if patch > 0.6 else 0.004):
					found.append({"kind": "grass", "x": x, "y": y, "size": dice.randi_range(2, 7 if patch > 0.6 else 4), "tone": dice.randf()})
				elif dice.randf() < 0.016 * moss:
					found.append({"kind": "leaf", "x": x, "y": y, "size": dice.randi_range(7, 20), "tone": dice.randf()})
				elif dice.randf() < 0.018 * moss:
					found.append({"kind": "mushroom", "x": x, "y": y, "size": dice.randi_range(3, 9), "tone": dice.randf()})
				elif dice.randf() < 0.007:
					found.append({"kind": "thorn", "x": x, "y": y, "size": dice.randi_range(5, 11), "tone": dice.randf()})
				elif dice.randf() < 0.025:
					found.append({"kind": "pebble", "x": x, "y": y, "size": dice.randi_range(1, 4), "tone": dice.randf()})
				# Sand blows off the end of every ledge.
				if world.cells[y * world.W + x - 1] == world.EMPTY and world.cells[(y + 6) * world.W + x - 3] == world.EMPTY if y + 6 < world.H else false:
					found.append({"kind": "spill", "x": x, "y": y, "size": 1, "tone": dice.randf()})
			elif below == world.EMPTY:
				if dice.randf() < 0.03 * moss:
					hang_loop(found, x, y, dice)
				if dice.randf() < 0.012 + 0.09 * moss:
					found.append({"kind": "root", "x": x, "y": y, "size": dice.randi_range(3, 9 + int(12.0 * moss)), "tone": dice.randf()})
				elif dice.randf() < 0.012 and x < world.W - 14 and room_below(x, y):
					found.append({"kind": "banner", "x": x, "y": y, "size": dice.randi_range(13, 30), "tone": dice.randf()})
	sow_light(found, dice)
	leave_things(found)
	return found

# What people left lying about: jars, broken masonry, bones, chains, and webs in the corners.
# All of it is only to look at.
func leave_things(found: Array[Dictionary]) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(world.room) + 77
	var built: bool = world.use_map and Biome.NATURAL.get(world.room, 0.42) <= Biome.BUILT_OVER
	var free := -100   # keeps them apart
	for i in edges_here:
			var x: int = i % world.W
			@warning_ignore("integer_division")
			var y: int = i / world.W
			if y < 8 or y >= world.H - 3 or x < 8 or x >= world.W - 8 or world.cells[i] != world.STONE or world.in_sky(Vector2i(x, y), world.here):
				continue
			var above: int = world.cells[(y - 1) * world.W + x]
			var below: int = world.cells[(y + 1) * world.W + x]
			if above == world.EMPTY and absi(x - free) > 26 and level(x, y, 5) and dice.randf() < 0.035:
				free = x
				var kind: String = ["urn", "urn", "rubble", "rubble", "bones"][dice.randi() % 5] if built else ["rubble", "bones"][dice.randi() % 2]
				found.append({"kind": kind, "x": x, "y": y, "size": dice.randi_range(5, 10), "tone": dice.randf()})
			elif below == world.EMPTY:
				if world.cells[(y + 1) * world.W + x - 1] == world.STONE and world.cells[(y + 5) * world.W + x - 1] == world.STONE and world.cells[(y + 5) * world.W + x + 4] == world.EMPTY and dice.randf() < 0.45:
					found.append({"kind": "web", "x": x, "y": y, "size": dice.randi_range(7, 13), "tone": 1.0})
				elif world.cells[(y + 1) * world.W + x + 1] == world.STONE and world.cells[(y + 5) * world.W + x + 1] == world.STONE and world.cells[(y + 5) * world.W + x - 4] == world.EMPTY and dice.randf() < 0.45:
					found.append({"kind": "web", "x": x, "y": y, "size": dice.randi_range(7, 13), "tone": 0.0})
				elif built and dice.randf() < 0.006 and room_below(x, y):
					found.append({"kind": "chain", "x": x, "y": y, "size": dice.randi_range(12, 38), "tone": dice.randf()})

# Flat floor with nothing on it, this far to both sides.
func level(x: int, y: int, far: int) -> bool:
	for k in range(-far, far + 1):
		if world.cells[y * world.W + x + k] != world.STONE or world.cells[(y - 1) * world.W + x + k] != world.EMPTY or world.cells[(y - 9) * world.W + x + k] != world.EMPTY:
			return false
	var here_is := Rect2(x - 12, y - 24, 24, 26)
	if here_is.grow_individual(12, 0, 12, 0).has_point(Vector2(world.map.rest(world.room))) if world.use_map else false:
		return false
	for d: Dictionary in world.here.get("doors", []):   # not where a bowl or a door is
		if here_is.intersects(Rect2(d.cup)) or here_is.intersects(Rect2(d.door)):
			return false
	return true

func mossy(room: Vector2i) -> float:
	return float(Biome.MOSSY.get(room, 0.0)) if world.use_map else 0.3

func leaves(room: Vector2i) -> Array:
	return Biome.MOSSES.get(room, Biome.MOSS) if world.use_map else Biome.MOSS

# A vine from this bit of roof to another one a little to the right.
func hang_loop(found: Array[Dictionary], x: int, y: int, dice: RandomNumberGenerator) -> void:
	var wide := dice.randi_range(26, 74)
	if x + wide >= world.W - 5:
		return
	for lift in range(-14, 15):
		var to: int = (y + lift) * world.W + x + wide
		if y + lift < 3 or y + lift >= world.H - 30 or world.cells[to] != world.STONE or world.cells[to + world.W] != world.EMPTY:
			continue
		var sag := wide * dice.randf_range(0.16, 0.36)
		for k in range(4, wide - 3, 4):   # nothing in the way
			var way := float(k) / wide
			if world.cells[(y + 2 + int(lift * way + 4.0 * way * (1.0 - way) * sag)) * world.W + x + k] != world.EMPTY:
				return
		found.append({"kind": "swag", "x": x, "y": y, "size": wide, "lift": float(lift), "sag": sag, "tone": dice.randf()})
		return

# A few plants that shine, far apart, where it would otherwise be dark.
func sow_light(found: Array[Dictionary], dice: RandomNumberGenerator) -> void:
	var most: int = Biome.SHINERS.get(world.room, 0) if world.use_map else 0
	if most == 0:
		return
	var taken: Array[Vector2] = []
	for hook: Vector3 in LANTERNS.get(world.room, []):
		taken.append(Vector2(hook.x, hook.y + hook.z))
	var rest: Vector2i = world.map.rest(world.room)
	if rest != Vector2i.ZERO:
		taken.append(Vector2(rest))
	var spots: Array[Vector2i] = []
	for i in edges_here:
		var x: int = i % world.W
		@warning_ignore("integer_division")
		var y: int = i / world.W
		if y >= 24 and y < world.H - 4 and x >= 16 and x < world.W - 16 and world.cells[i - world.W] == world.EMPTY and not world.in_sky(Vector2i(x, y), world.here):
			spots.append(Vector2i(x, y))
	for go in 500 if not spots.is_empty() else 0:
		var spot: Vector2i = spots[dice.randi() % spots.size()]
		var x := spot.x
		var y := spot.y
		var fits := true
		for up: int in [6, 14, 20]:
			for side: int in [-6, 0, 6]:
				fits = fits and world.cells[(y - up) * world.W + x + side] == world.EMPTY
		for other in taken:
			fits = fits and other.distance_to(Vector2(x, y)) > 170.0
		if fits and most > 0:
			most -= 1
			taken.append(Vector2(x, y))
			found.append({"kind": "shining", "x": x, "y": y, "size": dice.randi_range(14, 20), "tone": dice.randf()})

# The shining plants that grow in sand move up and down with it.
func ride(thing: Dictionary) -> void:
	for step: int in [0, -1, 1, -2, 2, -3, 3]:
		var y: int = thing.y + step
		if y > 1 and y < world.H and world.cells[y * world.W + thing.x] in [world.SAND, world.WET, world.STONE] and world.cells[(y - 1) * world.W + thing.x] == world.EMPTY:
			thing.y = y
			return

# It opens a little wider when you come close.
func open_up(thing: Dictionary) -> float:
	var near := 1.0 - smoothstep(20.0, 80.0, Vector2(world.pos).distance_to(Vector2(thing.x, thing.y - 10)))
	thing.open = lerpf(thing.get("open", 0.0), near, 0.04)
	return 0.82 + 0.28 * float(thing.open)

# A broad leaf on a thin stalk, with veins.
func draw_leaf(thing: Dictionary, wind: float, bright: float, green: Array) -> void:
	var tint := Color(bright, bright, bright)
	var tall: int = thing.size
	var side := 1.0 if thing.tone > 0.5 else -1.0
	var top := Vector2(thing.x, thing.y - 1)
	for k in tall:
		var way := float(k) / tall
		top = Vector2(thing.x + roundf(side * way * way * 4.0 + wind * way * way * 0.7), thing.y - 1 - k)
		greens.draw_rect(Rect2(top, Vector2.ONE), green[0] * tint)
	var wide := 4 + tall / 2
	var high := 2 + tall / 8
	for y in range(-high, high + 1):
		for x in range(-wide, wide + 1):
			var out := Vector2(float(x) / wide, float(y) / high)
			var rag := 1.0 - 0.13 * float(posmod(x * 5 + y * 3, 4) == 0)
			if out.length() > rag or (y > 0 and absi(x) < y):   # a notch, like a lily pad
				continue
			var turn := fposmod(atan2(out.y, out.x) * 9.0 / TAU, 1.0)
			var tone := 0 if turn < 0.16 else 2 if y <= -high + 1 else 1
			greens.draw_rect(Rect2(top + Vector2(x, y + roundf(x * side * 0.18)), Vector2.ONE), green[tone] * tint)

# A plant so bright that it lights the room. Bury it and it goes out.
func draw_shining(thing: Dictionary, wind: float, you: Vector2) -> void:
	var foot := Vector2(thing.x, thing.y - 1)
	var open: float = thing.get("open", 0.0)
	var push := clampf((thing.x - you.x) / 10.0, -1.0, 1.0) * maxf(1.0 - absf(thing.x - you.x) / 16.0, 0.0) * 3.0 if absf(thing.y - you.y) < 14.0 else 0.0
	# Five stems of different heights, the tallest almost in the middle.
	for stem in 5:
		var order: int = [0, 4, 1, 3, 2][stem]   # the tallest is drawn last
		var lean: float = [-0.62, -0.30, 0.10, 0.34, 0.70][order] * (1.0 + 0.25 * open) + sin(thing.tone * 20.0 + order * 2.0) * 0.08
		var tall: float = thing.size * [0.45, 0.78, 1.15, 0.62, 0.40][order] * (0.92 + 0.14 * open)
		var tip := foot
		for k in int(tall):
			var way := k / tall
			tip = foot + Vector2(lean * k * (0.5 + 0.5 * way) + (wind * 0.4 + push) * way * way, -k)
			greens.draw_rect(Rect2(tip.round(), Vector2.ONE), Color("2f6a34").lerp(Color("c8e878"), way))
		var hue: Color = [Color("7cb03c"), Color("d8f080"), Color("ffffff"), Color("f0ffb8"), Color("8cc04a")][order]
		var side := 1.0 if lean > 0.0 else -1.0
		# Pointed leaves: one at the tip, and on tall stems one lower down the other way.
		for leaf in 2 if tall > 9.0 else 1:
			var from := tip if leaf == 0 else tip.lerp(foot, 0.42)
			var way := side if leaf == 0 else -side
			var shape: Array = [1, 2, 3, 3, 2, 2, 1] if leaf == 0 else [1, 2, 2, 1, 1]
			for k in shape.size():
				var half: int = shape[k]
				var spot := (from + Vector2(way * k, -0.75 * k + 0.09 * k * k)).round()
				greens.draw_rect(Rect2(spot - Vector2(0, half / 2), Vector2(1, half)), hue if leaf == 0 else hue.darkened(0.3))
				if half == 3:
					greens.draw_rect(Rect2(spot + Vector2(0, 1), Vector2.ONE), hue.darkened(0.35))
	for k in 7:   # low leaves in its own light
		var side := -1 if k % 2 else 1
		greens.draw_rect(Rect2(foot + Vector2(side * (2 + k), -1 - k % 3), Vector2(3, 1)), Color("3f7c34") if k % 3 else Color("9cc850"))
	for k in 8:   # specks that come off it and float up
		var age := fposmod(k * 0.377 + world.ticks * 0.0032 * (1.0 + k % 3 * 0.3), 1.0)
		var at := foot + Vector2(sin(k * 2.4 + world.ticks * 0.013) * (5.0 + age * 16.0) + wind * age * 4.0, -8.0 - age * 36.0)
		if world.material(at) == world.EMPTY:
			greens.draw_rect(Rect2(at.floor(), Vector2.ONE), Color(1.0, 1.0, 0.86, sin(age * PI)))

# Whether there's a flat bit of roof here with enough air under it for some cloth.
func room_below(x: int, y: int) -> bool:
	for hook: Vector3 in LANTERNS.get(world.room, []) if world.use_map else []:
		if absf(hook.x - x - 3.0) < 24.0 and absf(hook.y - y) < 60.0:   # not in front of a lantern
			return false
	for k in 7:
		if world.cells[y * world.W + x + k] != world.STONE:
			return false
		for down: int in [1, 20, 44]:
			if y + down >= world.H or world.cells[(y + down) * world.W + x + k] != world.EMPTY:
				return false
	return true

# Not broken away, and not under sand or water.
func awake(thing: Dictionary) -> bool:
	var up: int = -1 if not thing.kind in ["root", "banner", "swag", "web", "chain"] else 1
	if thing.kind == "shining":
		return world.cells[thing.y * world.W + thing.x] != world.EMPTY and world.cells[(thing.y - 1) * world.W + thing.x] == world.EMPTY
	return world.cells[thing.y * world.W + thing.x] == world.STONE and (thing.kind != "swag" or world.cells[(thing.y + int(thing.lift)) * world.W + thing.x + thing.size] == world.STONE) and world.cells[(thing.y + up) * world.W + thing.x] == world.EMPTY

# How lit something small is.
func seen(at: Vector2) -> float:
	var sum := 0.88
	for light in lights:
		var near := maxf(1.0 - at.distance_to(light.at) / light.radius, 0.0)
		sum += near * near * float(light.strength) * 0.4
	return minf(sum, 1.15)

# How hard the wind is blowing right now. It comes from the right, in gusts that you can
# see crossing the room.
func gust(x := 0.0) -> float:
	var t: float = world.ticks + x * 0.5
	var blow := 0.42 + 0.34 * sin(t * 0.013) + 0.24 * sin(t * 0.031 + 1.0)
	return clampf(blow, 0.10, 1.0) * GUSTS * float(Biome.WIND.get(world.room, 1.0) if world.use_map else 0.5)

func draw_greens() -> void:
	var time: float = world.ticks * 0.03
	var you := Vector2(world.pos) + Vector2(4, 14)
	var green := leaves(world.room)
	for thing: Dictionary in plants.get(world.room, []):
		var x: int = thing.x
		var y: int = thing.y
		if not Rect2(world.view, world.SCREEN).grow(24.0).has_point(Vector2(x, y)) or not awake(thing):
			continue
		var bright := seen(Vector2(x, y))
		var blow := gust(x)
		var wind := -2.6 * blow + sin(time * (1.0 + blow) + x * 0.05) * 0.6 + sin(time * 4.3 + x * 0.21) * 0.6 * blow
		match thing.kind:
			"grass":
				# It bends out of your way.
				var gap := x - you.x
				if absf(gap) < 8.0 and absf(y - you.y) < 5.0:
					wind += signf(gap) * (1.0 - absf(gap) / 8.0) * 3.0
				var color: Color = green[1].lerp(green[3], 0.25 + 0.5 * float(thing.tone)) * bright
				color.a = 1.0
				for k in thing.size:
					var lean := roundf(wind * k * k / 12.0)
					greens.draw_rect(Rect2(x + lean, y - 1 - k, 1, 1), color.darkened(0.5 - 0.5 * k / thing.size))
			"thorn":
				# Bare branches, stiff enough to only shiver.
				for branch in 5:
					var way := Vector2.from_angle(-PI / 2.0 + (branch - 2) * 0.42 + sin(thing.tone * 30.0 + branch) * 0.25 - blow * 0.12)
					var at := Vector2(x, y - 1)
					for k in int(thing.size * (0.6 + 0.4 * fposmod(thing.tone * 7.0 + branch * 0.37, 1.0))):
						greens.draw_rect(Rect2(at.round(), Vector2.ONE), DEAD.darkened(0.25 * float(branch % 2)))
						at += way + Vector2(sin(k * 1.9 + branch) * 0.35, 0)
						if k % 3 == 2:
							greens.draw_rect(Rect2((at + Vector2(1 if branch % 2 else -1, -1)).round(), Vector2.ONE), DEAD.lightened(0.18))
			"spill":
				for k in 9:
					var age := fposmod(k / 9.0 + world.ticks * 0.013 + thing.tone, 1.0)
					var at := Vector2(x - 1 - age * (8.0 + 20.0 * blow) - fposmod(k * 2.7, 3.0), y + age * age * 34.0)
					if age < 0.25 + 0.75 * blow and world.material(at) == world.EMPTY:
						greens.draw_rect(Rect2(at.floor(), Vector2.ONE), Color(Biome.SAND[3], 0.75 * (1.0 - age)))
			"banner":
				# Torn temple cloth, streaming out when it gusts.
				var color := BANNER.lerp(Color("c98a4a"), 0.6 * float(thing.tone > 0.6)).lerp(fog, 0.12)
				greens.draw_rect(Rect2(x, y + 1, 7, 1), DEAD)
				for k in thing.size:
					var down: float = float(k) / thing.size
					var shift := roundf(-down * down * thing.size * 0.75 * blow + sin(time * 3.0 - k * 0.35 + x) * down * 2.2 * (0.4 + blow))
					var lift := roundf(down * down * thing.size * 0.30 * blow)
					for w in 7:
						if k > thing.size - 1 - posmod(int(thing.tone * 50.0) + w * 5, 7):
							continue
						var fold := sin(w * 1.1 + time * 3.0 - k * 0.35)
						var part := color.darkened(0.22) if fold < -0.3 else color.lightened(0.10) if fold > 0.7 else color
						if k in [4, 5] or w == 3 and k > 7 and k < thing.size - 8:
							part = part.lerp(Color("f2d49a"), 0.6)
						greens.draw_rect(Rect2(x + w + shift, y + 2 + k - lift, 1, 1), part)
			"pebble":
				greens.draw_rect(Rect2(x, y - 1, thing.size + 1, 1), Color("343c50"))
				greens.draw_rect(Rect2(x + 1, y - 2, thing.size - 1, 1), Color("7c8494"))
			"urn":
				draw_urn(thing, Color(bright, bright, bright))
			"rubble":
				var stones: Array = Biome.STONES.get(world.room, Biome.STONE)
				for k in 4:
					var wide := 2 + posmod(int(thing.tone * 90.0) + k * 3, 4)
					var high := 1 + posmod(int(thing.tone * 70.0) + k * 5, 3) + (2 if k == 1 else 0)
					var at := Vector2(x - 6 + k * 3 + posmod(k * 7, 2), y - high)
					greens.draw_rect(Rect2(at, Vector2(wide, high)), stones[1].darkened(0.30) * Color(bright, bright, bright))
					greens.draw_rect(Rect2(at, Vector2(wide, 1)), stones[2].darkened(0.10) * Color(bright, bright, bright))
			"bones":
				var pale := Color("b8ab92") * Color(bright, bright, bright)
				var way := 1 if thing.tone > 0.5 else -1
				greens.draw_rect(Rect2(x - 2, y - 4, 4, 3), pale)          # the skull
				greens.draw_rect(Rect2(x - 1, y - 1, 3, 1), pale.darkened(0.25))
				greens.draw_rect(Rect2(x - 1 if way < 0 else x + 0, y - 3, 1, 1), Color("1a1620"))
				for k in 3:   # ribs
					greens.draw_rect(Rect2(x + way * (4 + k * 2), y - 3 + k % 2, 1, 3 - k % 2), pale.darkened(0.15))
				greens.draw_rect(Rect2(x + way * 5 - 2, y - 1, 6, 1), pale.darkened(0.3))
			"web":
				var side := 1 if thing.tone > 0.5 else -1
				for turn in 4:   # threads out from the corner, and rounds between them
					var out := Vector2(side, 0).rotated(side * turn * PI / 6.0)
					for k in thing.size:
						if k % 2 == 0 or turn in [0, 3]:
							greens.draw_rect(Rect2((Vector2(x, y + 1) + out * k).round(), Vector2.ONE), Color(0.72, 0.80, 0.86, 0.20))
				for r: float in [0.4, 0.7, 1.0]:
					for k in 7:
						var out: Vector2 = Vector2(side, 0).rotated(side * k * PI / 12.0) * thing.size * r * (0.90 + 0.10 * absf(cos(k * PI / 2.0)))
						greens.draw_rect(Rect2((Vector2(x, y + 1) + out).round(), Vector2.ONE), Color(0.72, 0.80, 0.86, 0.17))
			"chain":
				for k in range(0, thing.size, 3):
					var lean := roundf(wind * k * k / 500.0)
					greens.draw_rect(Rect2(x + lean, y + 1 + k, 1, 3), Color("3c3a48") * Color(bright, bright, bright))
					greens.draw_rect(Rect2(x + lean - 1, y + 2 + k, 3, 1), Color("54505e") * Color(bright, bright, bright))
				if thing.tone > 0.5:   # and a hook
					var lean := roundf(wind * thing.size * thing.size / 500.0)
					greens.draw_rect(Rect2(x + lean, y + 1 + thing.size, 1, 4), Color("6a6470") * Color(bright, bright, bright))
					greens.draw_rect(Rect2(x + lean - 3, y + 4 + thing.size, 3, 1), Color("6a6470") * Color(bright, bright, bright))
					greens.draw_rect(Rect2(x + lean - 3, y + 3 + thing.size, 1, 1), Color("6a6470") * Color(bright, bright, bright))
			"root":
				for k in thing.size:
					var lean := roundf(wind * k * k / 60.0 + sin(k * 0.7 + x) * 0.6)
					greens.draw_rect(Rect2(x + lean, y + 1 + k, 1, 1), green[0].lerp(green[2], float(k) / 26.0) if k % 4 else green[2] * bright)
					if k % 5 == 3:
						greens.draw_rect(Rect2(x + lean + (1 if k % 2 else -1), y + 1 + k, 1, 1), green[2] * bright)
			"swag":
				# A vine that hangs in a loop from one bit of roof to the next.
				for k in range(0, thing.size + 1):
					var way: float = float(k) / thing.size
					var sag: float = 4.0 * way * (1.0 - way)
					var spot := Vector2(x + k + roundf(wind * sag * 0.6), y + 1 + lerpf(0.0, thing.lift, way) + sag * thing.sag).floor()
					greens.draw_rect(Rect2(spot, Vector2(1, 2 if absf(way - 0.5) > 0.3 else 1)), green[1] * Color(bright, bright, bright))
					if posmod(k * 7 + x, 9) < 3:
						greens.draw_rect(Rect2(spot + Vector2(0, 1), Vector2(1, 1 + posmod(k, 3))), green[2] * Color(bright, bright, bright))
			"mushroom":
				var tall: int = thing.size
				var wide := 2 + tall / 2
				var tint := Color(bright, bright, bright)
				greens.draw_rect(Rect2(x, y - tall, 1 + tall / 6, tall), Color("b0a0a4") * tint)
				for row in 1 + wide / 2:
					var half := wide - (row * row + row) / 2
					greens.draw_rect(Rect2(x - half, y - tall - row, half * 2 + 1 + tall / 6, 1), (CAP.darkened(0.35) if row == 0 else CAP if row < wide / 2 else CAP.lightened(0.3)) * tint)
				greens.draw_rect(Rect2(x - 1, y - tall - 1, 1, 1), Color("e8a8b0") * tint)
			"leaf":
				draw_leaf(thing, wind, bright, green)
			"shining":
				draw_shining(thing, wind, you)
	for hook: Vector3 in LANTERNS.get(world.room, []) if world.use_map else []:
		draw_lantern(hook)
	if world.use_map and world.map.rest(world.room) != Vector2i.ZERO and not world.testing():
		var foot: Vector2i = world.map.rest(world.room)
		world.rings.draw(greens, foot, seen(Vector2(foot) - Vector2(0, 12)) + 0.05)
	draw_lenses()

# A clay jar, painted with a band. Some have lost their necks.
func draw_urn(thing: Dictionary, tint: Color) -> void:
	var clay := Color("8a5a48").lerp(Color("6a6a86"), 0.7 if fposmod(thing.tone * 7.0, 1.0) > 0.6 else 0.0) * tint
	var tall: int = thing.size
	var broken: bool = thing.tone < 0.35
	for k in tall:
		var way := float(k) / tall
		if broken and k < tall / 3 + posmod(k, 2):
			continue
		var half := roundf(tall * 0.36 * (0.42 if way < 0.22 and way > 0.08 else 0.62 if way <= 0.08 else 0.45 + 0.60 * sin((way - 0.2) * 3.0)))
		var row := Vector2(thing.x - half, thing.y - tall + k)
		var tone := clay.darkened(0.45) if absf(way - 0.52) < 0.07 else clay
		greens.draw_rect(Rect2(row, Vector2(half * 2 + 1, 1)), tone)
		greens.draw_rect(Rect2(row, Vector2(1, 1)), tone.darkened(0.35))
		greens.draw_rect(Rect2(row + Vector2(half * 2 - 1, 0), Vector2(1, 1)), tone.lightened(0.25))
	if broken:
		greens.draw_rect(Rect2(thing.x + tall / 2 + 1, thing.y - 1, 3, 1), clay.darkened(0.15))
		greens.draw_rect(Rect2(thing.x - tall / 2 - 3, thing.y - 1, 2, 1), clay.darkened(0.3))

func draw_lantern(hook: Vector3) -> void:
	var at := lantern_at(hook)
	for k in range(0, int(hook.z) - 4, 2):
		greens.draw_rect(Rect2(roundf(lerpf(hook.x, at.x, k / hook.z)), hook.y + k, 1, 1), Color("2a1a1a"))
	greens.draw_rect(Rect2(at + Vector2(-1, -5), Vector2(3, 1)), Color("2a1a1a"))
	greens.draw_rect(Rect2(at + Vector2(-2, -4), Vector2(5, 1)), Color("4a2f24"))
	greens.draw_rect(Rect2(at + Vector2(-2, -3), Vector2(5, 5)), Color("ffb648"))
	greens.draw_rect(Rect2(at + Vector2(-1, -2), Vector2(3, 3)), Color("fff0b8"))
	greens.draw_rect(Rect2(at + Vector2(-2, 2), Vector2(5, 1)), Color("4a2f24"))
	greens.draw_rect(Rect2(at + Vector2(-2, -3), Vector2(1, 5)), Color("4a2f24"))
	greens.draw_rect(Rect2(at + Vector2(2, -3), Vector2(1, 5)), Color("4a2f24"))

# A sunbeam squeezed through a lens: white hot in the middle, with a soft edge.
func draw_rays() -> void:
	for shaft: Vector4 in Biome.SHAFTS.get(world.room, []) if world.use_map else []:
		for y in range(0, int(shaft.z)):
			var way := y / shaft.z
			var wide := shaft.y * (1.0 + way * 0.7)
			var middle := shaft.x + shaft.w * y
			var power := SHAFT * (1.0 - way * 0.55) * (0.92 + 0.08 * sin(world.ticks * 0.013))
			for band in 4:   # brighter toward the middle, in steps
				var half := roundf(wide * (0.5 - band * 0.11) + sin(world.ticks * 0.01 + band * 2.0) * 1.5)
				rays.draw_rect(Rect2(roundf(middle - half), y, half * 2, 1), Color(0.62, 0.82, 1.0, power * 0.20))
		for k in 26:     # dust and sand drifting down through it
			var way := fposmod(k * 0.377 + world.ticks * 0.0011 * (1.0 + k % 4 * 0.5), 1.0)
			var at := Vector2(shaft.x + shaft.w * shaft.z * way + sin(k * 5.1 + world.ticks * 0.008) * shaft.y * 0.55, way * shaft.z)
			rays.draw_rect(Rect2(at.floor(), Vector2.ONE), Color(0.85, 0.95, 1.0, 0.65 * sin(way * PI)))
	for beam: Dictionary in world.here.get("beams", []):
		var lens: Vector2i = beam.lens
		var wide: int = beam.wide
		var flicker := 0.9 + 0.1 * sin(world.ticks * 0.21) * sin(world.ticks * 0.13)
		var low := lens.y
		while low < world.H and world.lit.has(low * world.W + lens.x) and low < beam.mirror:
			low += 1
		var from := Vector2(lens)
		var tall := float(low - lens.y)
		for k in 4:
			rays.draw_rect(Rect2(from.x - 4 + k, from.y, wide + 8 - k * 2, tall), Color(1.0, 0.66, 0.3, 0.10 * flicker))
		rays.draw_rect(Rect2(from, Vector2(wide, tall)), Color(1.0, 0.82, 0.5, 0.50 * flicker))
		for row in wide:
			var y: int = int(beam.mirror) + row
			var left: int = lens.x + row
			while world.lit.has(y * world.W + left - 1):
				left -= 1
			if not world.lit.has(y * world.W + lens.x + row):
				continue
			# Inside glass it's only a faint gleam, so you can see the glass.
			var from_x := left
			while from_x < lens.x + row:
				var in_glass: bool = world.cells[y * world.W + from_x] == world.GLASS
				var to_x := from_x
				while to_x < lens.x + row and (world.cells[y * world.W + to_x] == world.GLASS) == in_glass:
					to_x += 1
				var power := (0.10 if in_glass else 1.0) * flicker
				rays.draw_rect(Rect2(from_x, y, to_x - from_x, 1), Color(1.0, 0.82, 0.5, 0.50 * power))
				for k in 3:
					rays.draw_rect(Rect2(from_x, y - 3 + k if row < 2 else y + 3 - k, to_x - from_x, 1), Color(1.0, 0.66, 0.3, 0.07 * (k + 1) * power))
				from_x = to_x
		# Motes burning up as they drift through.
		for k in 9:
			var way := fposmod(k * 0.37 + world.ticks * 0.0016 * (1.0 + k % 3), 1.0)
			var at := Vector2(lens.x + k % wide, lerpf(lens.y, beam.mirror, way))
			if at.y < low:
				rays.draw_rect(Rect2(at.floor(), Vector2.ONE), Color(1, 1, 0.9, 0.7))

# The brass lens in the ceiling and the bronze mirror it points at.
func draw_lenses() -> void:
	for beam: Dictionary in world.here.get("beams", []):
		var middle := Vector2(beam.lens.x + beam.wide / 2.0, 4)
		for row: Vector3 in [Vector3(9, 0, 3), Vector3(7, 3, 2)]:
			greens.draw_rect(Rect2(middle.x - row.x, row.y, row.x * 2, row.z), Color("6b4231"))
			greens.draw_rect(Rect2(middle.x - row.x, row.y, row.x * 2, 1), Color("d8a05c"))
		greens.draw_rect(Rect2(middle.x - 4, 3, 8, 3), Color("fff0c0"))
		greens.draw_rect(Rect2(middle.x - 3, 6, 6, 1), Color("bfe8e0"))
		for k in int(beam.wide) + 1:
			var at := Vector2(beam.lens.x + k, beam.mirror + k)
			greens.draw_rect(Rect2(at, Vector2(6 - k - 1, 1)), Color("8a5d3f"))
			greens.draw_rect(Rect2(at - Vector2(1, 0), Vector2(2, 1)), Color("ffe6b0"))

# --- In front ---
# Sand in the wind: long thin streaks, and grains skipping along with them.
func draw_dust() -> void:
	var blow := gust(world.view.x + 160.0)
	blown += 0.5 + 5.0 * blow
	for k in 30:
		var near := 0.35 + 0.65 * fposmod(k * 0.618, 1.0)
		var wide: float = world.SCREEN.x + 80.0
		var x := fposmod(k * 83.7 - blown * near - world.view.x * near, wide) - 40.0
		var y := fposmod(k * 47.3 + sin(world.ticks * 0.009 + k) * 8.0 + (wide - x) * 0.05 - world.view.y, world.SCREEN.y)
		if world.use_map and world.room != Vector2i(1, 1) and world.room != Vector2i(0, 0):
			# Inside, only pale specks that drift and wink.
			x = fposmod(k * 83.7 - world.ticks * 0.05 * near - world.view.x * near, wide) - 40.0
			var wink := sin(world.ticks * (0.010 + 0.012 * near) + k * 2.1)
			if wink > 0.2:
				dust.draw_rect(Rect2(Vector2(world.view) + Vector2(x, y).floor(), Vector2.ONE), Color(0.80, 0.95, 0.92, (wink - 0.2) * 0.55 * near))
			continue
		if k % 3 == 0:
			dust.draw_rect(Rect2(Vector2(world.view) + Vector2(x, y).floor(), Vector2(1, 1)), Color(Biome.SAND[2], 0.12 + 0.20 * near))
			continue
		var long := floorf((4.0 + 34.0 * near) * blow)
		var clear := (0.02 + 0.09 * near) * smoothstep(0.1, 0.7, blow)
		if clear > 0.02:
			dust.draw_rect(Rect2(Vector2(world.view) + Vector2(x, y).floor(), Vector2(long, 1)), Color(0.80, 0.90, 1.0, clear))
			dust.draw_rect(Rect2(Vector2(world.view) + Vector2(x + 3, y).floor(), Vector2(long * 0.4, 1)), Color(0.80, 0.90, 1.0, clear))

# Now and then something enormous leaps through the dunes, far away. (You'll meet it.)
func draw_crawler() -> void:
	if not world.use_map or world.here.get("boss") != null:
		return
	var clock := fposmod(world.ticks + 2500.0, 4200.0)
	if clock > 1500.0:
		return
	var shade := Biome.INK.lerp(fog, 0.62)
	shade.a = 1.0
	var way := 1.0 if int((world.ticks + 2500) / 4200) % 2 == 0 else -1.0
	for k in range(80, -1, -1):
		var along := clock * 0.42 - k * 2.6 - 20.0
		var x := along if way > 0.0 else 320.0 - along
		var y := 150.0 - maxf(sin(along * 0.024), -0.4) * 92.0
		var at := Vector2(world.view) + Vector2(x, y).round() - sway * 0.4
		var size := 8.5 - k * 0.075 if k > 0 else 7.0
		for row in range(-int(size), int(size) + 1):
			var half := sqrt(size * size - row * row)
			crawler.draw_rect(Rect2((at + Vector2(-half, row)).floor(), Vector2(half * 2.0, 1)), shade)
		for side: float in [-1.0, 1.0] if k % 4 == 1 else []:
			var kick := sin(world.ticks * 0.13 - k * 0.3) * 4.0
			crawler.draw_line(at, at + Vector2(kick, side * (size + 8.0)), shade, 1.0)

# Dark rock, grass and hanging roots right up against the screen. They keep to
# the very top and bottom, so they never hide anything that matters.
func draw_front() -> void:
	var slide := -sway * 0.9
	var from: float = world.room.x * 470.0
	var left: int = world.view.x
	for x in range(left - 2, left + world.SCREEN.x + 2):
		var at := x + left * 0.5 - slide.x + from
		var low := 4.2 + sin(at * 0.021) * 3.2 + sin(at * 0.067 + 1.0) * 1.8 + sin(at * 0.31) * 0.6
		var high := 2.5 + sin(at * 0.017 + 2.0) * 3.4 + sin(at * 0.083) * 1.5 + sin(at * 0.37) * 0.6
		low = minf(low, 7.5)
		if not way_out(x, world.H - 1):
			front.draw_rect(Rect2(x, roundf(world.H - low - slide.y * 0.3), 1, 20), Biome.FRONT)
		if high > 0.0 and not way_out(x, 0):
			front.draw_rect(Rect2(x, -4, 1, roundf(high + 4.0)), Biome.FRONT)
	# Heavy roots hanging down close to the glass, soft at the edges.
	for k in 2:
		var place := fposmod(sin(world.room.x * 91.7 + world.room.y * 37.1 + k * 53.3) * 4375.0, 1.0)
		var x := 20.0 + k * 108.0 + place * 70.0 + slide.x
		for strand in 7:
			var at_x := x + strand * 4.0 - 12.0
			var long := 9.0 + fposmod(k * 5.3 + strand * 7.9, 17.0) - absf(strand - 3.0) * 2.0
			var wind := sin(world.ticks * 0.014 + k + strand * 0.4)
			for y in range(0, int(long) + 1):
				var thick := 3.0 if y < long * 0.45 else 2.0 if y < long * 0.8 else 1.0
				var spot := Vector2(roundf(at_x + wind * y * 0.09 + sin(y * 0.3 + strand) * 1.2), y)
				if way_out(int(spot.x), 0) or way_out(int(spot.x) - 12, 0) or way_out(int(spot.x) + 12, 0):
					continue
				front.draw_rect(Rect2(spot - Vector2(1, 0), Vector2(thick + 2, 1)), Color(Biome.FRONT, 0.35))
				front.draw_rect(Rect2(spot, Vector2(thick, 1)), Color(Biome.FRONT, 0.92))
	for k in 26:
		var at := k * 80.7 - floorf(from / 1.0)
		var x := fposmod(at + slide.x - left * 1.5, 2100.0) - 20.0 + left
		if x > left + world.SCREEN.x + 10.0 or way_out(int(x), world.H - 1):
			continue
		var wind := sin(world.ticks * 0.06 + k) * 1.2 - 6.0 * gust(x)
		for blade in 5:
			var tall := 4.0 + fposmod(k * 3.7 + blade * 4.1, 7.0)
			var root := Vector2(x + blade * 2 - 5, world.H + 1)
			var tip := root + Vector2((blade - 2) * 2.2 + wind, -tall - 4.0)
			front.draw_line(root, tip, Biome.FRONT, 1.0)

# Where nothing dark may cover the screen: ways out, and round a stuck portal.
func way_out(x: int, y: int) -> bool:
	for beam: Dictionary in world.here.get("beams", []):
		if y < 90 and absi(x - beam.lens.x) < 14:
			return true
	if world.placed and world.placed_room == world.room and Vector2(x, y).distance_to(world.placed_at) < 17.0:
		return true
	return world.in_veil(clampi(x, 0, world.W - 1), y)
