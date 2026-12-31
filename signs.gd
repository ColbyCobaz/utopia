# The old paint on the walls still has a little magic in it. Come close, and the rings and
# the gold in some of the pictures (relics.gd) start to glimmer. That's all they'll tell you.
extends RefCounted

const RING := Color("a07cff")
const CYAN := Color("7fd0e8")
const GOLD := Color("ffd27a")
const NEAR := 110.0        # how close you have to be

# Where: the middle, how wide, and the color.
const GLINTS := {
	Vector2i(3, 2): [[Vector2(173, 149), 5.0, CYAN]],
	Vector2i(5, 2): [[Vector2(190, 397), 8.0, GOLD]],
	Vector2i(5, 3): [[Vector2(382, 417), 6.0, RING], [Vector2(412, 404), 6.0, CYAN]],
	Vector2i(7, 4): [[Vector2(533, 172), 5.0, CYAN], [Vector2(552, 166), 4.0, GOLD]],
	Vector2i(8, 4): [[Vector2(63, 172), 5.0, CYAN], [Vector2(49, 166), 3.0, GOLD]]}

var world
var glow := 0.0

func _init(the_world) -> void:
	world = the_world

func draw(pen: Node2D) -> void:
	if not world.use_map or world.testing():
		return
	var close := false
	for glint: Array in GLINTS.get(world.room, []):
		close = close or glint[0].distance_to(world.mouth()) < NEAR
		for k in 10:
			# Each spark comes and goes at its own pace.
			var bright := maxf(sin(world.ticks * 0.035 + k * 2.4), 0.0) * glow
			var spot: Vector2 = glint[0] + Vector2.from_angle(k * TAU / 10.0) * glint[1]
			if bright > 0.05:
				pen.draw_rect(Rect2(spot.floor(), Vector2.ONE), Color(glint[2], 0.75 * bright))
	glow = move_toward(glow, 1.0 if close else 0.0, 0.02)

func lights(add: Callable) -> void:
	for glint: Array in GLINTS.get(world.room, []):
		add.call(glint[0], 34.0, 0.24 + 0.20 * glow, glint[2])
