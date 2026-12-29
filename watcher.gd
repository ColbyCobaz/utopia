# Something pale in the dark, looking at you. Eyes first, then a face. Come closer, or do
# anything loud, and it draws back, and it's never in the same place again.
# (It can't hurt you. That comes later.)
extends RefCounted

const Boss := preload("res://boss.gd")

const FAR := 175.0          # it shows itself when you're this close...
const NEAR := 74.0          # ...and is gone when you're this close
const PATIENCE := 7.0       # it doesn't let you look for longer than this
const WAIT := 0.9           # you have to be there a moment first
const DARKNESS := Color(0.62, 0.58, 0.62)

var world
var spots: Array            # where it looks out: x, y, and how its head is turned
var face
var now := -1               # which spot it's at
var used: Array[int] = []
var time := 0.0
var shown := 0.0            # 0 = nothing there, 1 = all of it
var leaving := false
var rest := 2.0             # seconds until it dares again
var tilt := 0.0

func _init(the_world, places: Array) -> void:
	world = the_world
	spots = places
	face = Boss.new(world)
	face.enter(face.UNDER)

func gone_for_good() -> bool:
	for at: Vector2i in world.rooms:
		if world.rooms[at].boss != null and world.rooms[at].boss.beaten:
			return true
	return false

func at() -> Vector2:
	return Vector2(spots[now].x, spots[now].y) + Vector2(0, (1.0 - shown) * 9.0 if leaving else 0.0)

func update(dt: float) -> void:
	face.life += dt
	rest -= dt
	if now < 0:
		if rest <= 0.0 and world.ticks % 10 == 0 and not gone_for_good():
			look_for_you()
		return
	time += dt
	var away: float = world.mouth().distance_to(at())
	var loud: bool = world.firing and world.aim_point().distance_to(at()) < 60.0
	if not leaving and (away < NEAR or away > FAR * 1.5 or time > PATIENCE or loud):
		leaving = true
	# It turns its head a little, like something trying to understand you.
	var turn: float = spots[now].z + (0.55 if time > 3.2 and time < 5.4 else 0.0)
	tilt = lerpf(tilt, turn, 0.09)
	shown = move_toward(shown, 0.0 if leaving else 1.0, dt * (2.6 if leaving else 0.55))
	if leaving and shown <= 0.0:
		now = -1
		rest = 3.0

func look_for_you() -> void:
	var screen := Rect2(Vector2(world.view), Vector2(world.SCREEN)).grow(-14.0)
	for k in spots.size():
		var spot := Vector2(spots[k].x, spots[k].y)
		var away: float = world.mouth().distance_to(spot)
		if k in used or away > FAR or away < NEAR * 1.2 or not screen.has_point(spot):
			continue
		now = k
		used.append(k)
		time = -WAIT
		shown = 0.0
		leaving = false
		tilt = spots[k].z
		return

func draw(pen: Node2D) -> void:
	if now < 0 or time < 0.0:
		return
	var spot := at().floor()
	# The eyes are there well before the rest.
	var clear := clampf(shown * 1.6 - 0.6, 0.0, 1.0)
	if clear > 0.0:
		pen.draw_circle(spot, 15.0, Color(face.EDGE, 0.5 * clear))
		pen.draw_circle(spot, 12.0, Color(face.EDGE, clear))
		for side: float in [-1.0, 1.0]:
			for k in 3:   # what it holds on with
				var root := spot + Vector2(side * (9.0 + k), 5.0 + k * 3.5)
				var knee := root + Vector2(side * (6.0 + k), -5.0 + sin(face.life * 1.3 + k) * 0.8)
				var tip := knee + Vector2(side * 4.0, 7.0)
				pen.draw_line(root, knee, Color(face.LEG[0], clear * 0.9), 1.0)
				pen.draw_line(knee, tip, Color(face.LEG[1], clear * 0.7), 1.0)
		face.state = face.SLEEP   # (the eyes are drawn below)
		face.draw_mask(pen, spot, tilt, 0.0, Color(DARKNESS, clear))
	if not leaving or shown > 0.5:
		var to: Vector2 = (world.mouth() - spot).normalized() * 1.3
		for side: float in [-1.0, 1.0]:
			var eye := spot + Vector2(side * 3.6, -1.2).rotated(tilt) + to
			pen.draw_rect(Rect2(eye.round() - Vector2(0, 0), Vector2.ONE), Color(face.EYE, clampf(shown * 4.0, 0.0, 1.0)))
