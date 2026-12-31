# The pause menu. Escape opens and closes it; the game is frozen while it's up.
extends "res://menu.gd"

var resume_button: Button
var main_page: VBoxContainer
var places_page: VBoxContainer
var places := {}  # room -> its button

func _init(the_world) -> void:
	world = the_world
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS  # keeps working while the game is paused
	visible = false

func _ready() -> void:
	# The controller ran out of battery, or came loose.
	Input.joy_connection_changed.connect(func(device: int, on: bool) -> void:
		if not on and world.controls.pad and device == world.controls.device and world.title == null and not visible:
			open())
	var shade := ColorRect.new()
	shade.color = Color(0.13, 0.08, 0.09, 0.80)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 2)
	center.add_child(list)
	add_title(list, "Paused")
	resume_button = add_button(list, "Resume", close)
	add_button(list, "Restart room", restart_room)
	add_settings(list)
	if world.cheats:
		add_button(list, "Teleport", show_places)
	add_button(list, "Save and leave", leave)
	join_ends(list)
	main_page = list
	# The teleport list, in place of the first page. Only for testing.
	places_page = VBoxContainer.new()
	places_page.add_theme_constant_override("separation", 6)
	places_page.visible = false
	center.add_child(places_page)
	add_title(places_page, "Teleport to")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	places_page.add_child(grid)
	for at: Vector2i in world.map.ARRIVE:
		places[at] = add_button(grid, world.Map.NAMES[at], go.bind(at))
	add_button(places_page, "Watch the opening", watch)
	add_button(places_page, "Back", show_main)

# Menu opens and closes it on a controller, and B goes back.
func on_pad(event: InputEvent) -> bool:
	if not event is InputEventJoypadButton or not event.pressed or world.title != null:
		return false
	return event.button_index == world.Controls.PAUSE or (visible and event.button_index == JOY_BUTTON_B)

func _input(event: InputEvent) -> void:
	world.controls.notice(event)
	if wants_full(event):
		go_full(not is_full())
		get_viewport().set_input_as_handled()
	elif on_pad(event) or event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE and world.title == null:
		if world.rings.choosing and not visible:
			world.rings.cancel()
		elif not visible and world.rings.going():
			pass   # not halfway there
		elif not visible:
			open()
		elif places_page.visible:
			show_main()
		else:
			close()
		get_viewport().set_input_as_handled()

func show_places() -> void:
	main_page.visible = false
	places_page.visible = true
	places[world.room].grab_focus()

func show_main() -> void:
	places_page.visible = false
	main_page.visible = true
	resume_button.grab_focus()

func go(at: Vector2i) -> void:
	world.teleport(at)
	close()

# Plays the opening again, without touching your save.
func watch() -> void:
	if world.testing():
		world.stop_testing()
	world.teleport(world.Map.START_ROOM)
	world.play_intro()
	close()

func open() -> void:
	name_settings()
	visible = true
	get_tree().paused = true
	world.hold_mouse(false)
	show_main()  # picks Resume, so the arrow keys and Enter work too

func close() -> void:
	visible = false
	get_tree().paused = false
	world.let_go()   # the click or key that picked this isn't for the game
	world.hold_mouse(true)

# Puts the room's sand, water and creatures back, and you where you came in.
func restart_room() -> void:
	if world.death == null and world.unlock == null and world.ending == null and world.intro == null:
		world.build_room()
	close()

# Back to the title screen. Everything that lasts is saved already.
func leave() -> void:
	world.save.write_now()
	get_tree().paused = false
	get_tree().reload_current_scene()
