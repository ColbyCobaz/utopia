# Whirl up your pocket (hold E) and step through a portal while it spins: you're in the
# pocket too, so you become the ball. You fly out much faster than you went in, wrapped in
# what you carried, smash through anything soft, and burst where you hit something hard.
extends RefCounted

const LEAST := 150         # you need this many grains for it to carry you
const SLOW := 300.0        # how fast you go with that few...
const FAST := 450.0        # ...and with a full pocket
const PULL := 200.0        # gravity while you ride (600 is normal)
const LIFT := 420.0        # ...but magic falls up, and you with it
const STEER := 420.0       # how hard you can lean to the side
const LONGEST := 1.3       # seconds before it comes apart by itself
const TOO_SLOW := 170.0    # slower than this and it comes apart too
const GRAZE := 130.0       # touch a wall slower than this and you slide along it
const LOSE := 0.93         # how much speed is left after each bite out of soft rock

var world
var load: PackedInt32Array
var total := 0
var power := 0.0           # 0 to 1
var pull := PULL           # up if what carries you is magic; a mix is somewhere between
var time := 0.0
var just_left := true

func _init(the_world, what: PackedInt32Array) -> void:
	world = the_world
	load = what
	for n in load:
		total += n
	pull = lerpf(PULL, -LIFT, float(load[world.AETHER]) / maxf(total, 1.0))
	power = sqrt(clampf(float(total) / world.POCKET, 0.0, 1.0))

func speed() -> float:
	return lerpf(SLOW, FAST, (power - 0.5) * 2.0)

func middle() -> Vector2:
	return world.mouth()

# Takes the place of walking and falling while it lasts.
func update(dt: float) -> void:
	time += dt
	var fast: float = world.vel.length()
	world.vel.y += pull * dt
	var down := float(world.controls.down()) - float(world.controls.up())
	world.vel += Vector2(world.walk_input(), down) * STEER * dt
	world.vel = world.vel.limit_length(maxf(fast, SLOW))
	trail()
	world.rem += world.vel * dt
	var steps := Vector2i(world.rem)
	world.rem -= Vector2(steps)
	var count := maxi(absi(steps.x), absi(steps.y))
	var start: Vector2i = world.pos
	var slid := Vector2i.ZERO    # how much we've been held back by what we slid along
	for k in range(1, count + 1):
		var next := start + Vector2i((Vector2(steps) * k / count).round()) - slid
		if next == world.pos:
			continue
		if world.hits_stone(next):
			smash(next)
		if world.hits_stone(next):
			var move: Vector2i = next - world.pos
			var along := Vector2i(move.x, 0)
			var up := Vector2i(move.x, -1)
			var skate: bool = pull < 0.0 and world.vel.y < 0.0 and absf(world.vel.x) > TOO_SLOW   # magic holds you to the roof
			if move.y != 0 and (skate or absf(world.vel.y) < GRAZE) and not world.hits_stone(world.pos + along):
				slid.y += move.y
				world.vel.y = 0.0
				next = world.pos + along
			elif move.x != 0 and absf(world.vel.x) < GRAZE and not world.hits_stone(world.pos + Vector2i(0, move.y)):
				slid.x += move.x
				world.vel.x = 0.0
				next = world.pos + Vector2i(0, move.y)
			elif move.x != 0 and not world.hits_stone(world.pos + up):   # a small lip
				slid.y += move.y + 1
				next = world.pos + up
			else:
				if world.at_doorway():
					return   # not a crash: you go straight in
				crash()
				return
		world.pos = next
		plough()
		if world.leaving() != Vector2i.ZERO:
			return
	if world.use_map and world.here.boss != null:
		scatter()
	if hits_somebody():
		crash()
		return
	if time > LONGEST or world.vel.length() < TOO_SLOW or (world.on_ground() and time > 0.25 and absf(world.vel.x) < SLOW * 0.8):
		come_apart()

func hits_somebody() -> bool:
	if not world.use_map or time < 0.05:
		return false
	return world.here.boss != null and world.here.boss.near(middle()) < (16.0 if world.here.boss.state == world.here.boss.COIL else 9.0) \
		or world.here.bugs.any(func(bug) -> bool: return bug.near(middle()) < 7.0) \
		or world.here.boss == null and world.here.birds.any(func(bird) -> bool: return bird.pos.distance_to(middle()) < 13.0)

# What the Sand Mother throws is nothing to you while you're the ball.
func scatter() -> void:
	for thing in world.here.birds.duplicate():
		if thing.pos.distance_to(middle()) < 14.0:
			world.here.birds.erase(thing)
			world.flash(thing.pos, 40.0, Color("ff9a40"), 0.25)
			for k in 12:
				world.feathers.append({"at": thing.pos, "vel": Vector2.from_angle(randf() * TAU) * randf_range(30, 130) + world.vel * 0.3,
					"time": randf_range(0.2, 0.6), "color": Color("ffb866") if k % 3 else Color("fff2c8")})

# Is it only soft rock in the way? Then bite a hole big enough to fit through.
func smash(next: Vector2i) -> void:
	for y in world.PH:
		for x in world.PW:
			var mat: int = world.cells[(next.y + y) * world.W + next.x + x]
			if (mat == world.STONE or mat == world.GLASS) and not world.in_veil(next.x + x, next.y + y):
				return
	var way: Vector2 = world.vel.normalized()
	world.carve(middle() + way * 5.0, 12.0 + 4.0 * power, false, way)
	world.vel *= LOSE
	world.shake = maxi(world.shake, 6)
	world.ears.blast(middle(), 9.0, false, false)

# Loose sand in the way is thrown aside.
func plough() -> void:
	for y in range(world.pos.y, world.pos.y + world.PH):
		for x in range(world.pos.x, world.pos.x + world.PW):
			var i: int = y * world.W + x
			if world.is_grain(world.cells[i]) and world.fly_pos.size() < 900:
				world.toss(i, Vector2(world.vel.x * 0.3 + randf_range(-60, 60), randf_range(-150, -40)))

func trail() -> void:
	var hue: Color = world.FLYING[world.most_of(load)]
	for k in 2:
		world.feathers.append({"at": middle() + Vector2.from_angle(randf() * TAU) * 8.0, "vel": -world.vel * 0.12 + Vector2.from_angle(randf() * TAU) * 20.0,
			"time": randf_range(0.2, 0.45), "color": hue if k else world.OUT_COLOR})

func crash() -> void:
	var way: Vector2 = world.vel.normalized()
	world.ride = null
	world.vel = Vector2.ZERO
	world.rem = Vector2.ZERO
	world.ramming = true   # for the Sand Mother: this one was you
	world.blast(middle() + way * 7.0, way, load)
	world.ramming = false

# No crash: what carried you just falls away, and you keep flying.
func come_apart() -> void:
	world.ride = null
	world.kicked = true
	for kind: int in world.LOOSE:
		for k in load[kind]:
			var out := Vector2.from_angle(randf() * TAU)
			var from := middle() + out * randf_range(0.0, 7.0)
			if world.fly_pos.size() > 900 or world.is_hard(world.material(from)):
				world.land(Vector2i(middle()), kind)
			else:
				world.throw_grain(kind, from, out * randf_range(10.0, 90.0) + world.vel * 0.35 + Vector2(0, -50))

# The ball: grains racing round you, brighter in front, in a thin cyan shell.
func draw(pen: CanvasItem) -> void:
	var at := middle().floor()
	var size := 9.0 + 3.0 * power
	var way: Vector2 = world.vel.normalized()
	for k in 72:
		var turn := Vector2.from_angle(TAU * k / 72.0)
		if sin(k * 0.55 - time * 26.0) > -0.35:
			pen.draw_rect(Rect2((at + turn * (size + 1.0 - 2.0 * maxf(-turn.dot(way), 0.0))).floor(), Vector2.ONE),
				Color(world.OUT_COLOR, 0.35 + 0.4 * maxf(turn.dot(way), 0.0)))
	var kinds: Array[int] = []
	for kind: int in world.LOOSE:
		for n in ceili(load[kind] * 85.0 / maxf(total, 1.0)):
			kinds.append(kind)
	for k in kinds.size():
		var out := (0.62 + 0.36 * fposmod(k * 0.618, 1.0)) * size
		var turn := Vector2.from_angle(k * 2.4 + time * (15.0 + 7.0 * fposmod(k * 0.37, 1.0)))
		var hue: Color = world.FLYING[kinds[k]]
		pen.draw_rect(Rect2((at + turn * out).floor(), Vector2.ONE), hue.lightened(0.25) if k % 3 == 0 else hue)
