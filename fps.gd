# Frames per second, in the top right corner, to spot when the game slows down.
# The small number under it is the worst moment of the last few seconds.
# F3 hides and shows it. It starts hidden in the finished game, and on when run from Godot.
extends CanvasLayer

const Look := preload("res://look.gd")
const EVERY := 0.25    # seconds between changes of the numbers, so you can read them
const REMEMBER := 3.0  # how long a dip stays on screen
const GOOD := 55       # below this it turns yellow
const BAD := 40        # and below this red
const YELLOW := Color("ffc861")
const RED := Color("ff6a5a")

static var on := OS.is_debug_build()  # stays as you left it when the level starts over

var pen := Control.new()
var last := 0         # when the last frame was, in microseconds
var frames := 0       # since the numbers last changed
var since := 0.0
var slowest := 0.0    # longest frame since then
var dips: Array[float] = []  # the longest frame of each of the last few stretches
var now := 0
var low := 0

func _init() -> void:
	layer = 20  # over the menus too
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = on
	pen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pen.draw.connect(draw_numbers)
	add_child(pen)

# Goes by the real clock: the time Godot hands out is smoothed, which would hide dips.
func _process(_dt: float) -> void:
	var clock := Time.get_ticks_usec()
	if last > 0:
		count((clock - last) / 1e6)
	last = clock

func count(took: float) -> void:
	frames += 1
	since += took
	slowest = maxf(slowest, took)
	if since < EVERY:
		return
	dips.append(slowest)
	if dips.size() > int(REMEMBER / EVERY):
		dips.pop_front()
	now = roundi(frames / since)
	low = mini(now, roundi(1.0 / dips.max()))
	frames = 0
	since = 0.0
	slowest = 0.0
	pen.queue_redraw()

func shade(rate: int, fine: Color) -> Color:
	return RED if rate < BAD else YELLOW if rate < GOOD else fine

func draw_numbers() -> void:
	if now == 0:
		return
	var right := pen.get_viewport_rect().size.x
	write(Vector2(right - 4, 10), "%d fps" % now, shade(now, Look.INK))
	write(Vector2(right - 4, 19), "low %d" % low, shade(low, Look.FAINT))

func write(end: Vector2, text: String, color: Color) -> void:
	var wide := Look.font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	Look.write(pen, (end - Vector2(wide, 0)).floor(), text, -1, 8, color)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F3:
		flip()

func flip() -> void:
	on = not on
	visible = on
