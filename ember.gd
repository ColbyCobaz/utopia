# What the Sand Mother throws at you: a burning seed that floats to a spot near you,
# hangs there for a moment, then shoots at you. It always comes for you, wherever you are.
# Everything else works like a bird: catch it with an empty cyan portal and launch it back.
# Unlike a bird it breaks when it hits something.
extends "res://bird.gd"

# Try changing these!
const FLOAT_SPEED := 165.0   # how fast it comes over to you
const PAUSE := 0.65          # seconds it hangs there before it shoots
const SHOOT_SPEED := 285.0   # you run at 90
const HOMING := 0.45         # how sharply a shot bends after you, in radians per second
const LAST_CHANCE := 3.0     # no clear shot by now? It shoots anyway
const LOCK := 0.2            # it stops following you this long before it shoots
const SHELL: Array[Color] = [Color("35262c"), Color("6a5049"), Color("b08a68")]
const HOT: Array[Color] = [Color("d8421e"), Color("ff8a2e"), Color("ffe9a0")]

var spot := Vector2(0, -70)   # where it hangs, seen from you
var look := Vector2.DOWN      # the way it points
var floating := 0.0           # seconds it's been looking for a clear shot
var broken := false

func _init(the_world, at: Vector2, where := Vector2(0, -70), thrown := Vector2.ZERO) -> void:
	super(the_world, at)
	spot = where
	vel = thrown
	bend = HOMING
	bits = [HOT[1], SHELL[1]]

func enter(next: int) -> void:
	if next in [DAZED, STUNNED, LEAVE]:
		shatter()
	else:
		super(next)

func calm_down() -> void:
	broken = true   # you left: it's gone when you come back

func go_home() -> void:
	pass   # it hasn't got one

func shatter() -> void:
	if broken:
		return
	broken = true
	if world.here != world.rooms[world.room]:
		return
	for k in 16:
		world.feathers.append({"at": pos, "vel": Vector2.from_angle(randf() * TAU) * randf_range(20, 110) + Vector2(0, -25),
			"time": randf_range(0.25, 0.7), "color": HOT[k % 3] if k % 4 else SHELL[1]})

func update(dt: float) -> void:
	if lair == null:
		lair = world.here
	time += dt
	life += dt
	weight = maxf(weight - SHAKE_OFF * dt, 0.0)
	blasted = maxf(blasted - 20.0 * dt, 0.0)
	if state != SHOT and not broken:
		pelted()
		pushed(dt)
	if not broken:
		match state:
			HOVER:
				come_over(dt)
			STARE:
				hang(dt)
			CHARGE, SHOT:
				fly(dt)
				look = vel.normalized()
	if broken:
		world.here.birds.erase(self)

# Floats over in a curve, straight through anything in its way.
func come_over(dt: float) -> void:
	floating += dt
	plan_wait -= dt
	if plan_wait <= 0.0:
		plan_wait = 0.3
		if not good_spot(world.mouth() + spot):
			spot = lookout() - world.mouth()
	var goal: Vector2 = world.mouth() + spot
	vel = vel.lerp((goal - pos).limit_length(30.0) / 30.0 * FLOAT_SPEED, 1.0 - exp(-6.0 * dt))
	pos += vel * dt
	pos = pos.clamp(Vector2(10, 10), Vector2(world.W - 10, world.H - 10))
	look = look.slerp((world.mouth() - pos).normalized(), 1.0 - exp(-8.0 * dt))
	if blocked(pos):
		if floating > LAST_CHANCE * 2.0:
			shatter()
	elif floating > LAST_CHANCE or (pos.distance_to(goal) < 10.0 and clear_from(pos)):
		enter(STARE)

func hang(dt: float) -> void:
	if time < PAUSE - LOCK:
		var step: Vector2 = (world.mouth() + spot - pos).limit_length(60.0 * dt)
		if not blocked(pos + step):
			pos += step
	look = (world.mouth() - pos).normalized()
	if time >= PAUSE:
		floating = 0.0
		vel = look * SHOOT_SPEED
		enter(CHARGE)

func draw() -> void:
	var at := pos.floor()
	var heat := 0.35 + 0.15 * sin(life * 9.0)
	for k in trail.size():
		var small := 1.0 + k * 0.5
		world.draw_rect(Rect2((trail[k] - Vector2(small, small) * 0.5).floor(), Vector2.ONE * roundf(small)), Color(HOT[mini(k / 2, 2)], 0.15 + 0.12 * k))
	if state == STARE:
		var ready := clampf(time / PAUSE, 0.0, 1.0)
		heat = 0.4 + 0.6 * ready
		at.x += roundf(sin(life * 60.0) * ready * 1.3)
		# A ring closes in on it: when it's shut, it shoots.
		world.draw_arc(at + Vector2(0.5, 0.5), lerpf(17.0, 6.0, ready), 0.0, TAU, 28, Color(HOT[1].lerp(HOT[2], ready), 0.25 + 0.6 * ready), 1.0)
	elif state == CHARGE or state == SHOT:
		heat = 1.0
	paint_on(world, at, look.angle(), heat, 1.0)

# A split seed with fire inside, pointing where it's going.
static func paint_on(pen: CanvasItem, at: Vector2, angle: float, heat: float, clear: float) -> void:
	for y in range(-7, 8):
		for x in range(-7, 8):
			var own := Vector2(x, y).rotated(-angle)   # x is forward
			var wide := sqrt(maxf(17.0 - own.x * own.x, 0.0)) if own.x < 0.0 else 4.1 * (1.0 - own.x / 6.6)
			if own.x < -5.1 or own.x > 7.0 or absf(own.y) > wide + 1.0:
				continue
			var color := EDGE
			if absf(own.y) <= wide and own.x > -4.1 and own.x < 6.2:
				var core := absf(own.y) + absf(own.x + 0.5) * 0.35
				if core < 0.9 + heat * 0.7:
					color = HOT[1].lerp(HOT[2], heat)
				elif core < 1.7 + heat * 1.1:
					color = HOT[0].lerp(HOT[1], heat)
				else:
					color = SHELL[2] if x - y > 2 else SHELL[1] if x - y > -3 else SHELL[0]
			pen.draw_rect(Rect2(at + Vector2(x, y), Vector2.ONE), Color(color, clear))
