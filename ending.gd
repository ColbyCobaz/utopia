# The end of the demo. You come out at the edge of everything, and see where it all went.
# One of them is still there. The ring in its chest never closed.
extends RefCounted

const LOOK := 60          # when each part starts, in ticks
const HUSH := 250         # the sand stops falling
const WAKE := 330         # it opens its eyes
const TURN := 450         # the sand starts to come your way
const WHITE := 640
const TITLE := 740
const CAN_LEAVE := 860

var world
var time := 0
var out := 0

func _init(the_world) -> void:
	world = the_world

# Returns true once you press something at the end.
func update(pressed: bool) -> bool:
	time += 1
	if time == HUSH or time == WAKE:
		world.thump(18)
	if time > TURN and time < WHITE and time % 9 == 0:
		world.thump(6)
	if out == 0 and time > CAN_LEAVE and pressed:
		out = 1
	out += int(out > 0)
	return out > 30

func eyes() -> float:
	return smoothstep(WAKE, WAKE + 50, time)

# How fast the sand out there falls (below zero: toward you).
func flow() -> float:
	return 1.0 - smoothstep(HUSH, HUSH + 40, time) - 1.6 * smoothstep(TURN, TURN + 90, time)

func draw() -> void:
	var pen: CanvasItem = world.pen
	var dark := smoothstep(WHITE, TITLE - 20, time)
	if dark > 0.0:
		pen.draw_rect(Rect2(Vector2(world.view) - Vector2(4, 4), Vector2(world.SCREEN) + Vector2(8, 8)), Color(0.03, 0.01, 0.06, dark))
	# The ring closes round you.
	if time > TURN:
		var r := lerpf(210.0, 9.0, smoothstep(TURN, TITLE, time))
		for turn in int(r * 4.0):
			var way := Vector2.from_angle(turn * TAU / (r * 4.0) + time * 0.02)
			pen.draw_rect(Rect2((world.mouth() + way * r).floor(), Vector2.ONE), Color(world.IN_COLOR.lightened(0.3), 0.8 * (1.0 - smoothstep(TITLE, TITLE + 30, time))))
	if time > TITLE:
		var show := smoothstep(TITLE, TITLE + 70, time) * (1.0 - out / 30.0)
		var corner := Vector2(world.view)
		world.Look.write(pen, corner + Vector2(0, 88), "Utopia", world.SCREEN.x, 26, Color(world.Look.INK, show))
		world.Look.flourish(pen, corner + Vector2(world.SCREEN.x / 2.0, 100), 70, show)
		world.Look.write(pen, corner + Vector2(0, 122), "Thank you for playing the demo", world.SCREEN.x, 10, Color(world.Look.FAINT, show * smoothstep(TITLE + 60, TITLE + 120, time)))
