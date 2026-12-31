# A centipede as long as a hall, asleep in the sand. It feels digging, blasts and small
# feet right above it. Then the sand starts to hiss, a ridge comes toward you, and it
# leaps. It swims faster than you run, but wet sand holds it, and it can't get through
# stone, so stand on some. Off the sand it's slower, and it climbs walls.
# It eats whatever it catches, not just you. The young ones are half as long, and you can
# just outrun them. The babies only want to be left alone.
extends RefCounted

enum { SLEEP, WOKEN, HUNT, LEAP, HOME }

const LENGTH := 22          # pieces, with the head
const SPACING := 5.0
const WAKES := 60.0         # it feels you dig this close
const FEELS := 26.0         # and small animals walking this close
const WAKE_TIME := 1.1      # the sand hisses this long before it comes
const HUNT_TIME := 9.0      # how long until it loses interest
const SWIM := 108.0         # you run at 90
const WET_SWIM := 26.0
const CRAWL := 62.0
const LEAP_REACH := 74.0
const REST_AFTER := 1.1     # seconds between leaps
const LIVES := 4
const SHELL: Array[Color] = [Color("2a1518"), Color("5a2a28"), Color("8e4434"), Color("c8704a")]
const PALE: Array[Color] = [Color("5a3a38"), Color("9a6a5a"), Color("cf9c80"), Color("f0cdaa")]
const EYE := Color("ffb040")

var world
var baby := false
var swim := SWIM
var state := SLEEP
var time := 0.0
var life := 0.0
var lives := LIVES
var head: Vector2
var vel := Vector2.ZERO
var body := PackedVector2Array()
var home: Vector2
var target: Vector2
var prey = null             # a critter it's after, or nothing for you
var hunting := 0.0
var wait := 0.0
var flash := 0.0
var size := 4.0
var step_size := SPACING

func _init(the_world, at: Vector2, is_baby := false, is_young := false) -> void:
	world = the_world
	baby = is_baby
	head = at
	home = at
	target = at
	if baby:
		size = 2.0
		step_size = 3.0
	elif is_young:
		size = 3.0
		step_size = 4.0
		swim = 84.0
		lives = 2
	for k in (7 if baby else 13 if is_young else LENGTH):
		# Curled up.
		body.append(at + Vector2(cos(k * 0.5), sin(k * 0.5) * 0.5) * (step_size * 1.2 + k * step_size * 0.18))

func enter(next: int) -> void:
	state = next
	time = 0.0

# --- What wakes it ---
func disturb(spot: Vector2) -> void:
	if state == SLEEP and near(spot) < WAKES * (0.5 if baby else 1.0):
		enter(WOKEN)
		prey = null
		hunting = HUNT_TIME
	elif state == HUNT:
		hunting = HUNT_TIME

func calm_down() -> void:
	if state != SLEEP:
		enter(HOME)

func near(at: Vector2) -> float:
	var least := INF
	for piece in body:
		least = minf(least, piece.distance_to(at) - size)
	return maxf(least, 0.0)

func material(at: Vector2) -> int:
	return world.material(at)

func in_sand(at: Vector2) -> bool:
	return world.is_grain(material(at))

func hard(at: Vector2) -> bool:
	return world.is_hard(material(at))

# --- Every tick ---
func update(dt: float) -> void:
	time += dt
	life += dt
	flash = maxf(flash - dt, 0.0)
	wait -= dt
	match state:
		SLEEP:
			if baby:
				potter(dt)
			else:
				feel_feet()
			return
		WOKEN:
			hiss(3)
			if int(time * 60.0) % 12 == 0:
				world.thump(3)
			if time > WAKE_TIME:
				enter(HUNT)
		HUNT:
			hunting -= dt
			if baby or hunting <= 0.0:
				enter(HOME)
			target = prey.at if prey != null else world.mouth()
			travel(dt, swim)
			leap_if_close()
		LEAP:
			vel.y += 420.0 * dt
			go(vel * dt)
			if time > 0.12 and (in_sand(head) or time > 1.4):
				if in_sand(head):
					splash()
				wait = REST_AFTER
				enter(HUNT)
		HOME:
			target = home
			travel(dt, swim * 0.6)
			if head.distance_to(home) < 6.0 or time > 7.0:
				if in_sand(head):
					home = head
				vel = Vector2.ZERO
				enter(SLEEP)
	eat()
	pull_body()

func feel_feet() -> void:
	for thing in world.here.critters:
		if thing.on_foot() and absf(thing.at.x - head.x) < FEELS * 1.6 and in_sand(thing.at + Vector2(0, 3)):
			prey = thing
			hunting = 4.0
			enter(WOKEN)
			time = WAKE_TIME * 0.55
			return
	# You can cross its bed, if you're quick. Landing hard on it, or standing about, is another thing.
	if world.here == world.rooms.get(world.room) and absf(world.mouth().x - head.x) < 46.0 and world.sand_in_row(world.pos.y + world.PH):
		wait -= 1.0 / 60.0
		if wait < -2.2 or world.vel.y > 170.0:
			prey = null
			hunting = HUNT_TIME
			enter(WOKEN)
	else:
		wait = 0.0

func potter(dt: float) -> void:
	target = home + Vector2(sin(life * 0.4) * 30.0, cos(life * 0.27) * 9.0)
	travel(dt, 14.0)
	pull_body()

func travel(dt: float, fastest: float) -> void:
	var to := target - head
	if in_sand(head):
		var held: bool = material(head) == world.WET
		var fast := WET_SWIM if held else fastest
		# Stays under until it's below you.
		if state == HUNT and absf(to.x) > 24.0 and top_of_sand(head.x) + 10.0 > head.y:
			to.y = maxf(to.y, 12.0)
		vel = vel.move_toward(to.normalized() * fast, (300.0 if held else 520.0) * dt)
		if state == HUNT:
			hiss(1)
	else:
		# Out in the open: along the ground, and up walls.
		vel.x = move_toward(vel.x, signf(to.x) * minf(CRAWL, fastest) if absf(to.x) > 3.0 else 0.0, 300.0 * dt)
		var wall := hard(head + Vector2(signf(vel.x) * (size + 2.0), 0))
		if wall and to.y < 6.0:
			vel.y = -CRAWL
		else:
			vel.y = minf(vel.y + 420.0 * dt, 190.0)
	go(Vector2(vel.x * dt, 0))
	go(Vector2(0, vel.y * dt))

func go(step: Vector2) -> void:
	var left := step.length()
	var way := step.normalized()
	while left > 0.0:
		var next := head + way * minf(left, 1.0)
		left -= 1.0
		if hard(next + Vector2(size * signf(way.x), 0)) or hard(next + Vector2(0, size * signf(way.y))):
			if way.x != 0.0 and absf(way.x) > absf(way.y):
				vel.x = 0.0
			else:
				vel.y = 0.0
			return
		head = next

func top_of_sand(x: float) -> float:
	var y := head.y
	while y > 6.0 and in_sand(Vector2(x, y)):
		y -= 1.0
	return y

func leap_if_close() -> void:
	if wait > 0.0 or baby or not in_sand(head):
		return
	var to := target - head
	if absf(to.x) > LEAP_REACH or to.y > 20.0 or top_of_sand(head.x) + 26.0 < head.y or to.y < -120.0:
		return
	if material(head) == world.WET:
		return
	var flight := 0.55
	vel = Vector2(to.x / flight, to.y / flight - 0.5 * 420.0 * flight)
	vel = vel.limit_length(270.0)
	splash()
	enter(LEAP)

# Sand hops along the surface where it is.
func hiss(many: int) -> void:
	for k in many:
		var x := int(head.x) + randi_range(-9, 9)
		if x < 5 or x > world.W - 6:
			continue
		var y := int(top_of_sand(x))
		var i: int = (y + 1) * world.W + x
		if y > 6 and world.is_grain(world.cells[i]) and world.fly_pos.size() < 300 and randf() < 0.35:
			world.toss(i, Vector2(randf_range(-16, 16), randf_range(-60, -20)))

func splash() -> void:
	var y := int(top_of_sand(head.x))
	for k in 34:
		var x := int(head.x) + randi_range(-9, 9)
		var i: int = (y + randi_range(1, 5)) * world.W + x
		if x > 4 and x < world.W - 5 and world.is_grain(world.cells[i]):
			world.toss(i, Vector2(randf_range(-70, 70), randf_range(-150, -40)))
	world.thump(6)

# Every piece follows the one in front.
func pull_body() -> void:
	body[0] = head
	for k in range(1, body.size()):
		var gap := body[k] - body[k - 1]
		if gap.length() > step_size:
			body[k] = body[k - 1] + gap.normalized() * step_size
		elif not in_sand(body[k]) and not hard(body[k] + Vector2(0, size + 1.0)):
			body[k].y += 1.0

func eat() -> void:
	if baby or state == HOME:
		return
	for thing in world.here.critters.duplicate():
		if thing.on_foot() and thing.at.distance_to(head) < size + 4.0:
			world.here.critters.erase(thing)
			for k in 10:
				world.feathers.append({"at": thing.at, "vel": Vector2.from_angle(randf() * TAU) * randf_range(10, 60), "time": randf_range(0.3, 0.8), "color": thing.fur()})
			if prey == thing:
				prey = null
				enter(HOME)
	if world.here != world.rooms.get(world.room):
		return
	var box := Rect2(world.pos, Vector2(world.PW, world.PH)).grow(-1.0)
	for k in mini(body.size(), 7 if state == LEAP else 4):
		if box.has_point(body[k].clamp(box.position, box.end)) and body[k].clamp(box.position, box.end).distance_to(body[k]) < size - 0.5:
			world.die(Vector2(signf(vel.x), -0.4))
			calm_down()
			return

func hurt(much: int, way: Vector2) -> void:
	if flash > 0.0:
		return
	if baby:
		much = 9
	lives -= much
	flash = 0.4
	world.thump(8)
	for k in 12:
		world.feathers.append({"at": head, "vel": way * 60.0 + Vector2.from_angle(randf() * TAU) * randf_range(20, 90),
			"time": randf_range(0.4, 1.0), "color": SHELL[k % 4]})
	if lives <= 0:
		world.here.bugs.erase(self)
		for piece in body:
			for k in 5:
				world.feathers.append({"at": piece, "vel": Vector2.from_angle(randf() * TAU) * randf_range(10, 70) + Vector2(0, -30),
					"time": randf_range(0.5, 1.4), "color": SHELL[k % 4]})
		world.thump(14)
		return
	vel = way * 150.0 + Vector2(0, -60)
	enter(HOME)

# --- Drawing ---
# Sand hides it, piece by piece.
func draw(pen: CanvasItem) -> void:
	var tones := PALE if baby else SHELL
	for k in range(body.size() - 1, -1, -1):
		var at := body[k].floor()
		if in_sand(at) and in_sand(at - Vector2(0, size)):
			continue
		var ahead := (body[maxi(k - 1, 0)] - body[mini(k + 1, body.size() - 1)]).normalized()
		var across := ahead.orthogonal()
		var r := size * (1.0 - 0.5 * pow(float(k) / body.size(), 3.0))
		var walk := sin(life * 16.0 - k * 1.1) * (1.0 if state != SLEEP or baby else 0.15)
		for side: float in [-1.0, 1.0]:   # legs
			var knee := at + across * side * (r + 1.5) + ahead * walk * 1.5 * side
			var foot := knee + across * side * (size * 0.7) + Vector2(0, 1.5) - ahead * 1.5
			pen.draw_line(at + across * side * r * 0.6, knee, tones[2], 1.0)
			pen.draw_line(knee, foot, tones[1], 1.0)
		for y in range(-int(r) - 1, int(r) + 2):
			for x in range(-int(r) - 1, int(r) + 2):
				var spot := Vector2(x, y)
				if spot.length() > r + 0.4:
					continue
				var lit := -spot.dot(Vector2(-0.45, 0.85)) / maxf(r, 1.0)
				var band := absf(spot.dot(ahead)) > r * 0.62
				var tone := tones[0] if spot.length() > r - 0.6 else tones[3] if lit > 0.55 else tones[2] if lit > 0.0 else tones[1]
				if band:
					tone = tone.darkened(0.25)
				if flash > 0.0 and int(flash * 30.0) % 2 == 0:
					tone = Color.WHITE
				pen.draw_rect(Rect2(at + spot, Vector2.ONE), tone)
	var face := body[0].floor()
	if in_sand(face) and in_sand(face - Vector2(0, size)):
		return
	var way := vel.normalized() if vel.length() > 4.0 else Vector2(1, 0)
	var out := way.orthogonal()
	var bite := 0.5 + 0.5 * sin(life * 14.0)
	for side: float in [-1.0, 1.0]:
		# Jaws, and long feelers.
		var jaw := face + way * (size + 1.0) + out * side * (size * 0.7)
		pen.draw_line(face + way * size * 0.6 + out * side * size * 0.6, jaw, tones[3], 1.0)
		pen.draw_line(jaw, face + way * (size + 4.0) + out * side * (0.5 + 2.0 * bite), tones[3], 1.0)
		if not baby:
			var last := face + way * size * 0.7
			for n in range(1, 9):
				var next := last + (way + out * side * (0.5 + 0.35 * sin(life * 5.0 + n * 0.5))).normalized() * 2.0
				pen.draw_line(last, next, tones[2], 1.0)
				last = next
			pen.draw_rect(Rect2((face + way * 1.5 + out * side * 2.0).floor(), Vector2.ONE), EYE)
