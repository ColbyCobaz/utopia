# The small things that live here. None of them care about you, except to keep out of your
# way: hoppers dig, nibble leaves and hide in the sand; moths go to the light; and jellies
# drift about eating moths. You can jump on a jelly.
extends RefCounted

enum { HOPPER, MOTH, JELLY }

const SCARE := 46.0         # how close you get before a hopper runs
const BOUNCE := 265.0       # how hard a jelly throws you up
const FUR: Array[Color] = [Color("6a4a3a"), Color("b08a62"), Color("e8c898"), Color("f8ecd0")]

var world
var kind := HOPPER
var at: Vector2
var home: Vector2
var vel := Vector2.ZERO
var life := 0.0
var wait := 0.0
var way := 1.0
var scared := 0.0
var hiding := 0.0           # seconds left under the sand
var errand := Vector2.ZERO  # somewhere it has to be
var squash := 0.0
var lit := 0.0              # a jelly glows for a while after a meal
var light := Vector2.ZERO

func _init(the_world, what: int, where: Vector2) -> void:
	world = the_world
	kind = what
	at = where
	home = where
	life = fposmod(where.x * 1.37, 10.0)
	way = 1.0 if int(where.x) % 2 else -1.0

func fur() -> Color:
	return FUR[1]

func on_foot() -> bool:
	return kind == HOPPER and hiding <= 0.0

func fling(speed: Vector2) -> void:
	vel += speed
	scared = 3.0

func solid(spot: Vector2) -> bool:
	var mat: int = world.material(spot)
	return world.is_hard(mat) or world.is_grain(mat)

func you_near() -> float:
	return at.distance_to(world.mouth()) if world.here == world.rooms.get(world.room) else INF

func update(dt: float) -> void:
	life += dt
	match kind:
		HOPPER: hop_about(dt)
		MOTH: flutter(dt)
		JELLY: drift(dt)

# --- Hoppers ---
func hop_about(dt: float) -> void:
	scared = maxf(scared - dt, 0.0)
	wait -= dt
	if hiding > 0.0:
		if you_near() > SCARE * 1.2:
			hiding -= dt
		while solid(at) and not world.is_hard(world.material(at)):   # stay at the top
			at.y -= 1.0
		if not solid(at + Vector2(0, 1)):
			at.y += 1.0
		return
	var danger := you_near()
	var from: float = world.mouth().x
	for bird in world.here.birds:
		if bird.pos.distance_to(at) < minf(danger, 40.0):
			danger = bird.pos.distance_to(at)
			from = bird.pos.x
	if danger < SCARE:
		scared = 1.6
	var ground := solid(at + Vector2(0, 2))
	if not ground:
		vel.y = minf(vel.y + 420.0 * dt, 200.0)
	elif vel.y >= 0.0:
		vel = Vector2.ZERO
		while solid(at + Vector2(0, 1)) and not world.is_hard(world.material(at)):
			at.y -= 1.0
		var on_errand := errand != Vector2.ZERO and you_near() < 150.0
		if scared > 0.0:
			# Straight into the sand if there is any.
			if world.is_grain(world.material(at + Vector2(0, 4))) and world.is_grain(world.material(at + Vector2(0, 7))) and (not on_errand or absf(at.x - errand.x) < 9.0):
				hiding = randf_range(2.5, 5.0)
				for k in 5:
					world.feathers.append({"at": at, "vel": Vector2(randf_range(-30, 30), randf_range(-50, -15)), "time": 0.35, "color": Color("e3b66c")})
				return
			way = signf(at.x - from) if not on_errand else signf(errand.x - at.x)
			vel = Vector2(way * 85.0, -95.0)
		elif on_errand and absf(at.x - errand.x) > 6.0:
			way = signf(errand.x - at.x)
			vel = Vector2(way * 66.0, -85.0)
		elif wait <= 0.0:
			wait = randf_range(0.5, 2.6)
			if randf() < 0.5:
				way = signf(home.x - at.x) if absf(at.x - home.x) > 60.0 else -way if randf() < 0.4 else way
				vel = Vector2(way * 46.0, -75.0)
			nibble()
	step(vel * dt)

func nibble() -> void:
	for x in range(-4, 5):
		var i: int = int(at.y - 3) * world.W + int(at.x) + x
		if i > 0 and i < world.cells.size() and world.cells[i] == world.VINE and world.cells[i - world.W] == world.EMPTY:
			world.cells[i] = world.EMPTY
			return

func step(move: Vector2) -> void:
	var next := at + Vector2(move.x, 0)
	if solid(next + Vector2(signf(move.x) * 3.0, -2)):
		if vel.y >= 0.0 and not solid(next + Vector2(signf(move.x) * 3.0, -9)):
			vel.y = -110.0
		else:
			way = -way
			vel.x = -vel.x * 0.5
	else:
		at = next
	next = at + Vector2(0, move.y)
	if solid(next + Vector2(0, 1 if move.y > 0.0 else -6)):
		vel.y = 0.0
	else:
		at = next
	at = at.clamp(Vector2(8, 8), Vector2(world.W - 9, world.H - 10))

# --- Moths ---
func flutter(dt: float) -> void:
	wait -= dt
	if wait <= 0.0:
		wait = randf_range(1.0, 3.0)
		light = home
		var best := 170.0
		for lamp: Dictionary in world.lamps():
			var far: float = lamp.at.distance_to(at) + randf() * 30.0
			if far < best and lamp.strength > 0.3:
				best = far
				light = lamp.at
	var goal := light + Vector2(sin(life * 1.7 + home.x), cos(life * 2.3 + home.x * 0.7) * 0.7) * 17.0
	if you_near() < 18.0 and world.vel.length() > 60.0:
		vel += (at - world.mouth()).normalized() * 500.0 * dt
	vel += ((goal - at).limit_length(30.0) * 4.0 + Vector2.from_angle(randf() * TAU) * 160.0) * dt
	vel = vel.limit_length(48.0)
	if solid(at + vel * dt):
		vel = -vel
	else:
		at += vel * dt

# --- Jellies ---
func drift(dt: float) -> void:
	squash = move_toward(squash, 0.0, dt * 3.0)
	lit = maxf(lit - dt * 0.15, 0.0)
	var beat := fposmod(life * 0.55, 1.0)
	var goal := home + Vector2(sin(life * 0.21) * 34.0, sin(life * 0.33 + home.x) * 22.0)
	vel = vel.lerp((goal - at).limit_length(12.0) + Vector2(0, -16.0 if beat < 0.25 else 5.0), 2.0 * dt)
	if not solid(at + vel * dt + Vector2(0, -9)) and not solid(at + vel * dt + Vector2(0, 9)):
		at += vel * dt
	for thing in world.here.critters:
		if thing.kind == MOTH and thing.at.distance_to(at) < 9.0:
			lit = 1.0
			thing.at = thing.home   # there's always another moth
			thing.vel = Vector2.ZERO
	# Land on it, and it throws you up.
	if world.here == world.rooms.get(world.room) and world.vel.y > 30.0:
		var feet: Vector2 = Vector2(world.pos) + Vector2(world.PW / 2.0, world.PH)
		if absf(feet.x - at.x) < 14.0 and absf(feet.y - (at.y - 7.0)) < 6.0:
			world.vel.y = -BOUNCE
			world.kicked = true
			squash = 1.0
			vel.y = 60.0
			lit = 1.0

func glow() -> float:
	return 0.34 + 0.5 * lit + 0.08 * sin(life * 1.8)

func draw(pen: CanvasItem) -> void:
	match kind:
		HOPPER: draw_hopper(pen)
		MOTH:
			var open := absf(sin(life * 22.0)) * 2.0
			var spot := at.floor()
			pen.draw_rect(Rect2(spot, Vector2(1, 2)), Color("f4e6c8"))
			pen.draw_rect(Rect2(spot + Vector2(-1 - open * 0.5, -open * 0.6), Vector2(1.0 + open * 0.5, 2)), Color("cdb48c"))
			pen.draw_rect(Rect2(spot + Vector2(1, -open * 0.6), Vector2(1.0 + open * 0.5, 2)), Color("cdb48c"))
		JELLY: draw_jelly(pen)

func draw_hopper(pen: CanvasItem) -> void:
	var spot := at.floor()
	if hiding > 0.0:
		if hiding < 2.0 and fmod(life, 3.0) > 0.12:   # just the eyes, looking whether you've gone
			for x: int in [-2, 1]:
				pen.draw_rect(Rect2(spot + Vector2(x, 0), Vector2.ONE), FUR[3])
		return
	var up := vel.y < -5.0
	for part: Array in [[-3, -4, 6, 4, 1], [-2, -5, 4, 1, 2], [-3, -1, 5, 1, 0], [2, -6, 3, 3, 1], [3, -5, 1, 1, 0], [2, -10 if up else -9, 1, 4, 2], [4, -9, 1, 3, 1], [-3, 0, 2, 1, 0], [1, 0, 2, 1, 0]]:
		var x: float = part[0] if way > 0.0 else -part[0] - part[2]
		pen.draw_rect(Rect2(spot + Vector2(x, part[1]), Vector2(part[2], part[3])), FUR[part[4]])
	var last := spot + Vector2(-3 * way, -3)   # a long tail
	for k in 6:
		var next := last + Vector2(-way * 1.4, sin(life * 4.0 + k * 0.8) * 0.8 + (0.6 if up else -0.5))
		pen.draw_line(last, next, FUR[1] if k < 5 else FUR[0], 1.0)
		last = next

func draw_jelly(pen: CanvasItem) -> void:
	var spot := at.floor()
	var beat := sin(life * 3.4)
	var wide := 12.0 + beat * 1.5 + squash * 4.0
	var tall := 8.0 - beat * 0.8 - squash * 4.0
	var inside := Color("4a6ea8").lerp(Color("a0d8ff"), lit)
	for y in range(-int(tall), 3):
		var part := float(y + tall) / (tall + 2.0)
		var half := roundf(wide * sqrt(1.0 - pow(1.0 - minf(part * 1.15, 1.0), 2.0)))
		pen.draw_rect(Rect2(spot + Vector2(-half, y), Vector2(half * 2.0, 1)), Color(inside, 0.42))
		pen.draw_rect(Rect2(spot + Vector2(-half, y), Vector2(1, 1)), Color(0.75, 0.92, 1.0, 0.9))
		pen.draw_rect(Rect2(spot + Vector2(half - 1, y), Vector2(1, 1)), Color(0.75, 0.92, 1.0, 0.9))
		if y == -int(tall):
			pen.draw_rect(Rect2(spot + Vector2(-half, y), Vector2(half * 2.0, 1)), Color(0.85, 0.97, 1.0, 0.95))
	pen.draw_rect(Rect2(spot + Vector2(-3, -4), Vector2(6, 3)), Color("e8f6ff").lerp(Color("ffe6a0"), lit))
	for k in 7:
		var last := spot + Vector2(-9 + k * 3, 2)
		for n in 7 + k % 3 * 3:
			var next := last + Vector2(sin(life * 2.2 - n * 0.5 + k) * 0.9, 2.0)
			pen.draw_line(last, next, Color(0.62, 0.80, 1.0, 0.55 - n * 0.035), 1.0)
			last = next
