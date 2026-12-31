# Finding something: everything stops, the room goes dark around you, and light gathers and
# bursts. No words: the wall behind you shows how it works (signs.gd).
extends RefCounted

# When each part starts, in ticks (60 = one second).
const BURST := 44
const CAN_SKIP := 50     # from here a fresh jump or click closes it
const DONE := 80         # it closes by itself after this

const DIM := 0.62        # how dark the room gets
const SPARKS := 14

# The color each one shines in.
const GIFTS := {"can_charge": Color("ffc95e"), "has_sticky": Color("57d8ff"), "has_map": Color("f0d890"), "can_step": Color("b06cff")}

var world
var gift: Color
var time := 0
var closing := 0

func _init(the_world, what := "has_sticky") -> void:
	world = the_world
	gift = GIFTS[what]

# Returns true once you're back in control.
func update(pressed: bool) -> bool:
	time += 1
	if time == BURST:
		world.shake = 10
	if closing == 0 and ((time > CAN_SKIP and pressed) or time > DONE):
		closing = 1
	if closing > 0:
		closing += 1
	return closing > 14

func draw() -> void:
	var pen: CanvasItem = world.pen
	var center := (Vector2(world.pos) + Vector2(world.PW, world.PH) / 2.0).floor()
	var fade := minf(time / 26.0, 1.0) * (1.0 - closing / 15.0)
	# Dark, except for a pool of light round you.
	var x: int = world.view.x - 2
	var end: int = world.view.x + world.SCREEN.x + 2
	for y in range(world.view.y - 2, world.view.y + world.SCREEN.y + 2):
		for ring in 3:
			var radius := 30.0 + ring * 12.0
			var dy := absf(y - center.y)
			var half := floorf(sqrt(radius * radius - dy * dy)) if dy < radius else 0.0
			var shade := Color(0.03, 0.02, 0.06, DIM * fade * 0.45)
			pen.draw_rect(Rect2(x, y, center.x - half - x, 1), shade)
			pen.draw_rect(Rect2(center.x + half, y, end - center.x - half, 1), shade)
	var cyan := gift
	if time < BURST:
		var t := float(time) / BURST
		for k in SPARKS:
			# Each spark spirals in, a little after the one before.
			var own := clampf(t * 1.5 - k * 0.5 / SPARKS, 0.0, 1.0)
			if own > 0.0 and own < 1.0:
				var at := center + Vector2.from_angle(k * TAU / SPARKS + own * 4.0) * 46.0 * (1.0 - own * own)
				pen.draw_rect(Rect2(at.floor(), Vector2(2, 2) if own > 0.5 else Vector2.ONE), cyan.lerp(Color.WHITE, own))
		hoop(center, 5.0 + 9.0 * (1.0 - t), Color(cyan, t))
	else:
		var t := minf(float(time - BURST) / 26.0, 1.0)
		var out := 1.0 - pow(1.0 - t, 3.0)
		hoop(center, 10.0 + 70.0 * out, Color(Color.WHITE.lerp(cyan, t), 1.0 - t))
		hoop(center, 6.0 + 44.0 * out, Color(cyan, 1.0 - t))

func hoop(center: Vector2, radius: float, color: Color) -> void:
	var dots := int(radius * 5.0)
	for k in dots:
		world.pen.draw_rect(Rect2((center + Vector2.from_angle(k * TAU / dots) * radius).floor(), Vector2.ONE), color)
