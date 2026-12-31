# A wall of living stone. A blast goes right through it, but it grows back before you can.
# Only something already moving fast enough gets past: you, launched as the ball (ride.gd).
# To add one: info.mends.append(Mend.new(w, wall, inside)). It goes in with the room.
extends RefCounted

const WAIT := 9          # ticks after the last hit before it starts to close
const CLOSES := 0.55     # how much of the edge of the hole fills in each time round
const ROUNDS := 2        # times round each tick
const SHOVE := 4         # how fast it pushes you out, in pixels a tick
const VEIN := Color("9a6ae0")

var world
var wall: Rect2i
var inside := Rect2i()   # stand in here and it lets you out again
var flat := false        # is it a floor or a ceiling, not an upright wall?
var side := -1           # where you were last: before it (-1) or past it (1)
var wait := 0
var left := 0            # how much of it is there
var healed := 0          # how often it has closed (so ears.gd can tell)
var hurt := false
var open := false
var glow := 0.0

func _init(the_world, where: Rect2i, let_out := Rect2i()) -> void:
	world = the_world
	wall = where
	inside = let_out
	flat = wall.size.x > wall.size.y
	left = wall.get_area()
	world.fill(wall.position.x, wall.position.y, wall.size.x, wall.size.y, world.ROCK)

func you() -> Rect2i:
	return Rect2i(world.pos, Vector2i(world.PW, world.PH))

func along(at: Vector2) -> float:
	return at.y if flat else at.x

func update() -> void:
	var body := you()
	var within := wall.intersects(body)
	var middle := along(Vector2(wall.get_center()))
	if world.ride != null and within:
		side = 1 if along(world.vel) > 0.0 else -1   # it lets the ball through, whatever happens on the way
	elif not within:
		side = 1 if along(Vector2(body.get_center())) > middle else -1
	glow = move_toward(glow, 1.0 if hurt else 0.0, 0.08)
	open = world.ride == null and inside.has_area() and inside.intersects(body) or open and within
	if open:
		if left > 0:
			for y in range(wall.position.y, wall.end.y):
				for x in range(wall.position.x, wall.end.x):
					if world.cells[y * world.W + x] == world.ROCK:
						world.cells[y * world.W + x] = world.EMPTY
						if randf() < 0.12:
							mote(Vector2(x, y))
		left = 0
		hurt = true
		wait = WAIT
		return
	if within and world.ride == null:
		shove()
	var now: int = world.count_in(wall, world.ROCK)
	if now < left:   # hit again
		wait = WAIT
		hurt = true
	left = now
	if now == wall.get_area():
		if hurt:
			hurt = false
			world.shake = maxi(world.shake, 3)
		return
	hurt = true
	if wait > 0:
		wait -= 1
		if wait == 0:
			healed += 1
		return
	for k in ROUNDS:
		grow()

# Fills in from the edges of the hole. Never on top of you.
func grow() -> void:
	var wide: int = world.W
	var body := you()
	var next := PackedInt32Array()
	var any := false
	for y in range(wall.position.y, wall.end.y):
		for x in range(wall.position.x, wall.end.x):
			var i := y * wide + x
			if world.cells[i] == world.ROCK or body.has_point(Vector2i(x, y)):
				continue
			any = true
			if randf() < CLOSES and (world.is_wall(world.cells[i - 1]) or world.is_wall(world.cells[i + 1]) \
					or world.is_wall(world.cells[i - wide]) or world.is_wall(world.cells[i + wide])):
				next.append(i)
	if any and next.is_empty():   # nothing to grow from
		next.append((wall.position.y + randi() % wall.size.y) * wide + wall.position.x + randi() % wall.size.x)
		if body.has_point(Vector2i(next[0] % wide, floori(float(next[0]) / wide))):
			return
	for i in next:
		world.cells[i] = world.ROCK
		if randf() < 0.05:
			mote(Vector2(i % wide, floori(float(i) / wide)))
	left += next.size()

# You're in the way, so out you go: back where you came from, or on, if you flew in.
func shove() -> void:
	var way := Vector2i(0, side) if flat else Vector2i(side, 0)
	if flat:
		world.vel.y = side * maxf(world.vel.y * side, 0.0)
	else:
		world.vel.x = side * maxf(world.vel.x * side, 0.0)
	for k in SHOVE:
		if not wall.intersects(you()):
			return
		var next := Rect2i(world.pos + way, Vector2i(world.PW, world.PH))
		var part := next.intersection(wall)
		if part.has_area():
			world.fill(part.position.x, part.position.y, part.size.x, part.size.y, world.EMPTY)
		if world.hits_stone(next.position):
			return
		world.pos = next.position

# Whole again, for when you come back into the room.
func whole() -> void:
	world.fill(wall.position.x, wall.position.y, wall.size.x, wall.size.y, world.ROCK)
	left = wall.get_area()
	hurt = false
	open = false
	wait = 0

func mote(at: Vector2) -> void:
	world.feathers.append({"at": at, "vel": Vector2(randf_range(-14, 14), randf_range(-30, 4)),
		"time": randf_range(0.2, 0.6), "color": VEIN.lightened(randf() * 0.5)})

# Threads of light run through it. They brighten while it heals, and you can see them
# hanging in the hole.
func draw(pen: CanvasItem) -> void:
	var beat := 0.5 + 0.5 * sin(world.ticks * 0.05)
	for y in range(wall.position.y, wall.end.y):
		for x in range(wall.position.x, wall.end.x):
			var a := absi((x * 2 + y + int(3.0 * sin(y * 0.35))) % 17)
			var b := absi((x - y * 2 + int(3.0 * sin(x * 0.4))) % 23)
			var there: bool = world.cells[y * world.W + x] == world.ROCK
			if a == 0 or b == 0:
				var pulse := 0.5 + 0.5 * sin((x + y) * 0.22 - world.ticks * (0.06 + 0.2 * glow))
				pen.draw_rect(Rect2(x, y, 1, 1), Color(VEIN.lightened(0.35 * pulse), (0.45 + 0.25 * beat * pulse + 0.3 * glow) * (1.0 if there else 0.45)))
			elif there:
				pen.draw_rect(Rect2(x, y, 1, 1), Color(0.30, 0.17, 0.52, 0.34))
