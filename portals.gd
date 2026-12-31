# How the portals look: the violet whirlpool lying flat on the screen, its
# cyan twin seen from the side, and the bolt that flies when you stick the cyan one
# somewhere or call it back. What they do is all in world.gd.
extends Node2D

const HALF := 22
const ROOM_IN_FRONT := 9.0   # how far from you the cyan one has to be to go in front
const POUR := 17             # grains you see welling up inside the cyan one
const GLOW := 0.20           # how much light spills off the portals (1 = a lot)

var world
var scenery
var copy: BackBufferCopy
var copy_again: BackBufferCopy   # so the cyan one can also bend the violet one
var suck: Node2D
var rips: Array[Node2D] = []   # the air round the Sand Mother's tears (rift.gd)
var shoot: Node2D
var gulp: Node2D   # the violet one you just went in by, closing behind you
var hole: Node2D   # the two that take you away and bring you back when you die
var pour: Node2D   # what's coming out of the cyan one, in front of it
var door: Node2D
var waiting: Node2D   # the one in the Tower you haven't picked up yet
var sparks: Node2D
var power := 0.0

func _init(the_world, the_scenery) -> void:
	world = the_world
	scenery = the_scenery

func _ready() -> void:
	# The whirlpools bend the picture behind them, so they need a copy of it.
	copy = copier()
	for k in 2:
		rips.append(square("tear", 52))
	suck = square("suck")
	hole = square("suck")
	gulp = square("suck")
	copy_again = copier()
	waiting = square("shoot")
	shoot = square("shoot")
	pour = Node2D.new()
	pour.draw.connect(draw_pour)
	add_child(pour)
	door = square("shoot")
	sparks = Node2D.new()
	sparks.draw.connect(draw_bolt)
	add_child(sparks)

func copier() -> BackBufferCopy:
	var node := BackBufferCopy.new()
	node.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(node)
	return node

func square(file: String, half := HALF) -> Node2D:
	var node := Node2D.new()
	node.material = scenery.shader(file)
	node.material.set_shader_parameter("glow", GLOW)
	node.draw.connect(func() -> void: node.draw_rect(Rect2(-half, -half, half * 2 + 1, half * 2 + 1), Color.WHITE))
	add_child(node)
	return node

func _process(dt: float) -> void:
	var sucking: bool = world.in_open > 0.0 and world.passing == null
	gulp.visible = world.swallowed != null
	if gulp.visible:
		gulp.position = world.swallowed.at.floor()
		gulp.material.set_shader_parameter("open", world.swallowed.open())
		gulp.material.set_shader_parameter("busy", 1.0)
	suck.visible = sucking
	var gone: float = world.death.hole_open() if world.death != null else 0.0
	var tears: Array = world.here.boss.rift.holes if world.use_map and world.here.get("boss") != null else []
	for k in rips.size():
		rips[k].visible = k < tears.size() and tears[k].open > 0.05
		if rips[k].visible:
			var rift = world.here.boss.rift
			rips[k].position = tears[k].at.floor()
			rips[k].material.set_shader_parameter("open", tears[k].open)
			rips[k].material.set_shader_parameter("along", rift.lies(tears[k], k))
			rips[k].material.set_shader_parameter("soon", rift.soon())
	copy.visible = sucking or gone > 0.0 or gulp.visible or not tears.is_empty()
	hole.visible = gone > 0.0
	if hole.visible:
		hole.position = world.death.hole
		hole.material.set_shader_parameter("open", gone)
		hole.material.set_shader_parameter("busy", 1.0)
	door.visible = world.death != null and world.death.door_open() > 0.0
	if door.visible:
		door.position = world.death.door()
		door.material.set_shader_parameter("way", Vector2.DOWN)
		door.material.set_shader_parameter("open", world.death.door_open())
		door.material.set_shader_parameter("power", 0.8)
	if sucking:
		suck.position = world.in_at.floor()
		suck.material.set_shader_parameter("open", world.in_open)
		suck.material.set_shader_parameter("busy", 0.0 if world.pulled.is_empty() else 1.0)
	power = move_toward(power, 1.0 if world.firing else 0.3 if world.catching else 0.0, dt * 6.0)
	shoot.visible = world.catching or (world.out_open > 0.0 and not world.away())
	if shoot.visible:
		shoot.position = world.out_at.floor()
		# You hold it up in front of you. Squeezed in too close, it goes behind you instead.
		shoot.z_index = int(world.out_at.distance_to(world.mouth()) >= ROOM_IN_FRONT)
		copy_again.z_index = shoot.z_index
		pour.z_index = shoot.z_index
		shoot.material.set_shader_parameter("way", world.out_dir)
		shoot.material.set_shader_parameter("open", world.out_open)
		shoot.material.set_shader_parameter("power", power)
		shoot.material.set_shader_parameter("catching", 1.0 if world.catching else 0.0)
		shoot.material.set_shader_parameter("stuck", 1.0 if world.placed else 0.0)
	waiting.visible = world.pickup_here() and world.here.gift == "has_sticky"
	if waiting.visible:
		waiting.position = (Vector2(world.here.pickup.get_center()) + Vector2(0, -3 + sin(world.ticks * 0.05) * 1.5)).round()
		waiting.material.set_shader_parameter("way", Vector2.UP)
	copy_again.visible = shoot.visible or door.visible or waiting.visible
	pour.queue_redraw()
	sparks.queue_redraw()

# Things come out from inside the oval: they well up out of the dark in its middle and
# pass in front of the near edge.
func draw_pour() -> void:
	if not shoot.visible:
		return
	var way: Vector2 = world.out_dir
	var across := way.orthogonal()
	if world.firing and world.shoot_kind != world.BIRD:
		var hue: Color = world.FLYING[world.pouring]
		for k in POUR:
			var out := fposmod(k * 0.618 + world.ticks * 0.19, 1.0)   # 0 = deep inside, 1 = over the edge
			var wide: float = sin(k * 12.9 + floorf(k * 0.618 + world.ticks * 0.19) * 4.1) * (world.STREAM_HALF + 0.8)
			var at: Vector2 = world.out_at + way * lerpf(-0.6, 5.0, out) + across * wide * lerpf(0.6, 1.0, out)
			var color := world.VOID_COLOR.lerp(hue, 0.35 + 0.65 * out) as Color
			pour.draw_rect(Rect2((at - way * out * 1.4).floor(), Vector2.ONE), Color(color.darkened(0.25), 0.8))
			pour.draw_rect(Rect2(at.floor(), Vector2.ONE), color.lightened(0.35) if k % 4 == 0 and out > 0.4 else color)
	for g in world.fly_pos.size():
		if world.fly_pos[g].distance_squared_to(world.out_at) < 196.0 and world.fly_vel[g].dot(way) > 0.0:
			world.draw_grain(pour, g)

func draw_bolt() -> void:
	var cyan: Color = world.OUT_COLOR
	if world.bolt != world.NO_BOLT:
		# A comet: wide and white at the head, thin and dark at the tail.
		var from: Vector2 = world.bolt_at
		var count: int = world.bolt_trail.size()
		for k in range(count - 1, -1, -1):
			var to: Vector2 = world.bolt_trail[k]
			var steps := maxi(int(from.distance_to(to)), 1)
			var side := (to - from).normalized().orthogonal()
			for n in steps:
				var left := (k + 1.0 - float(n) / steps) / count   # 1 at the head
				var at := from.lerp(to, float(n) / steps)
				var color := Color("1e6f96").lerp(cyan, left).lerp(Color.WHITE, maxf(left - 0.75, 0.0) * 2.4)
				sparks.draw_rect(Rect2(at.floor(), Vector2.ONE), Color(color, left * 0.95))
				if left > 0.55:
					sparks.draw_rect(Rect2((at + side).floor(), Vector2.ONE), Color(cyan, (left - 0.4) * 0.7))
					sparks.draw_rect(Rect2((at - side).floor(), Vector2.ONE), Color(cyan, (left - 0.4) * 0.7))
			from = to
		var head: Vector2 = world.bolt_at.floor()
		sparks.draw_texture_rect(scenery.halo, Rect2(head - Vector2(10, 10), Vector2(21, 21)), false, Color(cyan, 0.55 * GLOW))
		for y in range(-2, 3):
			for x in range(-2, 3):
				if x * x + y * y <= 5:
					sparks.draw_rect(Rect2(head + Vector2(x, y), Vector2.ONE), Color.WHITE if absi(x) + absi(y) < 2 else cyan)
	if world.puff_time > 0:
		var age: float = 1.0 - world.puff_time / 8.0
		var size: float = 18.0 * (1.0 - age * 0.4)
		sparks.draw_texture_rect(scenery.halo, Rect2(world.puff_at - Vector2(size, size), Vector2(size, size) * 2.0), false,
			Color(world.puff_color, 0.6 * GLOW * (1.0 - age)))
		for k in 13:
			var far := (5.0 + fposmod(k * 4.7, 9.0)) * sqrt(age + 0.1)
			var way := Vector2.from_angle(k * TAU / 13 + sin(k * 9.1) * 0.3)
			for tail in 2:
				var spot: Vector2 = world.puff_at + way * (far - tail) + Vector2(0, age * age * 4.0)
				sparks.draw_rect(Rect2(spot.floor(), Vector2.ONE), Color(world.puff_color.lightened(0.55 - tail * 0.4), 1.0 - age * 0.8))
