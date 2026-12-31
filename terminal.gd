# A place to type commands, for testing. The ` key (left of 1) opens and closes it, and the
# game waits meanwhile. Only there where the cheats are: not in the finished game.
# To add a command: write a function below, and give it a line in COMMANDS.
extends CanvasLayer

const Look := preload("res://look.gd")
const COMMANDS := {
	"fly": "fly through walls, and nothing hurts you",
	"go": "go <room>, like: go kiln",
	"give": "give charge, stick, step, map or all",
	"fps": "show or hide the fps counter",
	"help": "this list"}
const ALSO := {"noclip": "fly", "tp": "go", "teleport": "go", "?": "help"}   # other names for the same
const GIFTS := {"charge": "can_charge", "stick": "has_sticky", "step": "can_step", "map": "has_map"}
const LINES := 8        # how much of what was said stays on screen
const TALL := 104.0

static var said: Array[String] = ["Type a command and press Enter. Try: help"]
static var typed: Array[String] = []   # Up and Down go back through these

var world
var words := Label.new()
var line := LineEdit.new()
var back := 0            # how far back you are in what you typed

func _init(the_world) -> void:
	world = the_world
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

func _ready() -> void:
	var shade := ColorRect.new()
	shade.color = Look.PANEL
	shade.set_anchors_preset(Control.PRESET_TOP_WIDE)
	shade.custom_minimum_size.y = TALL
	add_child(shade)
	for part: Control in [words, line]:
		part.add_theme_font_override("font", Look.font())
		part.add_theme_font_size_override("font_size", 8)
		add_child(part)
	words.position = Vector2(8, 4)
	words.size = Vector2(304, TALL - 22)
	words.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	words.add_theme_constant_override("line_spacing", 0)
	words.add_theme_color_override("font_color", Look.FAINT)
	line.position = Vector2(8, TALL - 16)
	line.size = Vector2(304, 12)
	line.placeholder_text = "fly"
	line.context_menu_enabled = false
	line.keep_editing_on_text_submit = true
	line.caret_blink = true
	line.add_theme_color_override("font_color", Look.INK)
	line.add_theme_color_override("font_placeholder_color", Color(Look.FAINT, 0.4))
	line.add_theme_color_override("caret_color", Look.INK)
	for state in ["normal", "focus", "read_only"]:
		line.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	line.text_submitted.connect(enter)

func _input(event: InputEvent) -> void:
	if visible and event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()   # the pause menu stays out of it
	if not event is InputEventKey or not event.pressed:
		return
	var key: Key = event.physical_keycode
	if key == KEY_QUOTELEFT and not event.echo:
		if visible:
			close()
		elif can_open():
			open()
	elif visible and key == KEY_ESCAPE:
		close()
	elif visible and (key == KEY_UP or key == KEY_DOWN):
		look_back(1 if key == KEY_UP else -1)
	else:
		return
	get_viewport().set_input_as_handled()

# Not in the middle of a scene.
func can_open() -> bool:
	return world.title == null and world.death == null and world.unlock == null and not world.rings.busy() and world.ending == null and not get_tree().paused

func open() -> void:
	visible = true
	back = 0
	line.clear()
	show_said()
	get_tree().paused = true
	line.grab_focus()
	line.edit()

func close() -> void:
	visible = false
	line.release_focus()
	get_tree().paused = false
	world.let_go()   # what you were typing isn't for the game

func look_back(way: int) -> void:
	back = clampi(back + way, 0, typed.size())
	line.text = typed[-back] if back > 0 else ""
	line.caret_column = line.text.length()

func say(text: String) -> void:
	said.append(text)
	show_said()

func show_said() -> void:
	while said.size() > LINES:
		said.pop_front()
	words.text = "\n".join(said)

func enter(text: String) -> void:
	text = text.strip_edges().to_lower()
	line.clear()
	back = 0
	if text == "":
		return
	if typed.is_empty() or typed[-1] != text:
		typed.append(text)
	say("> " + text)
	var what := text.get_slice(" ", 0)
	var rest := text.substr(what.length()).strip_edges()
	what = ALSO.get(what, what)
	if not COMMANDS.has(what):
		say("There is no \"%s\". Try: help" % what)
		return
	call("do_" + what, rest)

# --- The commands. Each gets whatever you typed after its name. ---
func do_help(_rest: String) -> void:
	for what: String in COMMANDS:
		say("%s:  %s" % [what, COMMANDS[what]])

func do_fly(_rest: String) -> void:
	world.stop_intro()
	world.fly(not world.flying)
	say("Flying. WASD to move, hold Shift to go faster." if world.flying else "Back on your feet.")
	tell(said[-1])
	close()

func do_go(rest: String) -> void:
	for at: Vector2i in world.map.ARRIVE:
		var room: String = world.Map.NAMES[at]
		if rest != "" and room.to_lower().contains(rest):
			world.teleport(at)
			say(room)
			close()
			return
	var names: Array = world.map.ARRIVE.keys().map(func(at: Vector2i) -> String:
		return world.Map.NAMES[at].trim_prefix("The ").get_slice(" ", 0).to_lower())
	say("Which room? " + ", ".join(names.slice(0, 7)))
	say("Or: " + ", ".join(names.slice(7)))

func do_give(rest: String) -> void:
	if rest != "all" and not GIFTS.has(rest):
		say("Give what? charge, stick, step, map or all")
		return
	for gift: String in GIFTS:
		if rest == "all" or rest == gift:
			world.set(GIFTS[gift], true)
	world.save.due = true
	say("You have it.")

func do_fps(_rest: String) -> void:
	world.fps.flip()
	say("Done.")

func tell(text: String) -> void:
	world.message = text
	world.message_time = 4.0
