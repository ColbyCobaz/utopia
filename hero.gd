# How you look: a wanderer in a worn red cloak with a trailing scarf. He's
# repainted pixel by pixel every frame, along with which way each pixel faces,
# so art/hero.gdshader can light him with the sun, lanterns and portals.
# None of this changes how you move: your real shape is still an 8 x 14 box.
extends Node2D

const SIZE := 64
const MIDDLE := Vector2i(28, 25)   # where the top left of your box is in the picture

# Try changing these!
const HOOD := Color("b23c44")
const CLOAK := Color("ae3c46")
const DUSTY := Color("8c4a48")     # the bottom of the cloak
const FACE := Color("1c1020")
const EYES := Color("ffe9c4")
const SCARF := Color("f0b850")
const BRASS := Color("d8a65c")
const LEGS := Color("3c2832")
const WRAPS := Color("d0b48c")     # cloth round your feet
const HANDS := Color("f0d6b4")     # when they aren't using a portal
const HAND_GLOW := 0.18            # how bright they glow while using one (0 = none)
const SCARF_LENGTH := 8            # joints in each tail of the scarf

# Head and shoulders facing right: Hood, Edge of the hood, Face, Scarf.
# The first row is 3 pixels above your box, the first column 2 to the left.
const HEAD: Array[String] = [
	"...HHH......",
	"..HHHHHH....",
	".HHHHHHHE...",
	".HHHHHHHHE..",
	".HHHHEFFFE..",
	".HHHEFFFFE..",
	".HHHEFFFFE..",
	"..HHHEFFE...",
	"..SSSSSSSS..",
	"......SSS..."]

var world
var scenery
var paint: Image
var facing: Image            # red, green: which way it faces; blue: glows by itself
var paint_picture: ImageTexture
var facing_picture: ImageTexture
var body: Sprite2D
var skin: ShaderMaterial
var halos: Node2D
var tails: Array[PackedVector2Array] = [PackedVector2Array(), PackedVector2Array()]
var tails_before: Array[PackedVector2Array] = [PackedVector2Array(), PackedVector2Array()]
var was_at := Vector2.ZERO
var time := 0.0
var clock := 0.0
var stride := 0.0
var speed := Vector2.ZERO    # smoothed, for cloth and leaning
var squash := 0.0
var spin := 0.0
var side := 1                # which way you look
var shade := 1.0             # 0.55 in a cave, 1 outside
var air_time := 0

func _init(the_world, the_scenery) -> void:
	world = the_world
	scenery = the_scenery

func _ready() -> void:
	paint = Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	facing = Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	paint_picture = ImageTexture.create_from_image(paint)
	facing_picture = ImageTexture.create_from_image(facing)
	draw.connect(draw_shadow)
	body = Sprite2D.new()
	body.texture = paint_picture
	body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	skin = scenery.shader("hero")
	skin.set_shader_parameter("facing", facing_picture)
	skin.set_shader_parameter("cells", scenery.cell_picture)
	body.material = skin
	scenery.lit_things.append(skin)
	add_child(body)
	halos = Node2D.new()
	halos.material = CanvasItemMaterial.new()
	halos.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	halos.draw.connect(draw_halos)
	add_child(halos)

func _process(dt: float) -> void:
	visible = world.death == null or world.death.body_showing()
	if world.untouchable > 0.0 and world.death == null and (world.ticks / 4) % 2 == 0:
		visible = false   # flickering: nothing can touch you
	if world.title != null or world.passing != null or world.rings.going():
		visible = false
	clock = minf(clock + dt * 60.0, 4.0)
	while clock >= 1.0:
		clock -= 1.0
		tick()
	repaint()
	if world.death != null:   # it takes you apart, pixel by pixel
		world.death.picture = paint
		world.death.corner = MIDDLE
	if world.rings.going():
		world.rings.me.picture = paint
		world.rings.me.corner = MIDDLE
	if world.here.get("boss") != null and world.here.boss.trial.me != null:   # the echo looks just like you
		world.here.boss.trial.me.picture = paint
		world.here.boss.trial.me.corner = MIDDLE
	if world.passing != null:
		world.passing.picture = paint
		world.passing.corner = MIDDLE
	if world.swallowed != null and world.swallowed.picture == null:
		world.swallowed.picture = paint.duplicate()
		world.swallowed.corner = MIDDLE
	# Falling in at the start, you're turned over and drawn away from where you really are.
	z_index = -13 if world.intro != null and world.intro.behind_sand() else 0   # under the sand
	spin = world.intro.spin if world.intro != null else 0.0
	if world.ride != null:
		spin = world.ride.time * 16.0 * (1.0 if world.vel.x >= 0.0 else -1.0)
	body.rotation = spin
	body.position = Vector2(world.pos - MIDDLE) + Vector2(SIZE, SIZE) / 2.0
	if world.intro != null:
		body.position.y += world.intro.lift
	skin.set_shader_parameter("corner", Vector2(world.pos - MIDDLE))
	skin.set_shader_parameter("size", Vector2(world.W, world.H))
	skin.set_shader_parameter("flash", 1.0 if world.death != null and world.death.flashing() else 0.0)
	skin.set_shader_parameter("shade", shade)
	halos.queue_redraw()
	queue_redraw()

# --- Movement of cloth and body ---
func tick() -> void:
	time += 1.0
	var at := Vector2(world.pos)
	speed = speed.lerp(world.vel, 0.2)
	if not world.on_ground():
		air_time += 1
	else:
		if air_time > 14:
			squash = 1.0
		air_time = 0
	squash = move_toward(squash, 0.0, 0.14)
	stride += absf(world.vel.x) / 60.0 * 0.23
	var look: float = world.aim_point().x - world.mouth().x
	if absf(look) > 2.0:
		side = 1 if look > 0.0 else -1
	shade = move_toward(shade, 0.55 if scenery.in_cave(at + Vector2(4, 7)) else 1.0, 0.04)
	var jumped := at.distance_to(was_at) > 40.0
	for k in 2:
		blow(k, at - was_at if jumped else Vector2.ZERO)
	was_at = at

func neck() -> Vector2:
	return Vector2(world.pos) + turned(Vector2(3.5 - side * 3.0, 5.0 + roundf(squash)), spin)

# The same spot on you after turning you over around your middle.
func turned(spot: Vector2, by: float) -> Vector2:
	return (spot - Vector2(4, 7)).rotated(by) + Vector2(4, 7) if by != 0.0 else spot

# Each tail is a string of points that keep their distance from one another.
func blow(k: int, moved: Vector2) -> void:
	var points := tails[k]
	var before := tails_before[k]
	if points.is_empty():
		for n in SCARF_LENGTH:
			points.append(neck() + Vector2(-side * n, n * 1.4))
			before.append(points[n])
	var wet: bool = world.material(world.mouth()) == world.WATER
	var blow: float = scenery.gust(world.pos.x) * (0.25 if shade < 0.9 else 1.0)
	var wind := Vector2(-0.02 * side - 0.13 * blow, 0.0)
	wind.x += sin(time * 0.05 + k) * 0.02
	wind.y = sin(time * (0.21 + 0.2 * blow) + k * 2.0) * (0.035 + 0.05 * blow) - 0.03 * blow
	if world.intro != null and world.intro.falling():
		wind.y -= 0.34   # the air rushing past
	points[0] = neck() + Vector2(0, k)
	before[0] = points[0]
	for n in range(1, SCARF_LENGTH):
		points[n] += moved
		before[n] += moved
		var going := (points[n] - before[n]) * (0.80 if wet else 0.90)
		before[n] = points[n]
		points[n] += going + wind + Vector2(0, -0.01 if wet else 0.07 + 0.02 * k)
	var link := 1.9 - 0.4 * k
	for again in 3:
		for n in range(1, SCARF_LENGTH):
			var gap := points[n] - points[n - 1]
			points[n] = points[n - 1] + gap.limit_length(link)
			# Cloth lies on stone instead of sinking in.
			if world.is_hard(world.material(points[n])):
				var top := points[n]
				for up in 4:
					top.y -= 1.0
					if not world.is_hard(world.material(top)):
						points[n] = top
						break
	tails[k] = points
	tails_before[k] = before

# --- Painting ---
func put(x: int, y: int, color: Color, normal: Vector2, own_light := 0.0) -> void:
	x += MIDDLE.x
	y += MIDDLE.y
	if x < 1 or y < 1 or x >= SIZE - 1 or y >= SIZE - 1:
		return
	normal = normal.limit_length(1.0)
	paint.set_pixel(x, y, color)
	facing.set_pixel(x, y, Color(normal.x * 0.5 + 0.5, normal.y * 0.5 + 0.5, own_light, 1.0))

func repaint() -> void:
	paint.fill(Color(0, 0, 0, 0))
	facing.fill(Color(0.5, 0.5, 0, 1))
	var ground: bool = world.on_ground()
	var running: bool = ground and absf(world.vel.x) > 8.0
	var bob := roundi(squash * 1.4)
	if running:
		bob += int(absf(sin(stride)) < 0.45)
	elif ground:
		bob += int(sin(time * 0.045) > 0.55)   # breathing
	paint_tail(1)
	paint_legs(running, ground)
	paint_cloak(bob, running, ground)
	paint_tail(0)   # behind your head, so the wind never blows it over your face
	paint_head(bob)
	paint_hand(world.in_hand, world.IN_COLOR.lightened(0.2), world.in_glow)
	paint_hand(world.out_hand, world.OUT_COLOR, world.out_glow)
	paint_picture.update(paint)
	facing_picture.update(facing)

func paint_tail(k: int) -> void:
	var points := tails[k]
	for n in range(1, points.size()):
		var from := turned(points[n - 1] - Vector2(world.pos), -spin)
		var to := turned(points[n] - Vector2(world.pos), -spin)
		var across := (to - from).orthogonal().normalized()
		if across.y > 0.0:
			across = -across
		var fold := sin(n * 1.3 + time * 0.08) * 0.5
		var color := SCARF.darkened(0.04 + 0.26 * k + 0.018 * n)
		for step in 3:
			var at := from.lerp(to, step / 3.0)
			put(floori(at.x), floori(at.y), color, across + Vector2(fold, 0))
			if n < SCARF_LENGTH - 2 - k:
				put(floori(at.x), floori(at.y) + 1, color.darkened(0.22), Vector2(fold, 0.6))

func paint_legs(running: bool, ground: bool) -> void:
	for leg in 2:
		var hip := Vector2(2.5 + leg * 3.0, 10.0)
		var foot := Vector2(hip.x, 13.0)
		if running:
			var turn: float = stride + leg * PI
			foot = Vector2(4.0 + sin(turn) * 3.6 * signf(world.vel.x), 13.0 - maxf(cos(turn), 0.0) * 2.6)
		elif not ground:
			# Knees up on the way up, reaching down on the way down.
			var rise := clampf(-speed.y / 160.0, -1.0, 1.0)
			foot = Vector2(hip.x - signf(speed.x) * (1.0 + leg), 12.0 - leg + (0.0 if rise > 0.0 else 1.0))
		var far := 0.30 if leg == (0 if side > 0 else 1) else 0.0
		for k in 5:
			var at := hip.lerp(foot, k / 4.0).round()
			var color := (WRAPS if k >= 3 else LEGS).darkened(far)
			put(int(at.x), int(at.y), color, Vector2(-0.5, 0.1))
			put(int(at.x) + 1, int(at.y), color, Vector2(0.6, 0.1))
		var toe := int(signf(world.vel.x)) if running else side
		put(roundi(foot.x) + (2 if toe > 0 else -1), roundi(foot.y), WRAPS.darkened(far + 0.15), Vector2(toe * 0.5, -0.4))

func paint_cloak(bob: int, running: bool, ground: bool) -> void:
	var flare := clampf(speed.y / 200.0, -0.6, 1.0) if not ground else 0.0
	var drift := clampf(-speed.x / 90.0, -1.6, 1.6)
	var full := ceili(3.0 * world.tank / world.TANK_MAX)
	for x in range(-7, 15):
		for y in range(5, 14):
			var down := (y - 5) / 7.0
			var center := 3.5 + drift * down * down * 2.0
			var half := 3.3 + down * (1.5 + maxf(flare, 0.0) * 1.6) + squash * down
			var off := (x - center) / half
			if absf(off) > 1.0:
				continue
			# The hem is torn, and it ripples.
			var wave := sin(x * 1.1 + time * (0.30 if running else 0.07)) * (0.9 if running or not ground else 0.4)
			var hem := 11.0 - flare * 1.6 + wave * down + (1.0 if posmod(x - roundi(center), 3) == 1 else 0.0)
			if y > hem:
				continue
			var fold := sin((x - center) * 1.9 + down * 1.4 + wave * 0.5)
			var color := CLOAK.lerp(DUSTY, smoothstep(0.35, 1.0, down) * 0.75)
			color = color.darkened(maxf(-fold, 0.0) * 0.30 * down)
			if y + 1 > hem:
				color = color.lerp(BRASS, 0.45) if posmod(x, 2) == 0 else color.darkened(0.2)
			put(x, y + mini(bob, 1), color, Vector2(off * 0.85 + fold * 0.3, -0.15 + down * 0.3))
	# Your pocket dimension, in a brass clasp: you can see what's inside.
	var kind: int = world.SAND
	for other: int in world.LOOSE:
		if world.carried(other) * 2 > world.tank:
			kind = other
	var rim := BRASS
	var lit := 0.0
	if world.firing:
		rim = world.OUT_COLOR
		lit = 0.85
	elif world.in_open > 0.0:
		rim = world.IN_COLOR.lightened(0.2)
		lit = 0.85
	var left := 3 if side > 0 else 2
	for y in 5:
		for x in 4:
			var corner := (x == 0 or x == 3) and (y == 0 or y == 4)
			if corner:
				continue
			var at := Vector2i(left - 1 + x, 6 + y + mini(bob, 1))
			if x == 0 or x == 3 or y == 0 or y == 4:
				put(at.x, at.y, rim.darkened(0.0 if y < 3 else 0.25), Vector2(x - 2, y - 2) * 0.5, lit)
			elif 4 - y <= full:
				var glint := 0.12 * sin(time * 0.1 + x * 2.0 + y)
				put(at.x, at.y, world.COLORS[kind].lightened(maxf(glint, 0.0)), Vector2(0, -0.3), 0.55)
			else:
				put(at.x, at.y, world.VOID_COLOR.lightened(0.06 + 0.06 * sin(time * 0.06 + x + y)), Vector2.ZERO, 0.6)

func paint_head(bob: int) -> void:
	var look: Vector2 = world.aim_point() - world.mouth()
	var tilt := clampi(roundi(look.normalized().y * 1.3), -1, 1)
	for row in HEAD.size():
		for column in 12:
			var part := HEAD[row][column]
			if part == ".":
				continue
			var x := column - 2 if side > 0 else 9 - column
			var y := row - 3 + bob
			var round_off := Vector2((column - 4.5) / 4.5 * side, (row - 3.5) / 4.5)
			match part:
				"H":
					# Stitching down the hood, and a shadow behind the neck.
					var color := HOOD.darkened(0.14 if column == 4 and row < 4 else 0.0)
					put(x, y, color.darkened(0.16 if row > 5 else 0.0), round_off)
				"E": put(x, y, HOOD.lerp(BRASS, 0.55), round_off * 1.2)
				"F": put(x, y, FACE.lightened(0.05 if row < 5 else 0.0), Vector2(side * 0.3, 0.6))
				"S":
					var fold := sin(column * 1.7 + row * 2.0)
					put(x, y, SCARF.darkened(0.18 if fold < 0.0 else 0.0), Vector2(round_off.x, -0.5 if row == 8 else 0.5))
	# Two lit eyes that follow your aim and blink now and then.
	var blink: bool = fmod(time, 230.0) < 6.0 or (world.intro != null and world.intro.eyes_shut())
	for column in [5, 7]:
		var x: int = column - 2 if side > 0 else 9 - column
		var y := 2 + bob + tilt
		if not blink:
			put(x, clampi(y, 1 + bob, 3 + bob), EYES, Vector2.ZERO, 1.0)
			if tilt == 0:
				put(x, y - 1, EYES.darkened(0.25), Vector2.ZERO, 0.9)
		else:
			put(x, 2 + bob, EYES.darkened(0.6), Vector2.ZERO, 0.6)

# A small mitten: lit like cloth at rest, shining while its portal is open.
func paint_hand(hand: Vector2, color: Color, glow: float) -> void:
	var corner := Vector2i((Vector2(4, 7) + hand - Vector2(1.5, 1.5)).round())
	var tone := HANDS.lerp(color, glow)
	for y in 3:
		for x in 3:
			if (x == 0 or x == 2) and y == 2 and x == (0 if hand.x > 0.0 else 2):
				continue
			var way := Vector2(x - 1, y - 1)
			var part := tone.darkened(0.12 * y)
			if glow > 0.3 and x == 1 and y == 1:
				part = color.lightened(0.6)
			put(corner.x + x, corner.y + y, part, way * 0.8, glow * 0.9)

func draw_halos() -> void:
	if world.death != null:
		return
	var breath := 0.85 + 0.15 * sin(time * 0.2)
	for hand: Array in [[world.in_hand, world.IN_COLOR, world.in_glow], [world.out_hand, world.OUT_COLOR, world.out_glow]]:
		if hand[2] > 0.0:
			var at: Vector2 = (world.mouth() + hand[0]).round()
			halos.draw_texture_rect(scenery.halo, Rect2(at - Vector2(9, 9), Vector2(18, 18)), false,
				Color(hand[1], HAND_GLOW * hand[2] * breath))

# A soft shadow on whatever is under you, smaller and fainter the higher you are.
# It leans left, because the sun is on the right.
func draw_shadow() -> void:
	if world.intro != null and world.intro.falling():
		return
	for x in range(-8, 11):
		var column: int = world.pos.x + x
		if column < 0 or column >= world.W:
			continue
		for drop in 30:
			var y: int = world.pos.y + 12 + drop
			if y >= world.H:
				break
			var under: int = world.cells[y * world.W + column]
			if under == world.EMPTY or world.is_fluid(under) or under == world.VINE:
				continue
			if drop > 0:
				var high := maxf(drop - 2.0, 0.0)
				var gap := absf(x - 3.0 + high * 0.35) / (6.5 - high * 0.12)
				var dark := clampf(1.0 - gap * gap, 0.0, 1.0) * (1.0 - high / 28.0) * 0.62
				for deep in 3:
					draw_rect(Rect2(column, y + deep, 1, 1), Color(0.08, 0.03, 0.08, dark * (1.0 - deep * 0.3)))
			break
