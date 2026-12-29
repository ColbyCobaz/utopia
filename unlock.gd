# Finding the sticky portal: everything stops, the room goes dark around you,
# cyan rings gather and burst, and a card says what you can do now.
extends RefCounted

# When each part starts, in ticks (60 = one second).
const BURST := 44
const CARD := 58
const CAN_SKIP := 90     # from here a fresh jump or click closes it
const DONE := 420        # it closes by itself after this

const DIM := 0.62        # how dark the room gets
const SPARKS := 14

# What each one is called, how to use it, and its color. %s is the button.
const GIFTS := {
	"can_charge": ["Whirling Pocket", "Hold  %s,  let go", "E", Color("ffc95e")],
	"has_sticky": ["Sticky Portal", "Hold  %s,  let go", "Q", Color("57d8ff")],
	"can_step": ["The Way Through", "Step into the purple portal", "", Color("b06cff")]}

var world
var gift: Array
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
	var cyan: Color = gift[3]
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
	if time >= CARD:
		draw_card(pen, center, minf((time - CARD) / 14.0, 1.0) * (1.0 - closing / 15.0))

func draw_card(pen: CanvasItem, center: Vector2, show: float) -> void:
	# On whichever half of the screen you aren't.
	var top := 34.0 if center.y - world.view.y > world.SCREEN.y / 2.0 else 104.0
	var box := Rect2(world.view.x + 62, world.view.y + top, 196, 48)
	world.Look.panel(pen, box.grow(3), show)
	line(pen, box, 14, gift[0], 11, Color(gift[3], show))
	line(pen, box, 34, gift[1] % world.controls.hint(gift[2]) if gift[2] != "" else gift[1], 10, Color(world.Look.INK, show))

func line(pen: CanvasItem, box: Rect2, down: float, text: String, size: int, color: Color) -> void:
	world.Look.write(pen, box.position + Vector2(0, down), text, box.size.x, size, color)

func hoop(center: Vector2, radius: float, color: Color) -> void:
	var dots := int(radius * 5.0)
	for k in dots:
		world.pen.draw_rect(Rect2((center + Vector2.from_angle(k * TAU / dots) * radius).floor(), Vector2.ONE), color)
