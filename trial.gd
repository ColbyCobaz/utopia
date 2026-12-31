# Two more things she does once the mask is off. Each has one good answer, and by now you
# know both. No words for them, only a soft light on the stone where a portal would help. If you
# keep missing it, a faint echo of whoever went before you does it once each time.
#
#   The wall: she stands up from the sand to the roof and comes at you, until your back is
#   to the stone. There's no way over her. But your cyan portal goes past her, and so do you.
#   She runs into the bank, and lies there stunned.
#
#   The knot: she winds herself round the hanging basin and grows a coat of living stone, the
#   same stone as the walls that heal (mend.gd), and she heals under it. A blast knocks a hole
#   in it that's gone again before you can blink. Only you get through, launched as the ball.
extends RefCounted

const Bird := preload("res://bird.gd")
const Passing := preload("res://passing.gd")

# Try changing these!
const AHEAD := 128.0         # how far from you the wall comes up
const WAIT := 0.9            # how long it stands there before it moves
const RISE := 0.45           # how long it takes to stand up
const SPEED: Array[float] = [62.0, 78.0]   # how fast it comes (you run at 90): at half health, nearly beaten
const WALL_STUN := true      # is she knocked out when she hits the stone?
const KNOT := Vector2(260, 68)   # the middle of the basin...
const ROUND := Vector2(34, 32)   # ...and how far round it she goes
const CRAWL := 95.0
const KNOT_TIME := 15.0      # how long you've got
const KNOT_HEALS := 1        # what she gets back if you leave her up there
const FIRST_SEED := 2.2
const COAT_TIME := 0.9       # how long the stone takes to cover her
const COAT_WAIT := 0.3       # a hole stays open this long...
const COAT_CLOSES := 0.35    # ...and then takes this long to close
const SEED_EVERY := 2.8

var boss
var world
var way := 1.0               # where the wall is going
var x := 0.0
var angle := 0.0
var there := false           # has she got to the basin yet?
var next_seed := 0.0
var shiver := 0.0
var coat := PackedFloat32Array()   # how much stone is on each piece of her, 0 to 1
var sore := PackedFloat32Array()   # seconds before it starts to grow back
var mended := 0              # how often a hole has closed (so ears.gd can tell)
var me: Passing              # knows how to draw you, for the echo
var turn := 0                # rifts, wall, knot, rifts, wall...

func _init(the_boss) -> void:
	boss = the_boss
	world = boss.world

func hurry() -> float:   # 0 at half health, 1 with one hit left
	return clampf((boss.worn_down() - 3.0) / 3.0, 0.0, 1.0)

# --- The wall ---
# Toward whichever bank you're closer to, from the other side of you.
func pick_side() -> void:
	way = 1.0 if world.pos.x + 4.0 > boss.MIDDLE else -1.0

func behind_you() -> float:
	return clampf(world.pos.x + 4.0 - way * AHEAD, boss.LEFT, boss.RIGHT)

func stand_up() -> void:
	world.wall_seen += 1
	x = boss.goal
	world.thump(12)
	boss.burst(x, 46)

func sweep(dt: float) -> void:
	var up := smoothstep(0.0, RISE, boss.time)
	if boss.time > WAIT:
		x += way * lerpf(SPEED[0], SPEED[1], hurry()) * minf((boss.time - WAIT) * 2.0, 1.0) * dt
		if world.ticks % 3 == 0:
			boss.burst(x + way * 6.0, 2)
	boss.goal = x
	boss.vel = Vector2(way * 60.0, 0)
	world.thump(1)
	# As long as she has to be: from the roof down into the sand.
	var at_x := clampi(int(x), 5, world.W - 6)
	var top: float = boss.ceiling(at_x) + 7.0
	var low: float = boss.top_of(x) + 14.0
	var gap: float = (low - top) / (boss.body.size() - 1)
	for k in boss.body.size():
		var y: float = top + k * gap + (1.0 - up) * (low - top + 20.0)
		boss.body[k] = Vector2(x + sin(boss.life * 5.0 - k * 0.55) * 5.0 * minf(k / 4.0, 1.0), y)
	if world.ticks % 4 == 0:
		boss.puff(Vector2(x + randf_range(-7, 7), top - 4.0), Vector2(randf_range(-12, 12), 30), 0.6)
	if x < 26.0 or x > world.W - 26.0:
		world.thump(16)
		if world.death == null:
			world.wall_known = true
		boss.drop_spikes(2)
		boss.knock_out()

# --- The knot ---
func climb_up() -> void:
	world.knot_seen += 1
	there = false
	next_seed = FIRST_SEED
	coat.clear()
	sore.clear()
	boss.burst(boss.goal, 40)
	world.thump(9)

func ring(a: float) -> Vector2:
	return KNOT + Vector2(cos(a), sin(a)) * ROUND

func knot(dt: float) -> void:
	boss.vel = Vector2.ZERO
	shiver = maxf(shiver - dt * 3.0, 0.0)
	if not there:
		angle = 0.0 if boss.goal > KNOT.x else PI
		boss.body[0] = boss.body[0].move_toward(ring(angle), 190.0 * dt)
		boss.time = 0.0
		if boss.body[0].distance_to(ring(angle)) < 2.0:
			there = true
			world.thump(8)
		return
	grow_coat(dt)
	angle -= CRAWL / ROUND.x * dt
	boss.body[0] = ring(angle)
	# She can feel it when you start to whirl, with somewhere to go.
	if world.stir > 0.0 and world.placed:
		shiver = minf(shiver + dt * 5.0, 1.0)
	if world.ticks % 6 == 0:
		boss.puff(boss.body[randi() % boss.body.size()], Vector2(randf_range(-10, 10), 25), 0.5)
	next_seed -= dt
	if next_seed <= 0.0 and boss.time < KNOT_TIME - 1.5:
		next_seed = SEED_EVERY
		boss.spit_one(1.0 if world.pos.x < KNOT.x else -1.0)
	if boss.time > KNOT_TIME:
		lose_coat()
		boss.heal(mini(boss.hits + KNOT_HEALS, boss.HALF))
		boss.let_go()

# How far along the healing is, from 0 to 1.
func done() -> float:
	return clampf(boss.time / KNOT_TIME, 0.0, 1.0) if there else 0.0

# A seed you caught only sparks off her up there.
func shrug_off() -> void:
	for bird: Bird in world.here.birds.duplicate():
		if bird.state == Bird.SHOT and boss.near(bird.pos) < Bird.SIZE + 1.0:
			world.here.birds.erase(bird)
			chip(bird.pos, 12.0)

# --- The stone ---
# It creeps up her from the tail.
func grow_coat(dt: float) -> void:
	if coat.size() != boss.body.size():
		coat.resize(boss.body.size())
		sore.resize(boss.body.size())
	var last := coat.size() - 1
	for k in coat.size():
		sore[k] = maxf(sore[k] - dt, 0.0)
		if sore[k] > 0.0 or boss.time < COAT_TIME * (1.0 - float(k) / last):
			continue
		var was := coat[k]
		coat[k] = minf(was + dt / COAT_CLOSES, 1.0)
		if was < 1.0 and randf() < 0.3:
			world.feathers.append({"at": boss.body[k] + Vector2.from_angle(randf() * TAU) * 9.0, "vel": Vector2(randf_range(-14, 14), randf_range(-30, 4)),
				"time": randf_range(0.2, 0.6), "color": VEIN.lightened(randf() * 0.5)})
		if coat[k] == 1.0 and was < 1.0 and k % 6 == 0:
			mended += 1

# Knocks a hole in it. It's a coat, not her: she doesn't feel a thing.
func chip(at: Vector2, reach: float) -> void:
	var near := 0
	for k in boss.body.size():
		if boss.body[k].distance_to(at) < boss.body[near].distance_to(at):
			near = k
	reach = maxf(reach, boss.body[near].distance_to(at) + 7.0)
	for k in coat.size():
		if boss.body[k].distance_to(at) < reach and coat[k] > 0.0:
			crumbs(boss.body[k], 9, 1.0)
			coat[k] = 0.0
			sore[k] = COAT_WAIT + randf() * 0.1
	world.thump(5)

func crumbs(at: Vector2, count: int, power: float) -> void:
	for n in count:
		var out := Vector2.from_angle(randf() * TAU)
		world.feathers.append({"at": at + out * randf_range(2.0, 8.0), "vel": out * randf_range(20, 120) * power + Vector2(0, -30),
			"time": randf_range(0.3, 0.9), "color": VEIN.lightened(0.3) if n % 5 == 0 else ROCKS[n % 3 + 1]})

func lose_coat() -> void:
	for k in coat.size():
		if coat[k] > 0.0:
			crumbs(boss.body[k], 10, 1.5)
	coat.clear()
	sore.clear()

const VEIN := Color("9a6ae0")   # the same light as in the walls that heal
const ROCKS: Array[Color] = [Color("17131c"), Color("3a3442"), Color("544c5c"), Color("766c7c")]
const STAGES := 5
const LOOKS := 5
static var stones: Array[Texture2D] = []   # lumps of rock, by look and by how much has grown
static var veins: Array[Texture2D] = []

static func paint_stones() -> void:
	var lumps := FastNoiseLite.new()
	lumps.seed = 5
	lumps.frequency = 0.17
	for look in LOOKS:
		for stage in STAGES:
			var rock := Image.create(25, 25, false, Image.FORMAT_RGBA8)
			var light := Image.create(25, 25, false, Image.FORMAT_RGBA8)
			var full := (stage + 1.0) / STAGES
			for y in 25:
				for x in 25:
					var p := Vector2(x - 12, y - 12)
					var edge := 9.6 + lumps.get_noise_2d(p.angle() * 9.0, look * 60.0) * 5.0
					if p.length() > edge or fposmod(sin(x * 12.7 + y * 78.2 + look) * 437.5, 1.0) * 0.6 + 0.4 * absf(lumps.get_noise_2d(x * 1.7 + look * 40.0, y * 1.7)) * 2.0 > full + (0.35 if stage == STAGES - 1 else 0.0):
						continue
					var lit := (-p.y * 0.8 - p.x * 0.35) / edge + lumps.get_noise_2d(x + look * 50.0, y + 90.0) * 1.1
					rock.set_pixel(x, y, ROCKS[0] if p.length() > edge - 1.1 else ROCKS[3] if lit > 0.5 else ROCKS[2] if lit > -0.1 else ROCKS[1])
					var a := absi((x * 2 + y + look * 5 + int(3.0 * sin(y * 0.35))) % 17)
					var b := absi((x - y * 2 + look * 7 + int(3.0 * sin(x * 0.4))) % 23)
					if (a == 0 or b == 0) and p.length() < edge - 1.0:
						light.set_pixel(x, y, Color.WHITE)
			stones.append(ImageTexture.create_from_image(rock))
			veins.append(ImageTexture.create_from_image(light))

# Over one piece of her. Where the healing has reached, the light in it is gold.
func draw_coat(pen: Node2D, at: Vector2, k: int, shine: Color) -> void:
	if k >= coat.size() or coat[k] <= 0.05:
		return
	if stones.is_empty():
		paint_stones()
	var n := (k * 3) % LOOKS * STAGES + clampi(int(coat[k] * STAGES), 0, STAGES - 1)
	var corner := at.floor() - Vector2(12, 12)
	pen.draw_texture(stones[n], corner, Color(shine, 1.0))
	var gold: bool = k >= boss.body.size() * (1.0 - done())
	var beat := 0.55 + 0.45 * sin(boss.life * 4.0 - k * 0.6)
	pen.draw_texture(veins[n], corner, Color((boss.HEALING if gold else VEIN.lightened(0.35 * beat)), 0.55 + 0.45 * beat))

# --- The echo ---
const ECHO := Color(0.75, 1.25, 1.6)
const ECHO_AFTER := 3        # the echo only shows from the third time she tries it on you...
const ECHO_CLEAR := 0.5      # ...and this faintly (1 = plain to see)
const WALL_LOOP := 2.3       # seconds
const KNOT_LOOP := 2.8
const PLACES: Array[Vector2] = [Vector2(77, 39), Vector2(137, 27), Vector2(193, 27), Vector2(339, 27), Vector2(383, 29), Vector2(445, 35)]   # under the beams

func ghost(pen: Node2D, at: Vector2, clear: float, turned := 0.0, size := 1.0) -> void:
	if me == null:
		me = Passing.new(world, world.mouth(), world.pos, Vector2.ZERO)
	if clear > 0.02:
		me.draw_you(pen, at, turned, size, 99.0, at, Color(ECHO, 0.62 * ECHO_CLEAR * clear))

func echo_ring(pen: Node2D, at: Vector2, color: Color, size: Vector2, clear: float) -> void:
	for k in 24:
		pen.draw_rect(Rect2((at + Vector2.from_angle(k * TAU / 24.0 + boss.life) * size).floor(), Vector2.ONE), Color(color.lightened(0.35), ECHO_CLEAR * clear * (0.55 + 0.45 * sin(k * 1.3 + boss.life * 5.0))))

# Stone where a portal would do you good right now, lit up pale blue.
func glimmer(pen: Node2D, area: Rect2) -> void:
	var beat := 0.55 + 0.45 * sin(boss.life * 5.0)
	pen.draw_rect(area.grow(2.0), Color(world.OUT_COLOR, 0.12 + 0.14 * beat))
	pen.draw_rect(area, Color(world.OUT_COLOR.lightened(0.45), 0.45 + 0.5 * beat))

# The best stone on the far side of her: a beam not too far behind, or else the bank.
func past_her() -> Vector2:
	var best := Vector2(515.0 if way < 0.0 else 5.0, 104.0)
	var least := 150.0
	for spot in PLACES:
		var off := (x - spot.x) * way
		if off > 34.0 and off < least:
			least = off
			best = spot
	return best

func behind_her(at: Vector2) -> bool:
	return (x - at.x) * way > 10.0

# Drawn over the dark, so it's never lost in it.
func draw_echo(pen: Node2D) -> void:
	if world.death != null:
		return
	if boss.state == boss.SWEEP and not world.wall_known and boss.time > 0.2:
		echo_wall(pen)
	elif boss.state == boss.COIL and there and not world.knot_known:
		echo_knot(pen)

# Throw it past her, step in, and be behind her.
func echo_wall(pen: Node2D) -> void:
	var there: bool = world.placed and behind_her(world.placed_at)
	var goal := past_her()
	if not there:
		for spot in PLACES:
			if behind_her(spot):
				glimmer(pen, Rect2(spot.x - 12, spot.y - 1, 24, 2))
		glimmer(pen, Rect2(515 if way < 0.0 else 4, 92, 1, 24))
	if world.wall_seen < ECHO_AFTER or boss.time > WALL_LOOP or behind_her(Vector2(world.pos) + Vector2(4, 0)):
		return
	var t: float = fposmod(boss.time, WALL_LOOP)
	var at_x := clampf(x + way * 50.0, 14.0, world.W - 14.0)
	var from := Vector2(at_x, boss.top_of(at_x) - 7.0)
	if t < 1.15:
		ghost(pen, from, minf(t * 5.0, 1.0), 0.0, 1.0 - smoothstep(0.9, 1.15, t) * 0.8)
	if t > 0.25 and t < 0.65:
		var fly := (t - 0.25) / 0.4
		for k in 7:
			pen.draw_rect(Rect2(from.lerp(goal, maxf(fly - k * 0.04, 0.0)).floor(), Vector2(2, 2)), Color(world.OUT_COLOR.lightened(0.4), ECHO_CLEAR * (1.0 - k * 0.13)))
	elif t >= 0.65:
		var flat := Vector2(9, 2) if goal.y < 60.0 else Vector2(2, 9)
		echo_ring(pen, goal + (Vector2(0, 2) if goal.y < 60.0 else Vector2(way * 2.0, 0)), world.OUT_COLOR, flat, minf((WALL_LOOP - t) * 3.0, 1.0))
	if t > 0.75 and t < 1.25:
		echo_ring(pen, from, world.IN_COLOR, Vector2(7, 9), 1.0 - absf(t - 1.0) * 3.0)
	if t > 1.2:
		var out := minf((t - 1.2) / 0.45, 1.0)
		var land := Vector2(goal.x, boss.top_of(goal.x) - 7.0) if goal.y < 60.0 else Vector2(goal.x + way * 16.0, 121.0)
		ghost(pen, goal.lerp(land, out * out), minf((WALL_LOOP - t) * 3.0, 1.0), 0.0, 0.4 + 0.6 * minf(out * 2.0, 1.0))

# Whirl, step in, and be thrown at her.
func echo_knot(pen: Node2D) -> void:
	var left: bool = world.pos.x + 4.0 < KNOT.x
	var edge := 4.0 if left else 515.0
	var side := 1.0 if left else -1.0
	var good: bool = world.placed and absf(world.placed_at.x - edge) < 5.0 and world.placed_at.y > 40.0 and world.placed_at.y < 104.0
	if not good:
		glimmer(pen, Rect2(edge, 72, 1, 26))
	if world.knot_seen < ECHO_AFTER or boss.time > KNOT_LOOP:
		return
	var ring_at := Vector2(edge + side * 2.0, 85.0)
	var hit := Vector2(KNOT.x - side * (ROUND.x + 8.0), 78.0)
	var t: float = fposmod(boss.time, KNOT_LOOP)
	var from := Vector2(edge + side * 30.0, 121.0)
	echo_ring(pen, ring_at, world.OUT_COLOR, Vector2(2, 9), 0.9)
	# The way it goes, all the way across, so you see it from wherever you are.
	for k in 20:
		var part := fposmod(k / 20.0 + boss.life * 0.35, 1.0)
		pen.draw_rect(Rect2(ring_at.lerp(hit, part).floor(), Vector2(2, 1)), Color(HEAT, 0.6 * ECHO_CLEAR * sin(part * PI)))
	if t < 1.35:
		ghost(pen, from, minf(t * 4.0, 1.0), 0.0, 1.0 - smoothstep(1.1, 1.35, t) * 0.8)
		storm(pen, from, 5.0 + 6.0 * minf(t, 1.0), minf(t, 1.0) * (1.0 - smoothstep(1.15, 1.35, t)))
	if t > 0.95 and t < 1.45:
		echo_ring(pen, from, world.IN_COLOR, Vector2(7, 9), 1.0 - absf(t - 1.2) * 3.0)
	if t >= 1.4 and t < 1.95:
		var at := ring_at.lerp(hit, (t - 1.4) / 0.55)
		ghost(pen, at, 1.0, t * 22.0, 0.9)
		storm(pen, at, 9.0, 1.0)
	elif t >= 1.95 and t < 2.4:
		for k in 16:
			var out := (t - 1.95) / 0.45
			pen.draw_rect(Rect2((hit + Vector2.from_angle(k * TAU / 16.0) * out * 22.0).floor(), Vector2(2, 2)), Color(HEAT, ECHO_CLEAR * (1.0 - out)))

const HEAT := Color("ffd890")
func storm(pen: Node2D, at: Vector2, size: float, clear: float) -> void:
	for k in 26:
		var spot := at + Vector2.from_angle(k * 2.4 + boss.life * 13.0) * size * (0.6 + 0.4 * fposmod(k * 0.618, 1.0))
		pen.draw_rect(Rect2(spot.floor(), Vector2.ONE), Color(HEAT, 0.8 * ECHO_CLEAR * clear))

func draw(pen: Node2D) -> void:
	if boss.state == boss.SWEEP and boss.time < WAIT:
		# Which way it's going to come: sand running ahead of it.
		for k in 10:
			var t := fposmod(boss.life * 1.6 + k * 0.137, 1.0)
			var at_x: float = x + way * (10.0 + 44.0 * t)
			pen.draw_rect(Rect2(Vector2(at_x, boss.top_of(at_x) - 2.0 - 3.0 * sin(t * PI)).floor(), Vector2(2, 1)), Color("ffe6b4", 0.9 * sin(t * PI)))
	elif boss.state == boss.COIL and there:
		# Light runs into her out of the water, faster until she's healed.
		for k in 22:
			var t := fposmod(boss.life * (0.35 + 0.6 * done()) + k * 0.271, 1.0)
			var out := Vector2.from_angle(k * 2.4 + boss.life * 0.7)
			pen.draw_rect(Rect2((KNOT + out * ROUND * (0.25 + 0.7 * t)).floor(), Vector2.ONE * (2.0 if k % 3 == 0 else 1.0)),
				Color(boss.HEALING, minf(t * 5.0, 1.0) * (0.4 + 0.5 * done())))
