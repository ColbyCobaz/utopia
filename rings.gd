# The stone rings. The mages walked the kingdom through these, and they still know each
# other. Come close to one and it wakes up: that's where you come back to when you die.
# Press down in front of one that's awake, and you can go to any other you've woken.
# A ring wants something for it, though: it drinks your pocket empty first.
extends RefCounted

const Passing := preload("res://passing.gd")
const Look := preload("res://look.gd")

# When each part starts, in ticks (60 = one second). Try changing these!
const DRINK := 8          # it opens, and what you carry runs into it
const GO_IN := 40         # then you
const DARK := 62
const THERE := 82         # you're somewhere else now
const LIGHT := 90
const COME_OUT := 100
const DONE := 118

const MIDDLE := 19        # how high the middle of a ring is above the floor
const INSIDE := 10.0      # how big the hole is
const OUTSIDE := 14.0

var world
var choosing := false
var at := Vector2i.ZERO   # the one that's picked
var goal := Vector2i.ZERO
var time := -1            # -1 = you aren't going anywhere
var down_was := true
var click_was := true
var way_was := 0.0
var mouse_was := Vector2.ZERO
var bits: Array[Dictionary] = []   # what was in your pocket
var me: Passing           # knows how to draw you, turned and shrunk
var built := {}           # room: what its ring looks like (each one has fallen apart in its own way)

func _init(the_world) -> void:
	world = the_world

func busy() -> bool:
	return choosing or time >= 0

func going() -> bool:
	return time >= 0

# --- Choosing ---
# All the rings you've woken, from west to east.
func known() -> Array:
	var all: Array = world.woken.keys().filter(func(room: Vector2i) -> bool: return world.map.rest(room) != Vector2i.ZERO)
	all.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return where(a).x < where(b).x)
	return all

func where(room: Vector2i) -> Vector2:
	return world.atlas.on_paper(room, Vector2(world.map.rest(room)))

func can_go() -> bool:
	return world.at_rest and world.on_ground() and known().size() > 1 and world.ride == null and world.passing == null

# Every tick while you play: are you asking for it?
func listen() -> void:
	var down: bool = world.controls.down()
	if down and not down_was and can_go() and not world.map_open:
		choosing = true
		world.map_open = true
		world.atlas.open_up()
		var all := known()
		at = all[(all.find(world.room) + 1) % all.size()]
		click_was = true
		way_was = world.controls.walk()
		mouse_was = pointer()
	down_was = down

func pointer() -> Vector2:
	return world.aim_point() - Vector2(world.view)

func cancel() -> void:
	choosing = false
	world.map_open = false
	quiet()

# What you were holding isn't for the game.
func quiet() -> void:
	down_was = true
	world.map_key_held = true
	world.map_click = true
	world.jump_was_held = true
	world.hands_off = true

func choose() -> void:
	var all := known()
	var way: float = signf(world.controls.walk())
	if way != 0.0 and way != way_was:
		at = all[posmod(all.find(at) + int(way), all.size())]
	way_was = way
	# Or point at it.
	var over := false
	if pointer().distance_to(mouse_was) > 1.0 or world.controls.suck():
		for room: Vector2i in all:
			if where(room).distance_to(pointer() + Vector2(0, 2)) < 9.0:
				at = room
				over = true
		if not world.controls.suck():
			mouse_was = pointer()
	var press: bool = world.controls.held(KEY_SPACE) or world.controls.held(KEY_ENTER) or world.controls.down_on(world.Controls.JUMP) or (world.controls.suck() and over)
	var down: bool = world.controls.down()
	var back: bool = (down and not down_was) or world.controls.open_map() or world.controls.recall()
	if press and not click_was:
		if at == world.room:
			cancel()
		else:
			leave()
	elif back and not click_was:
		cancel()
	click_was = press or world.controls.open_map() or world.controls.recall()
	down_was = down

# --- Going ---
func leave() -> void:
	choosing = false
	world.map_open = false
	goal = at
	time = 0
	world.traveled_once = true
	world.stir = 0.0
	world.vel = Vector2.ZERO
	world.in_open = 0.0
	if not world.placed:
		world.out_open = 0.0
	world.catching = false
	world.firing = false
	world.flowing = false
	me = Passing.new(world, world.mouth(), world.pos, Vector2.ZERO)
	# A handful of whatever you've got, as much of each kind as there is.
	bits.clear()
	var total: int = world.tank
	for kind: int in world.LOOSE:
		var some := ceili(90.0 * world.carried(kind) / maxf(world.TANK_MAX, 1.0)) if total > 0 else 0
		for k in some:
			bits.append({"color": world.FLYING[kind], "late": randf(), "turn": randf() * TAU, "far": randf_range(12.0, 34.0)})
	world.empty_pocket()

func update(_dt: float) -> void:
	world.shake = maxi(world.shake - 1, 0)
	if choosing:
		choose()
	else:
		time += 1
		if time == DRINK or time == GO_IN:
			world.shake = 4
		elif time == THERE:
			world.arrive_at_ring(goal)
			me.time = 0
		elif time == COME_OUT:
			world.shake = 6
			world.burst_of(middle(), world.OUT_COLOR)
		elif time >= DONE:
			time = -1
			quiet()
	world.move_feathers(_dt)
	world.camera.update()
	world.queue_redraw()

func middle() -> Vector2:
	return Vector2(world.map.rest(world.room)) - Vector2(0, MIDDLE)

# --- How it looks ---
# How wide open it is: only while somebody goes through. The rest of the time it's a dead ring.
func wide() -> float:
	if not going():
		return 0.0
	return smoothstep(0, DRINK + 10, time) if time < THERE else 1.0 - smoothstep(COME_OUT, DONE, time)

# Wedges of stone on two steps. Nobody has looked after them for a very long time: some of the
# wedges lie on the ground, the rest have slipped, and things grow on it. It's only painted once.
func paint(room: Vector2i) -> Dictionary:
	var dice := RandomNumberGenerator.new()
	dice.seed = room.x * 131 + room.y * 17 + 4
	var moss: Array = world.scenery.Biome.MOSSES.get(room, world.scenery.Biome.MOSS)
	var img := Image.create(45, 42, false, Image.FORMAT_RGBA8)
	var center := Vector2(22, 42 - MIDDLE)
	var first := dice.randi_range(8, 11)      # the top, a bit to one side
	var fallen: Array[Dictionary] = []
	for n in 14:
		var down := n >= first and n < first + 2
		var slip := Vector2(dice.randi_range(-1, 1), dice.randi_range(0, 1)) if dice.randf() < 0.45 and not down else Vector2.ZERO
		var tone := Color("91857c") if n % 2 else Color("7f7370")
		tone = tone.lightened(dice.randf_range(-0.05, 0.07))
		var split := dice.randf_range(0.3, 0.7) if dice.randf() < 0.5 else -1.0
		var dots: Array = []
		for y in 42:
			for x in 45:
				var off := Vector2(x, y) - center
				var far := off.length()
				var turn := fposmod(off.angle() / TAU * 14.0 + 0.5, 14.0)
				if far < INSIDE or far > OUTSIDE + 0.4 or int(turn) != n:
					continue
				if far > OUTSIDE - 1.2 and dice.randf() < 0.24 or far < INSIDE + 0.8 and dice.randf() < 0.12:
					continue   # chipped
				var part := fposmod(turn, 1.0)
				var color := tone.lightened(0.20 * maxf(off.normalized().dot(Vector2(0.5, -0.86)), 0.0)).darkened(0.32 * maxf(off.normalized().dot(Vector2(-0.5, 0.86)), 0.0))
				color = color.darkened(dice.randf_range(0.0, 0.10))
				if part < 0.12 or split > 0.0 and absf(part - split - 0.04 * (far - INSIDE)) < 0.07:
					color = color.darkened(0.5)
				elif far < INSIDE + 1.0:
					color = color.darkened(0.35)
				elif off.y < 0.0 and far > OUTSIDE - 1.6 and dice.randf() < 0.55:
					color = moss[dice.randi_range(1, 2)].darkened(0.15)
				dots.append([Vector2(x, y) - Vector2(22, 42) + slip, color])
		if down:
			# It dropped to one side, and lies there.
			var low := -99.0
			var middle := 0.0
			for dot: Array in dots:
				low = maxf(low, dot[0].y)
				middle += dot[0].x / dots.size()
			var k := n - first
			var lies: float = [-15.0, 14.0, -21.0][k] + dice.randi_range(-2, 2)
			fallen.append({"dots": dots, "drop": Vector2(roundf(lies - middle), -1.0 - low), "late": k * 0.18})
		else:
			for dot: Array in dots:
				var at := Vector2i(dot[0] + Vector2(22, 42))
				if Rect2i(0, 0, 45, 42).has_point(at):
					img.set_pixelv(at, dot[1])
	# Two steps, with the corners knocked off.
	img.fill_rect(Rect2i(12, 37, 21, 3), Color("7c706c"))
	img.fill_rect(Rect2i(12, 37, 21, 1), Color("ac9c8c"))
	img.fill_rect(Rect2i(7, 40, 31, 2), Color("6e6260"))
	img.fill_rect(Rect2i(7, 40, 31, 1), Color("9c8c7e"))
	for k in 9:
		var x := dice.randi_range(7, 37)
		img.fill_rect(Rect2i(x, 40, dice.randi_range(1, 3), 1), moss[1] if k % 3 else Color("3a3338"))
	img.fill_rect(Rect2i(12 if first > 9 else 29, 37, 4, 2), Color(0, 0, 0, 0))
	img.fill_rect(Rect2i(dice.randi_range(16, 26), 37, 1, 5), Color("3a3338"))
	# Roots hanging from what's left of the top.
	for k in 3:
		var x := (12 + k * 3 if first > 9 else 30 - k * 3)
		var from := 8
		while from < 30 and img.get_pixel(x, from).a < 0.5:
			from += 1
		for y in dice.randi_range(4, 11):
			var at := Vector2i(x + (1 if (y / 3 + k) % 2 else 0), from + y)
			if at.y < 38:
				img.set_pixelv(at, moss[1 if y % 3 else 2].darkened(0.1))
	return {"stone": ImageTexture.create_from_image(img), "fallen": fallen}

func draw(pen: Node2D, foot: Vector2i, bright: float) -> void:
	if not built.has(world.room):
		built[world.room] = paint(world.room)
	var ring: Dictionary = built[world.room]
	var awake: bool = world.woken.has(world.room)
	var home: bool = world.rest == world.room
	var center := Vector2(foot) - Vector2(0, MIDDLE)
	var flare := maxf(1.0 - world.rest_time / 40.0, 0.0) if home else 0.0
	var open := wide()
	var shade := Color(bright, bright, bright)
	if open > 0.0:
		film(pen, center, open)
	pen.draw_texture(ring.stone, Vector2(foot) - Vector2(22, 42), shade)
	# When it opens, the stones that fell off remember where they belong.
	for piece: Dictionary in ring.fallen:
		var up := smoothstep(piece.late, piece.late + 0.6, open)
		var lift: Vector2 = piece.drop * (1.0 - up) + Vector2(0, -7.0 * sin(up * PI))
		for dot: Array in piece.dots:
			pen.draw_rect(Rect2(Vector2(foot) + dot[0] + lift.round(), Vector2.ONE), dot[1] * shade)
	# Signs cut into it. Most of them are worn away. They're warm on the one you come back to.
	for k: int in [0, 1, 5, 6]:
		var spot := center + Vector2.from_angle(PI + (k + 0.5) * PI / 7.0 + (0.0 if k > 3 else -0.25)) * 12.0
		var color := Color("352c34")
		if awake:
			color = Color("6a568c").lightened(0.5 * open)
		if home:
			color = Color("d09a4a").lightened(0.5 * flare + 0.1 * sin(world.ticks * 0.06 + k))
		pen.draw_rect(Rect2(spot.floor(), Vector2(1, 2) if k % 2 else Vector2(2, 1)), color)
	# A bowl on a post on each side, one of them broken short. A small fire burns in them at
	# the one you come back to.
	for side: int in [-1, 1]:
		var x := foot.x + side * 25
		var high := 6 if side < 0 else 4
		pen.draw_rect(Rect2(x - 1, foot.y - high, 3, high), Color("524a4c") * shade)
		pen.draw_rect(Rect2(x - 2 - int(side < 0), foot.y - high - 2, 6 if side < 0 else 5, 2), Color("776a66") * shade)
		if not home:
			continue
		var tall := (5.0 if side < 0 else 3.5) + 6.0 * flare
		for dx in range(-2, 3):
			var reach := (1.0 - absf(dx) / 3.0) * (tall + 1.6 * sin(world.ticks * 0.25 + dx * 1.7 + side) + sin(world.ticks * 0.41 - dx))
			for k in int(maxf(reach, 1.0)):
				var heat := (1.0 - k / maxf(reach, 1.0)) * (1.0 - absf(dx) / 4.0)
				pen.draw_rect(Rect2(x + dx, foot.y - high - 3 - k, 1, 1), Color("fff0b8") if heat > 0.62 else Color("ffb648") if heat > 0.3 else Color("f0702c"))

# What's in the hole while it's open: violet going in, and the other color coming out.
func film(pen: Node2D, center: Vector2, open: float) -> void:
	var hue: Color = world.OUT_COLOR if time >= THERE else world.IN_COLOR
	var reach := INSIDE * open
	for y in range(-int(INSIDE), int(INSIDE) + 1):
		for x in range(-int(INSIDE), int(INSIDE) + 1):
			var off := Vector2(x, y)
			var far := off.length()
			if far > reach:
				continue
			var band := sin(off.angle() * 2.0 + far * 0.75 - time * 0.195)
			var much := floorf(clampf(0.40 + 0.40 * band + 0.05 * far, 0.0, 1.0) * 6.0) / 6.0
			var color := Color("140a26").lerp(hue, much)
			if far > reach - 1.2:
				color = color.lerp(hue.lightened(0.5), 0.7)
			color.a = 0.94
			pen.draw_rect(Rect2((center + off).floor(), Vector2.ONE), color)

# On top of everything: your pocket running out, you, and the dark in between.
func draw_going() -> void:
	var pen: CanvasItem = world.pen
	var center := middle()
	var you: Vector2 = world.mouth()
	if time < THERE:
		for bit in bits:
			var own := clampf((time - DRINK - bit.late * 22.0) / 16.0, 0.0, 1.0)
			if own <= 0.0 or own >= 1.0:
				continue
			for tail in 2:
				var t := maxf(own - tail * 0.07, 0.0)
				var round_it: Vector2 = Vector2.from_angle(bit.turn + t * 5.0) * bit.far * sin(t * PI) * 0.8
				pen.draw_rect(Rect2((you.lerp(center, t) + round_it).floor(), Vector2.ONE), Color(bit.color, 1.0 - tail * 0.5))
	if time < GO_IN:
		me.draw_you(pen, you, 0.0, 1.0, 99.0, you, Color.WHITE)
	elif time < DARK:
		var t := float(time - GO_IN) / (DARK - GO_IN)
		me.draw_you(pen, you.lerp(center, sqrt(t)), t * t * 7.0, 1.0 - 0.9 * t, 99.0, you, Color.WHITE.lerp(world.IN_COLOR, t * 0.7))
	elif time >= COME_OUT:
		var t := float(time - COME_OUT) / (DONE - COME_OUT)
		var up := 1.0 - pow(1.0 - minf(t * 1.6, 1.0), 2.0)
		me.draw_you(pen, center.lerp(you, up), (1.0 - up) * -4.0, 0.2 + 0.8 * up, 99.0, you, world.OUT_COLOR.lerp(Color.WHITE, up))
	# It closes round the ring, and opens round the other one.
	var shut := 1.0 - smoothstep(GO_IN + 6, DARK + 8, time) if time < THERE else smoothstep(LIGHT, COME_OUT + 8, time)
	if shut >= 1.0:
		return
	var radius := 220.0 * shut * shut
	var hue: Color = world.IN_COLOR if time < THERE else world.OUT_COLOR
	var left: int = world.view.x - 4
	var right: int = world.view.x + world.SCREEN.x + 4
	var night := Color("0a0514")
	for y in range(world.view.y - 4, world.view.y + world.SCREEN.y + 4):
		var dy := absf(y - center.y)
		if dy >= radius:
			pen.draw_rect(Rect2(left, y, right - left, 1), night)
			continue
		var half := floorf(sqrt(radius * radius - dy * dy))
		if center.x - half > left:
			pen.draw_rect(Rect2(left, y, center.x - half - left, 1), night)
		if center.x + half < right:
			pen.draw_rect(Rect2(center.x + half, y, right - center.x - half, 1), night)
	if radius > 2.0:
		for k in int(radius * 4.0):
			var way := Vector2.from_angle(k * TAU / (radius * 4.0))
			pen.draw_rect(Rect2((center + way * (radius + sin(k * 0.7 + time * 0.4))).floor(), Vector2.ONE), hue.lightened(0.3))

# On the open map: every ring you've woken, the one you've picked, and the way between.
func draw_choice(pen: CanvasItem) -> void:
	var from := where(world.room) - Vector2(0, 2)
	var to := where(at) - Vector2(0, 2)
	if at != world.room:
		var bend := (from + to) / 2.0 - Vector2(0, 10.0 + from.distance_to(to) * 0.18)
		var many := maxi(int(from.distance_to(to) / 3.0), 6)
		for k in many:
			var t := (k + fposmod(world.ticks / 24.0, 1.0)) / many
			var spot := from.lerp(bend, t).lerp(bend.lerp(to, t), t)
			pen.draw_rect(Rect2(spot.floor(), Vector2.ONE), world.IN_COLOR.lightened(0.5).lerp(world.OUT_COLOR, t))
	for room: Vector2i in known():
		var spot := where(room) - Vector2(0, 2)
		var picked := room == at
		world.atlas.draw_ring(pen, spot, picked, room == world.rest)
		if picked:
			var beat := 6.0 + sin(world.ticks * 0.12)
			for k in 28:
				pen.draw_rect(Rect2((spot + Vector2(0.5, 0.5) + Vector2.from_angle(k * TAU / 28.0) * beat).floor(), Vector2.ONE), Look.INK)
