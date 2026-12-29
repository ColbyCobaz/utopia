# The pocket dimension on your screen: a round window you can look into. If you
# carry more than one thing, a small charm on its ring shows which one is loaded.
# It only shows what world.gd keeps count of; it changes nothing.
extends Node2D

const Bird := preload("res://bird.gd")
const Ember := preload("res://ember.gd")
const Spike := preload("res://spike.gd")

const PLACE := Vector2(24, 25)    # the middle of the window
const FADED := 0.35               # how see-through it gets when you're behind it
const POP_TICKS := 45.0           # how long the charm shows over your head after a switch
const DARK := Color("2a1a1e")
const BRASS := Color("f3e6cd")
const OLD_BRASS := Color("a08672")

# Small pictures, one letter per pixel: light, middle and dark.
const CHARMS := {
	"sand": [
		".......",
		"...a...",
		"..aab..",
		".aabbb.",
		"abbbbcc"],
	"wet": [
		"..bb...",
		".abbbb.",
		"abbcbbb",
		"bbbbbcb",
		".bcbbb."],
	"water": [
		"...a...",
		"..abb..",
		".abbbc.",
		".abbbc.",
		"..bcc.."],
	"fire": [
		"...a...",
		"..ab...",
		"..abb..",
		".cbabc.",
		"..bbc.."],
	"bird": [
		"a......",
		"aa..cc.",
		"abb.cac",
		".abbbb.",
		"..bb..."],
	"ember": [
		"...b...",
		".bbab..",
		"bbaaab.",
		".bbab..",
		"...b..."],
	"spike": [
		".bbbac.",
		"..bac..",
		"..bac..",
		"...a...",
		"...a..."]}

var world
var scenery
var glass: Node2D
var look: ShaderMaterial
var inside: Node2D
# A tiny world of its own, with the same rules as the big one.
const WIDE := 31
const ROUND := 13.4
var grid := PackedByteArray()
var spots := PackedInt32Array()      # the cells inside the glass
var mind := {}                       # what sand.c remembers about it
var hops := PackedFloat32Array()
var picture: ImageTexture
var now := 0
var flip := 0
var whirl := 0.0
var whirling := 0.0
var tilt := 0.0
var tilting := 0.0
var sucking := 0.0
var shooting := 0.0
var speed_before := 0.0
var kind_before := -1
var pop := 0.0
var time := 0.0
var clock := 0.0

func _init(the_world, the_scenery) -> void:
	world = the_world
	scenery = the_scenery
	z_index = 9
	grid.resize(WIDE * WIDE)
	grid.fill(world.STONE)
	for y in WIDE:
		for x in WIDE:
			if Vector2(x - 15, y - 15).length() <= ROUND:
				grid[y * WIDE + x] = world.EMPTY
				spots.append(y * WIDE + x)
	hops.resize(world.MOST_HOPS * 5)
	picture = ImageTexture.create_from_image(Image.create(WIDE, WIDE, false, Image.FORMAT_R8))

func _ready() -> void:
	glass = Node2D.new()
	glass.position = PLACE
	look = scenery.shader("pocket")
	glass.material = look
	glass.draw.connect(func() -> void: glass.draw_rect(Rect2(-20, -20, 41, 41), Color.WHITE))
	add_child(glass)
	inside = Node2D.new()
	inside.draw.connect(draw_charms)
	add_child(inside)

func _process(dt: float) -> void:
	visible = not world.map_open and world.intro == null and world.ending == null and world.title == null
	position = world.view
	clock = minf(clock + dt * 60.0, 4.0)
	while clock >= 1.0:
		clock -= 1.0
		tick()
	var most := float(world.TANK_MAX)
	picture.update(Image.create_from_data(WIDE, WIDE, false, Image.FORMAT_R8, grid))
	look.set_shader_parameter("things", picture)
	look.set_shader_parameter("whirl", whirl)
	look.set_shader_parameter("stir", minf(whirling * 4.0, 1.0))
	look.set_shader_parameter("fill", world.tank / most)
	look.set_shader_parameter("tilt", tilt)
	look.set_shader_parameter("going_in", sucking)
	look.set_shader_parameter("going_out", shooting)
	# Gets out of the way if you, or your aim, are underneath.
	var area := Rect2(0, 0, 48, 48)
	# Sooner if there's a way out behind it, so you can see where you're climbing.
	for veil: Rect2i in world.here.get("veils", []):
		if veil.position.y == 0 and veil.position.x < 48 and veil.size.x > veil.size.y:
			area = Rect2(0, 0, 130, 100)
	var hidden_by := area.has_point(world.mouth() - position) or area.has_point(world.aim_point() - position)
	glass.modulate.a = move_toward(glass.modulate.a, FADED if hidden_by else 1.0, dt * 4.0)
	if world.passing != null:   # you're in there: it has to be seen
		glass.modulate.a = 1.0
	inside.queue_redraw()

func tick() -> void:
	time += 1.0
	live()
	# The water leans back as you speed up, then swings to rest.
	tilting += (world.vel.x - speed_before) * 0.0011 - tilt * 0.035
	tilting *= 0.94
	tilt = clampf(tilt + tilting, -0.6, 0.6)
	speed_before = world.vel.x
	var passing = world.passing
	var leaving: bool = passing != null and passing.time > passing.LASTS / 2   # the ring turns cyan as you go
	sucking = move_toward(sucking, 1.0 if world.in_open > 0.0 and not leaving else 0.0, 0.5 if leaving else 0.12)
	shooting = move_toward(shooting, 1.0 if world.firing or leaving else 0.0, 0.5 if leaving else 0.12)
	pop = maxf(pop - 1.0, 0.0)
	if kind_before != world.shoot_kind and kind_before >= 0 and not world.pocket_empty():
		pop = POP_TICKS
	kind_before = world.shoot_kind

# Makes the little world match what you carry, then lets it run.
func live() -> void:
	var have := PackedInt32Array()
	have.resize(world.KINDS)
	for i in spots:
		have[grid[i]] += 1
	var want := PackedInt32Array()
	want.resize(world.KINDS)
	for kind: int in world.LOOSE:
		var n: int = world.carried(kind)
		want[kind] = maxi(roundi(n * spots.size() * 0.92 / world.TANK_MAX), 1) if n > 0 else 0
	for k in 40:
		var i := spots[randi() % spots.size()]
		var mat := grid[i]
		if mat != world.EMPTY and have[mat] <= want[mat]:
			continue
		var into: int = world.EMPTY
		for kind: int in world.LOOSE:
			if have[kind] < want[kind]:
				into = kind
				break
		if into == mat:
			continue
		grid[i] = into
		have[mat] -= 1
		have[into] += 1
	whirling = move_toward(whirling, 0.42 if world.stir > 0.12 else 0.0, 0.03 if world.stir > 0.12 else 0.015)
	whirl += whirling
	if whirling > 0.05:   # it all tumbles together
		for k in 30:
			var a := spots[randi() % spots.size()]
			var b := spots[randi() % spots.size()]
			var was := grid[a]
			grid[a] = grid[b]
			grid[b] = was
	elif absf(wrapf(whirl, -PI, PI)) > 0.05:
		whirl = lerp_angle(whirl, 0.0, 0.15)
	else:
		whirl = 0.0
	if mind.is_empty():
		mind = {"before": grid.duplicate(), "still": PackedByteArray(), "loud": PackedByteArray(), "awake": PackedInt32Array(),
			"busy": PackedByteArray(), "fall": PackedByteArray(), "anchored": PackedInt32Array()}
		mind.still.resize(WIDE)
		mind.loud.resize(WIDE)
		mind.awake.resize(WIDE * 2)
		mind.busy.resize(WIDE * 2)
		mind.fall.resize(WIDE * WIDE)
		mind.anchored.resize(WIDE * WIDE)
		mind.anchored.fill(-1)
	flip = 1 - flip
	var state := PackedInt32Array([WIDE, WIDE, flip, 0, now, now, -100, -100, 0, 0])
	SandCore.tick(grid, mind.before, mind.still, mind.awake, mind.busy, mind.loud, mind.fall, mind.anchored, hops, state, PackedInt32Array())
	now = state[world.State.NOW]

# What's in there, when it isn't sand or water.
func holding() -> String:
	if world.caught.is_empty():
		return "bird"
	return "spike" if world.caught.back() is Spike else "ember" if world.caught.back() is Ember else "bird"

func shades(kind: int) -> Array[Color]:
	match kind:
		world.WET: return [Color("b98458"), Color("8c5a3a"), Color("5e3a2a")]
		world.OIL: return [Color("8d74a0"), Color("4a3658"), Color("241a2c")]
		world.LAVA: return [Color("ffe08a"), Color("ff8a2e"), Color("c03a18")]
		world.FIRE: return [Color("fff0b0"), Color("ffa030"), Color("e04a1c")]
		world.MELT: return [Color("fff2c8"), Color("ffc060"), Color("e07a30")]
		world.AETHER: return [Color("eef0ff"), Color("a09cff"), Color("5a50c0")]
		world.STEAM: return [Color("ffffff"), Color("c4d2d6"), Color("7e9096")]
		world.WATER: return [Color("c6f2f0"), Color("4fa9c4"), Color("245f86")]
		world.BIRD:
			if holding() == "ember":
				return [Color("ffe9a0"), Color("ff8a2e"), Color("d8421e")]
			if holding() == "spike":
				return [Color("e8cda6"), Color("a88a70"), Color("6a5049")]
			return [Color("53464f"), Color("8d7480"), Color("f3e6cd")]
	return [Color("ffe09a"), Color("e8b256"), Color("a8743a")]

func draw_charm(at: Vector2, kind: int, size: float, strength: float, clear: float) -> void:
	var name_of: String = {world.SAND: "sand", world.WET: "wet", world.WATER: "water", world.OIL: "water", world.LAVA: "water", world.MELT: "ember",
		world.FIRE: "fire", world.AETHER: "fire", world.STEAM: "wet", world.BIRD: holding()}[kind]
	var edge := OLD_BRASS.lerp(BRASS, strength)
	for y in range(-8, 9):
		for x in range(-8, 9):
			var d := absi(x) + absi(y) * 1.0
			if d > size + 1.0:
				continue
			var color := Color("24131f")
			if d > size:
				color = DARK
			elif d > size - 1.0:
				color = edge.lightened(0.25 * strength) if x - y > 0 else edge.darkened(0.3)
			inside.draw_rect(Rect2(at + Vector2(x, y), Vector2.ONE), Color(color, clear))
	var tones := shades(kind)
	var picture: Array = CHARMS[name_of]
	for y in picture.size():
		for x in 7:
			var part: String = picture[y][x]
			if part != ".":
				var color := tones["abc".find(part)]
				color = Color("4a3038").lerp(color, 0.25 + 0.75 * strength)
				inside.draw_rect(Rect2(at + Vector2(x - 3, y - 2), Vector2.ONE), Color(color, clear))

# The ring round your pocket is cracked until you've recovered.
const CRACKS: Array = [[-0.7, 1.0], [0.9, 0.7], [2.5, 1.0]]
func draw_cracks(clear: float) -> void:
	var left := clampf(world.wounded / world.RECOVER, 0.0, 1.0)
	for crack: Array in CRACKS:
		var way := Vector2.from_angle(crack[0])
		var from := PLACE + way * 17.0
		for n in int(ceilf(5.0 * crack[1] * left)) + 1:
			var next := from - way.rotated(0.7 if n % 2 == 0 else -0.7) * 3.0
			inside.draw_line(from, next, Color("14080f", clear), 2.0)
			inside.draw_line(from, next, Color(world.IN_COLOR.lightened(0.3), clear * (0.6 + 0.4 * sin(time * 0.3))), 1.0)
			from = next

func draw_charms() -> void:
	var clear := glass.modulate.a
	if world.wounded > 0.0:
		draw_cracks(clear)
	if not world.caught.is_empty():
		draw_bird(clear)
	if world.passing != null:
		world.passing.draw_in_pocket(inside, PLACE)
	# Carrying a mix? One small charm on the ring shows what you'd shoot next.
	var kinds := 0
	for kind: int in world.LOOSE:
		kinds += int(world.carried(kind) > 0)
	if kinds > 1:
		draw_charm(PLACE + Vector2(14, 14), world.shoot_kind, 6.0, 1.0, clear)
	# After a switch, the new charm rises over your head for a moment.
	if pop > 0.0 and world.death == null:
		var age := 1.0 - pop / POP_TICKS
		var at: Vector2 = Vector2(world.pos - world.view) + Vector2(4, -13.0 - roundf(3.0 * minf(age * 5.0, 1.0)))
		draw_charm(at, world.shoot_kind, 7.0, 1.0, minf((1.0 - age) * 3.0, 1.0))

# A caught bird, fluttering about in there.
func draw_bird(clear: float) -> void:
	var turn := time * 0.035
	var way := 1.0 if cos(turn) > 0.0 else -1.0
	var at := (PLACE + Vector2(sin(turn) * 3.0, sin(time * 0.09) * 2.5)).round()
	if holding() == "spike":
		Spike.paint_on(inside, at, turn, 0.0, clear)
		return
	if holding() == "ember":
		Ember.paint_on(inside, at, turn * 2.0, 0.6 + 0.4 * sin(time * 0.15), clear)
		return
	var pose: Array = Bird.FLAP[[0, 1, 2, 1][int(time / 6.0) % 4]]
	for y in pose.size():
		for x in pose[y].length():
			var part: String = pose[y][x]
			if part == ".":
				continue
			var spot := Vector2((x - 7) * way, y - 5)
			var color: Color = Bird.PAINT[part]
			if (at + spot - PLACE).length() <= 12.5:
				inside.draw_rect(Rect2(at + spot, Vector2.ONE), Color(Bird.EYE if part == "E" else color.lightened(0.14), clear))
