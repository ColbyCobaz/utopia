# A stalactite in the Sand Mother's cave. Her slams shake it: dust trickles down where
# it's going to land, then it drops. Hold the empty cyan portal up to catch it, and launch it back.
extends "res://ember.gd"

# Try changing these!
const SHAKES := 0.75         # seconds of dust before it falls
const DROP := 560.0          # how fast it picks up speed
const FASTEST := 270.0
const STONE: Array[Color] = [Color("4a3a3c"), Color("84695c"), Color("c9a884")]

func _init(the_world, at: Vector2) -> void:
	super(the_world, at)
	bend = 0.0
	bits = [STONE[1], STONE[2]]

func update(dt: float) -> void:
	if state == HOVER:
		look = Vector2.DOWN
		if world.ticks % 2 == 0 and world.feathers.size() < 200:
			world.feathers.append({"at": pos + Vector2(randf_range(-4, 4), 6), "vel": Vector2(randf_range(-4, 4), randf_range(70, 190)),
				"time": randf_range(0.4, 0.9), "color": Color("e3c08a").darkened(randf() * 0.3)})
	elif state == CHARGE:
		vel = Vector2(0, minf(vel.y + DROP * dt, FASTEST))
		beaten = 0.0   # your shots can shove it aside, but not stop it
	super(dt)

func come_over(_dt: float) -> void:
	if time >= SHAKES:
		vel = Vector2(0, 30)
		enter(CHARGE)

func shatter() -> void:
	if not broken and state != HOVER:
		world.thump(4)
	super()

func draw() -> void:
	var at := pos.floor()
	if state == HOVER:
		at.x += roundf(sin(life * 55.0) * 1.2)
	for k in trail.size():
		world.draw_rect(Rect2(trail[k].floor() - Vector2(1, 1), Vector2(2, 2)), Color(STONE[2], 0.08 + 0.07 * k))
	paint_on(world, at, look.angle(), 0.0, 1.0)

static func paint_on(pen: CanvasItem, at: Vector2, angle: float, _heat: float, clear: float) -> void:
	for y in range(-9, 10):
		for x in range(-9, 10):
			var own := Vector2(x, y).rotated(-angle)   # x is toward the tip
			var wide := 4.3 * (1.0 - (own.x + 6.0) / 15.0) + 0.5 * sin(own.x * 1.7)
			if own.x < -7.0 or own.x > 9.0 or absf(own.y) > maxf(wide, 0.0) + 1.0:
				continue
			var color := EDGE
			if absf(own.y) <= wide and own.x > -6.0 and own.x < 8.2:
				color = STONE[2] if x * 0.6 - y * 0.2 > 1.0 else STONE[1] if x > -2 else STONE[0]
				if absf(sin(own.x * 1.1)) < 0.2:
					color = color.darkened(0.2)   # rings
			pen.draw_rect(Rect2(at + Vector2(x, y), Vector2.ONE), Color(color, clear))
