# The title screen: the great doors in the evening, with the desert going on as usual in
# front of them. The O is a portal, and it's always hungry.
extends "res://menu.gd"

# Try changing these!
const NAME := "UTOPIA"
const SIZE := 42             # how tall the letters are
const APART := 5.0           # the gap between them
const LINE := 62.0           # how far down the screen they stand
const RING := 13.0           # how big the O is
const PULL := 64.0           # grains this close to it get drawn in
const GRAINS := 46
const FADE := 40.0           # ticks to black before the game starts
const LOOK_AT := Vector2(330, 264)   # what the camera looks at in the first room
const FROM := Vector2(0, -46)        # and how far off it starts

var pen: Node2D
var list: VBoxContainer
var first: Button
var new_button: Button
var sure := false            # starting over wipes your save, so it takes two clicks
var has_save := false
var time := 0
var leaving := 0             # ticks since you picked something
var then := Callable()
var grains: Array[Dictionary] = []
var spots := PackedFloat32Array()   # where each letter goes, from the left
var ring_at := Vector2.ZERO

func _init(the_world, saved: bool) -> void:
	world = the_world
	has_save = saved
	layer = 5

func _ready() -> void:
	pen = Node2D.new()
	pen.draw.connect(draw)
	add_child(pen)
	measure()
	for k in GRAINS:
		grains.append({})
		new_grain(grains[k])
		grains[k].at.x = randf_range(0, world.SCREEN.x)
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 0)
	list.position = Vector2(world.SCREEN.x / 2.0 - 60, 88)
	list.custom_minimum_size = Vector2(120, 0)
	add_child(list)
	if has_save:
		first = add_button(list, "Continue", pick.bind(world.carry_on))
	new_button = add_button(list, "New game", start_over)
	if first == null:
		first = new_button
	add_settings(list)
	add_button(list, "Quit", pick.bind(quit))
	join_ends(list)
	new_button.focus_exited.connect(calm_down)
	list.modulate.a = 0.0
	first.grab_focus()

func calm_down() -> void:
	sure = false
	new_button.text = "New game"

func start_over() -> void:
	if has_save and not sure:
		sure = true
		new_button.text = "Erase your save?"
		return
	pick(world.begin)

# Fades to black first.
func pick(what: Callable) -> void:
	if leaving > 0:
		return
	then = what
	leaving = 1
	world.hold_mouse(true)
	for button in list.get_children():
		button.disabled = true

func quit() -> void:
	get_tree().quit()

func _input(event: InputEvent) -> void:
	if wants_full(event):
		go_full(not is_full())
		get_viewport().set_input_as_handled()

# Where the camera looks: it comes down slowly from the evening sky.
func view_of() -> Vector2:
	var t := clampf(time / 260.0, 0.0, 1.0)
	return LOOK_AT + FROM * pow(1.0 - t, 3.0)

# Every tick.
func update() -> void:
	time += 1
	list.modulate.a = clampf((time - 50) / 40.0, 0.0, 1.0)
	for grain in grains:
		blow(grain)
	if leaving > 0:
		leaving += 1
		if leaving > FADE + 4:
			then.call()
	pen.queue_redraw()

# --- The name ---
func measure() -> void:
	var font := Look.font()
	var wide := 0.0
	for letter in NAME:
		spots.append(wide)
		wide += (RING * 2.0 + 1.0 if letter == "O" else font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x) + APART
	var left := floorf((world.SCREEN.x - wide + APART) / 2.0)
	for k in spots.size():
		spots[k] += left
		if NAME[k] == "O":
			ring_at = Vector2(floorf(spots[k] + RING), LINE - 14.0)

# --- Sand on the wind, and what becomes of it ---
func new_grain(grain: Dictionary) -> void:
	grain.at = Vector2(-4.0, randf_range(14, 96))
	grain.vel = Vector2(randf_range(22, 46), 0)
	grain.drift = randf() * TAU
	grain.color = [Color("ffe09a"), Color("e8b256"), Color("c08a4a")].pick_random()

func blow(grain: Dictionary) -> void:
	var gap: Vector2 = ring_at - grain.at
	var far := gap.length()
	if far < 4.0 or grain.at.x > world.SCREEN.x + 6.0:
		new_grain(grain)
		return
	var wind := Vector2(34.0, sin(time * 0.03 + grain.drift) * 9.0)
	grain.vel = grain.vel.lerp(wind, 0.02)
	if far < PULL:
		var to := gap / far
		grain.vel += (to + to.orthogonal() * 0.9) * (1.0 - far / PULL) * 9.0
		grain.vel = grain.vel.limit_length(95.0)
	grain.at += grain.vel / 60.0

func draw() -> void:
	var clear := clampf((time - 12) / 50.0, 0.0, 1.0)
	var font := Look.font()
	# The evening gets a little darker behind the words.
	for y in 180:
		var dark := 0.18 * smoothstep(0.0, 40.0, y) * smoothstep(180.0, 120.0, y)
		pen.draw_rect(Rect2(0, y, world.SCREEN.x, 1), Color(0.05, 0.03, 0.07, dark * clear))
	draw_ring(clear)
	for grain in grains:
		var tail: Vector2 = grain.at - grain.vel / 40.0
		pen.draw_rect(Rect2(tail.floor(), Vector2.ONE), Color(grain.color, 0.35 * clear))
		pen.draw_rect(Rect2(grain.at.floor(), Vector2.ONE), Color(grain.color, 0.9 * clear))
	for k in NAME.length():
		if NAME[k] == "O":
			continue
		var at := Vector2(floorf(spots[k]), LINE)
		pen.draw_string_outline(font, at, NAME[k], HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, 4, Color(Look.SHADOW, 0.9 * clear))
		pen.draw_string(font, at + Vector2(1, 1), NAME[k], HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, Color(Color("a08058"), clear))
		pen.draw_string(font, at, NAME[k], HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, Color(Look.INK, clear))
	Look.flourish(pen, Vector2(world.SCREEN.x / 2.0, LINE + 14), 92, clear)
	if leaving > 0 or time < 40:
		var black := leaving / FADE if leaving > 0 else 1.0 - time / 40.0
		pen.draw_rect(Rect2(Vector2.ZERO, world.SCREEN), Color(0.02, 0.01, 0.02, clampf(black, 0.0, 1.0)))
		list.modulate.a = minf(list.modulate.a, 1.0 - clampf(black, 0.0, 1.0))

# The purple portal, slowly turning.
func draw_ring(clear: float) -> void:
	var violet: Color = world.IN_COLOR
	var r := RING + 0.4 * sin(time * 0.05)
	for y in range(-17, 18):
		for x in range(-17, 18):
			var way := Vector2(x, y)
			var far := way.length()
			if far > r + 2.6:
				continue
			var turn := way.angle() - time * 0.03
			var color := Color(violet, 0.0)
			if far > r + 0.6:
				color = Color(Look.SHADOW, 0.8)
			elif far > r - 2.6:
				# Brighter where the light runs round it.
				var hot := pow(0.5 + 0.5 * sin(turn * 2.0), 2.0)
				color = violet.darkened(0.15).lerp(violet.lightened(0.6), hot)
			else:
				# Two arms winding in to the dark.
				var arm := sin(turn * 2.0 + far * 0.75 - time * 0.05)
				color = Color("0c0518").lerp(Color("4a2690"), clampf(arm, 0.0, 1.0) * far / r)
			pen.draw_rect(Rect2(ring_at + way, Vector2.ONE), Color(color, color.a * clear))
