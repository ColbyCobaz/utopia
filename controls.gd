# Everything you press, on the keyboard and mouse or on an Xbox controller. The rest of the
# game asks here, so this is the one place to change a button. Whichever you touched last is
# the one in use: it decides how you aim, and which buttons the hints show.
extends RefCounted

# The controller. Try changing these!
const JUMP := JOY_BUTTON_A
const STICK := JOY_BUTTON_LEFT_SHOULDER     # hold and let go: put the cyan portal somewhere
const STIR := JOY_BUTTON_RIGHT_SHOULDER     # tap: next thing to shoot; hold: whirl up your pocket
const RECALL := [JOY_BUTTON_B, JOY_BUTTON_X]
const MAP := [JOY_BUTTON_Y, JOY_BUTTON_BACK]
const PAUSE := JOY_BUTTON_START
const SUCK := JOY_AXIS_TRIGGER_LEFT
const SHOOT := JOY_AXIS_TRIGGER_RIGHT
const HINTS := {"Q": "LB", "E": "RB", "F": "B", "M": "Y"}   # what to show instead of each key

const PULLED := 0.35         # how far a trigger has to go in
const WALK_FROM := 0.25      # how far you have to push the left stick to start walking...
const WALK_FULL := 0.70      # ...and to run
const DOWN_FROM := 0.60
const AIM_FROM := 0.45       # the right stick: less than this and your aim stays where it was
const AIM_NEAR := 24.0       # how far from you the aim is with a small push...
const AIM_FAR := 60.0        # ...and a full one
const MAP_SPEED := 150.0     # how fast the pointer moves over the map, in pixels a second
const RUMBLE := 0.35         # how hard it shakes in your hands (0 = never)

var world
var pad := false             # is the controller in use?
var device := 0
var aim_way := Vector2.RIGHT
var aim_reach := AIM_FAR
var pointer := Vector2(160, 90)   # on the open map
var map_was_open := false
var shook := 0

func _init(the_world) -> void:
	world = the_world
	# A picks things in the menus, and B goes back.
	add_to_menu("ui_accept", JOY_BUTTON_A)
	add_to_menu("ui_cancel", JOY_BUTTON_B)

func add_to_menu(action: String, button: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.device = -1   # any controller
	event.button_index = button
	if not InputMap.action_has_event(action, event):
		InputMap.action_add_event(action, event)

# Every event passes through here, to see what you're using.
func notice(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed or event is InputEventJoypadMotion and absf(event.axis_value) > 0.5:
		if not pad:
			aim_way = Vector2(1.0 if world.aim_point().x >= world.mouth().x else -1.0, 0.0)
		pad = true
		device = event.device
	elif event is InputEventKey and event.pressed or event is InputEventMouseButton and event.pressed \
			or event is InputEventMouseMotion and event.relative.length() > 3.0:
		pad = false
	else:
		return
	# In the menus, the arrow is only there while you use the mouse.
	if Input.mouse_mode == Input.MOUSE_MODE_HIDDEN and not pad:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and pad and (world.title != null or world.get_tree().paused):
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN

# --- The controller's own ---
func down_on(button: JoyButton) -> bool:
	return pad and Input.is_joy_button_pressed(device, button)

func any_of(buttons: Array) -> bool:
	return buttons.any(func(button: JoyButton) -> bool: return down_on(button))

func axis(which: JoyAxis) -> float:
	return Input.get_joy_axis(device, which) if pad else 0.0

func right_stick() -> Vector2:
	return Vector2(axis(JOY_AXIS_RIGHT_X), axis(JOY_AXIS_RIGHT_Y))

# Every tick.
func update(dt: float) -> void:
	if not pad:
		shook = world.shake
		return
	var push := right_stick()
	if world.map_open:
		if not map_was_open:   # starts where you are
			pointer = world.map_box(world.room).get_center()
		if push.length() > 0.2:
			pointer = (pointer + push * MAP_SPEED * dt).clamp(Vector2(10, 5), Vector2(310, 175))
	elif push.length() > AIM_FROM:
		aim_way = push.normalized()
		aim_reach = lerpf(AIM_NEAR, AIM_FAR, clampf((push.length() - AIM_FROM) / (0.95 - AIM_FROM), 0.0, 1.0))
	else:
		aim_reach = AIM_FAR   # let go, and your aim stays the way it was
	map_was_open = world.map_open
	if RUMBLE > 0.0 and world.shake > shook + 2:
		var hard := clampf(world.shake / 16.0, 0.2, 1.0) * RUMBLE
		Input.start_joy_vibration(device, hard, hard * 0.6, 0.05 + world.shake * 0.012)
	shook = world.shake

# --- What you want to do ---
func aim() -> Vector2:
	if world.map_open:
		return Vector2(world.view) + pointer
	return world.mouth() + aim_way * aim_reach

func walk() -> float:
	var keys := float(held(KEY_D) or held(KEY_RIGHT)) - float(held(KEY_A) or held(KEY_LEFT))
	var cross := float(down_on(JOY_BUTTON_DPAD_RIGHT)) - float(down_on(JOY_BUTTON_DPAD_LEFT))
	var stick := axis(JOY_AXIS_LEFT_X)
	stick = signf(stick) * clampf((absf(stick) - WALK_FROM) / (WALK_FULL - WALK_FROM), 0.0, 1.0)
	return clampf(keys + cross + stick, -1.0, 1.0)

func up() -> bool:
	return held(KEY_W) or held(KEY_UP) or down_on(JOY_BUTTON_DPAD_UP) or axis(JOY_AXIS_LEFT_Y) < -DOWN_FROM

func down() -> bool:
	return held(KEY_S) or held(KEY_DOWN) or down_on(JOY_BUTTON_DPAD_DOWN) or axis(JOY_AXIS_LEFT_Y) > DOWN_FROM

func jump() -> bool:
	return held(KEY_SPACE) or held(KEY_W) or held(KEY_UP) or held(KEY_ENTER) or held(KEY_KP_ENTER) \
		or (down_on(JUMP) and not world.map_open)

func suck() -> bool:
	return Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or axis(SUCK) > PULLED

func shoot() -> bool:
	return Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or axis(SHOOT) > PULLED

func stick_portal() -> bool:
	return held(KEY_Q) or down_on(STICK)

func recall() -> bool:
	return held(KEY_F) or any_of(RECALL)

func stir() -> bool:
	return held(KEY_E) or down_on(STIR)

func open_map() -> bool:
	return held(KEY_M) or any_of(MAP)

# For testing, while you fly through walls.
func fly() -> Vector2:
	var up_down := float(down()) - float(up() or held(KEY_SPACE) or down_on(JUMP))
	return Vector2(walk(), up_down).limit_length(1.0)

func hurry() -> bool:
	return held(KEY_SHIFT) or down_on(JOY_BUTTON_LEFT_STICK)

# Picks a place on the open map.
func pick() -> bool:
	return suck() or down_on(JUMP)

func held(key: Key) -> bool:
	return Input.is_physical_key_pressed(key)

# What to draw for a hint.
func hint(key: String) -> String:
	return HINTS.get(key, key) if pad else key
