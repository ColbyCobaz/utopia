# What the title screen and the pause menu have in common: how their buttons look, and the
# sound and full screen settings.
extends CanvasLayer

const Look := preload("res://look.gd")
const SETTINGS := "user://settings.cfg"

var world
var sound_button: Button
var screen_button: Button

func add_title(list: Control, text: String) -> void:
	var title := Label.new()
	title.text = text
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_font_override("font", Look.font())
	title.add_theme_color_override("font_color", Look.INK)
	list.add_child(title)
	list.add_child(ornament())

func ornament() -> Control:
	var line := Control.new()
	line.custom_minimum_size = Vector2(120, 9)
	line.draw.connect(func() -> void: Look.flourish(line, line.size / 2.0, 60))
	return line

func add_button(list: Control, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(110, 17)
	button.add_theme_font_size_override("font_size", 11)
	button.add_theme_font_override("font", Look.font())
	button.add_theme_color_override("font_color", Look.FAINT)
	button.add_theme_color_override("font_outline_color", Color(Look.SHADOW, 0.85))
	button.add_theme_constant_override("outline_size", 3)
	for state in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, Look.INK)
	for state in ["normal", "hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	# No boxes: a small diamond on each side of the one you're on.
	button.draw.connect(func() -> void:
		if button.has_focus():
			var wide := Look.font().get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x / 2.0 + 9.0
			for side: float in [-wide, wide]:
				var at := (button.size / 2.0 + Vector2(side, 0)).floor()
				for y in range(-2, 3):
					var w := 2 - absi(y)
					button.draw_rect(Rect2(at + Vector2(-w, y), Vector2(w * 2 + 1, 1)), Look.INK))
	button.mouse_entered.connect(func() -> void: button.grab_focus())   # only ever one picked
	button.pressed.connect(func() -> void:
		world.ears.play("pick")
		action.call())
	button.focus_entered.connect(func() -> void: world.ears.play("move"))
	list.add_child(button)
	return button

# Up from the first one goes to the last, and the other way round.
func join_ends(list: Control) -> void:
	var one: Control = list.get_children().filter(func(c: Node) -> bool: return c is Button).front()
	var last: Control = list.get_child(-1)
	one.focus_neighbor_top = one.get_path_to(last)
	last.focus_neighbor_bottom = last.get_path_to(one)

# --- Settings ---
func add_settings(list: Control) -> void:
	sound_button = add_button(list, "Sound", louder)
	screen_button = add_button(list, "Screen", func() -> void: go_full(not is_full()))
	name_settings()

func louder() -> void:
	world.ears.next_volume()
	name_settings()

func name_settings() -> void:
	sound_button.text = "Sound: off" if world.ears.volume <= 0.01 else "Sound: %d%%" % roundi(world.ears.volume * 100.0)
	screen_button.text = "Full screen: on" if is_full() else "Full screen: off"

static func is_full() -> bool:
	return DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]

func go_full(on: bool) -> void:
	set_full(on)
	if world.save.file != "":
		var saved := ConfigFile.new()
		saved.load(SETTINGS)
		saved.set_value("screen", "full", on)
		saved.save(SETTINGS)
	name_settings()

static func set_full(on: bool) -> void:
	if on != is_full():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)

# F11 or Alt+Enter, from anywhere.
func wants_full(event: InputEvent) -> bool:
	return event is InputEventKey and event.pressed and not event.echo \
		and (event.physical_keycode == KEY_F11 or event.physical_keycode == KEY_ENTER and event.alt_pressed)
