# A piece of you. A hit knocks it out and it drifts away: pull it back in with the purple
# portal and you're whole again. Miss it and you stay hurt, until you rest at a fire or
# knock another one out of the boss.
extends RefCounted

# Try changing these!
const LASTS := 7.0           # seconds until it's gone
const HERS_LASTS := 9.0      # and one you knocked out of the boss
const FREE := 0.7            # it can't be caught for this long, so you do have to go after it
const FLUNG := 190.0         # how fast it flies off
const DRAG := 2.4            # how soon it slows down
const REACH := 46.0          # how far away the purple portal can pull it from
const PULL := 420.0          # and how hard
const CAUGHT := 7.0          # this close to the portal, it's yours

var world
var at := Vector2.ZERO
var vel := Vector2.ZERO
var time := 0.0
var lasts := LASTS
var trail: Array[Vector2] = []

func _init(the_world, from: Vector2, way: Vector2, how_long := LASTS) -> void:
	world = the_world
	at = from
	vel = way * FLUNG
	lasts = how_long

# Says whether it's still there.
func update(dt: float) -> bool:
	time += dt
	vel -= vel * minf(DRAG * dt, 1.0)
	vel.y += (sin(time * 2.6) * 26.0 - 3.0) * dt
	if world.in_open > 0.5 and time > FREE:
		var gap: Vector2 = world.in_at + Vector2(0.5, 0.5) - at
		if gap.length() < CAUGHT:
			world.made_whole()
			return false
		if gap.length() < REACH:
			vel += gap.normalized() * PULL * dt
			vel = vel.limit_length(130.0)
	move(vel * dt)
	if world.is_grain(world.material(at)):
		vel.y = -40.0   # sand on top of it: it rises out
	if world.ticks % 3 == 0:
		trail.push_front(at)
		if trail.size() > 7:
			trail.pop_back()
	if time < lasts:
		return true
	for k in 14:
		world.feathers.append({"at": at, "vel": Vector2.from_angle(randf() * TAU) * randf_range(8, 45) + Vector2(0, -12),
			"time": randf_range(0.4, 1.1), "color": Color("a060ff").lightened(randf() * 0.5)})
	return false

# Bounces off stone, and never leaves the room.
func move(way: Vector2) -> void:
	for n in 2:
		var part := Vector2(way.x, 0) if n == 0 else Vector2(0, way.y)
		var next := at + part
		if next.x < 6 or next.y < 6 or next.x > world.W - 7 or next.y > world.H - 7 or world.is_hard(world.material(next + part.sign() * 3.0)):
			if n == 0:
				vel.x *= -0.6
			else:
				vel.y *= -0.6
		else:
			at = next

func draw(pen: CanvasItem) -> void:
	var left := lasts - time
	# Flickers faster and faster when it's nearly gone.
	if left < 2.5 and int(time * (18.0 if left < 1.0 else 9.0)) % 2 == 0:
		return
	var violet := Color("a060ff")
	for k in trail.size():
		pen.draw_rect(Rect2(trail[k].floor(), Vector2.ONE), Color(violet, 0.7 - k * 0.09))
	# A thread of sparks back to you: it's yours.
	var you: Vector2 = world.mouth()
	var far := at.distance_to(you)
	var n := int(far / 7.0)
	for k in range(1, n):
		var t := fposmod(k / float(n) - time * 14.0 / maxf(far, 1.0), 1.0)
		var spot := at.lerp(you, t) + (at - you).normalized().orthogonal() * sin(t * PI * 3.0 + time * 3.0) * 2.5
		pen.draw_rect(Rect2(spot.floor(), Vector2.ONE), Color(violet.lightened(0.3), 0.5 * (1.0 - t * 0.7)))
	var beat := 0.5 + 0.5 * sin(time * 7.0)
	var mid := at.floor()
	for ray in 4:
		var way := Vector2.RIGHT.rotated(ray * PI / 2.0)
		for k in range(1, 5 + int(beat * 2.0)):
			pen.draw_rect(Rect2(mid + way * k, Vector2.ONE), Color(violet.lightened(0.25), 1.0 - k * 0.15))
	pen.draw_rect(Rect2(mid - Vector2.ONE, Vector2(3, 3)), Color("d8b8ff"))
	pen.draw_rect(Rect2(mid, Vector2.ONE), Color.WHITE)
