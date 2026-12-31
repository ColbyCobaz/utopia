# Stepping through a portal: the violet one swallows you, for a moment you can be seen
# tumbling about in your own pocket (the round window in the corner), and the cyan one
# spits you out.
extends RefCounted

const LASTS := 7           # ticks (60 = one second)
const SPIT_OUT := 2        # how long the cyan one takes to let you out
const TURNS := 0.6         # how far round you tumble in there
const GLASS := 12.5        # how big the window is

var world
var from: Vector2
var to: Vector2
var spot: Vector2i         # where you'll stand
var vel: Vector2           # and how fast you'll come out
var time := 0
var ride = null            # set if you went in charged (ride.gd)
var picture: Image         # what you look like; hero.gd keeps it up to date
var corner := Vector2i.ZERO

func _init(the_world, start: Vector2, out_spot: Vector2i, out_vel: Vector2) -> void:
	world = the_world
	from = start
	to = world.placed_at
	spot = out_spot
	vel = out_vel

# Returns true once you're out.
func update() -> bool:
	time += 1
	return time >= LASTS

# What the camera follows, so it glides from one portal to the other.
func middle() -> Vector2:
	return from.lerp(to, smoothstep(0.0, 1.0, float(time) / LASTS))

# In the world: you grow out of the cyan one. (swallow.gd shows you going into the violet one.)
func draw() -> void:
	if time > LASTS - SPIT_OUT:
		var t := float(time - LASTS + SPIT_OUT) / SPIT_OUT
		draw_you(world.pen, to.lerp(Vector2(spot) + Vector2(world.PW, world.PH) / 2.0, t), 0.0, 0.3 + 0.7 * t, 99.0, to, Color.WHITE)

# In the round window: in at the top, tumbling across, and gone again.
func draw_in_pocket(pen: CanvasItem, window: Vector2) -> void:
	var t := float(time) / LASTS
	var way := 1.0 if to.x >= from.x else -1.0
	var at := window + Vector2(lerpf(-5.0, 5.0, t) * way, -5.0 + 9.0 * t * t)
	var size := 0.95 * minf(minf(t * 5.0 + 0.5, (1.0 - t) * 5.0 + 0.2), 1.0)
	draw_you(pen, at, TAU * TURNS * t * way, size, GLASS, window, Color(1.12, 1.12, 1.12))

# You, turned and shrunk, but only inside this circle.
func draw_you(pen: CanvasItem, at: Vector2, turned: float, size: float, circle: float, center: Vector2, tint: Color) -> void:
	if picture == null or size < 0.15:
		return
	var body := Vector2(corner) + Vector2(world.PW, world.PH) / 2.0
	for y in range(-14, 15):
		for x in range(-14, 15):
			var there := at.floor() + Vector2(x, y)
			if there.distance_to(center) > circle:
				continue
			var source := Vector2i((body + (Vector2(x, y) + Vector2(0.5, 0.5)).rotated(-turned) / size).floor())
			if not Rect2i(corner - Vector2i(4, 5), Vector2i(17, 21)).has_point(source):
				continue
			var color := picture.get_pixelv(source)
			if color.a > 0.5:
				pen.draw_rect(Rect2(there, Vector2.ONE), Color(color * tint, tint.a))
