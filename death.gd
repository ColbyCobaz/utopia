# Dying: a tiny freeze, then a violet portal tears open and you're flung at it. You
# come apart, grain by grain, and spiral in. It snaps shut, the screen closes to
# black, and you pour out of a cyan portal at your rest spot.
extends RefCounted

# When each part starts, in ticks (60 = one second).
const FLING := 5
const TEAR := 8       # the violet portal opens
const APART := 17     # you start to come apart
const CLOSE := 33     # the screen starts to close
const SNAP := 38      # the violet portal snaps shut
const RESET := 48
const DOOR := 50      # the cyan portal opens
const POUR := 55      # you come out of it
const DONE := 80

const FLING_SPEED := 3.0    # pixels per tick, slowing to nothing
const HOLE_SIZE := 1.6      # how big the violet portal gets (1 = the one you use)
const HOLE_AWAY := 14.0     # how far from you it opens
const DOOR_UP := 15.0       # how high above you the cyan one opens
const SWIRL := 2.6          # how far round you spin on the way in

var world
var way: Vector2            # the direction you were hit in
var time := 0
var drift := Vector2.ZERO
var picture: Image          # what you look like now; hero.gd keeps it up to date
var corner := Vector2i.ZERO # where your box is in that picture
var bits: Array[Dictionary] = []   # you, in pixels: at (from your middle), color, late
var hole := Vector2.ZERO    # the violet portal

func _init(the_world, hit_way: Vector2) -> void:
	world = the_world
	way = Vector2(signf(hit_way.x) if hit_way.x != 0.0 else 1.0, -0.5)
	hole = hole_spot()

func middle() -> Vector2:
	return Vector2(world.pos) + Vector2(world.PW, world.PH) / 2.0

func hole_spot() -> Vector2:
	return (middle() + way.normalized() * HOLE_AWAY).clamp(Vector2(10, 10), Vector2(world.W - 10, world.H - 14)).floor()

func door() -> Vector2:
	return (middle() - Vector2(0, DOOR_UP)).floor()

# Returns true once you're back in control.
func update() -> bool:
	time += 1
	if time > FLING and time <= APART:
		drift += way * FLING_SPEED * (1.0 - float(time - FLING) / (APART - FLING))
		while absf(drift.x) >= 1.0:
			nudge(Vector2i(int(signf(drift.x)), 0))
			drift.x -= signf(drift.x)
		while absf(drift.y) >= 1.0:
			nudge(Vector2i(0, int(signf(drift.y))))
			drift.y -= signf(drift.y)
		hole = hole_spot()
	if time == APART:
		come_apart(false)
	if time == SNAP:
		world.shake = 8
	if time == RESET:
		world.come_back()
	if time == POUR:
		come_apart(true)
	return time >= DONE

func nudge(step: Vector2i) -> void:
	var next: Vector2i = world.pos + step
	if next.x > 3 and next.x < world.W - world.PW - 3 and next.y > 3 and not world.hits_stone(next):
		world.pos = next

# Reads you off your picture, pixel by pixel. Going in, the ones nearest the portal
# leave first. Coming out, it's your feet first.
func come_apart(coming_out: bool) -> void:
	bits.clear()
	if picture == null:
		return
	var far := 0.0
	for y in picture.get_height():
		for x in picture.get_width():
			var color := picture.get_pixel(x, y)
			if color.a < 0.5:
				continue
			var at := Vector2(x, y) - Vector2(corner) - Vector2(world.PW, world.PH) / 2.0
			var late := -at.y if coming_out else (middle() + at).distance_to(hole)
			far = maxf(far, late)
			bits.append({"at": at, "color": color.darkened(0.12), "late": late, "odd": randf()})
	var near := far
	for bit in bits:
		near = minf(near, bit.late)
	for bit in bits:
		bit.late = (bit.late - near) / maxf(far - near, 1.0) * 0.8 + bit.odd * 0.2

# You're only a body until you come apart.
func body_showing() -> bool:
	return time < APART

func flashing() -> bool:
	@warning_ignore("integer_division")
	return time <= FLING or time / 3 % 2 == 0

# How open the two portals are; portals.gd draws them.
func hole_open() -> float:
	if time < TEAR or time >= SNAP + 4:
		return 0.0
	var gulp := 0.12 * sin(time * 1.3) if time > APART else 0.0
	return HOLE_SIZE * minf((time - TEAR) / 7.0, 1.0) * clampf(1.0 - (time - SNAP) / 4.0, 0.0, 1.0) + gulp * float(time < SNAP)

func door_open() -> float:
	if time < DOOR:
		return 0.0
	return clampf(minf((time - DOOR) / 5.0, (DONE - time) / 6.0), 0.0, 1.0)

func draw() -> void:
	if time >= APART and time < SNAP + 2:
		draw_going_in(float(time - APART) / (SNAP + 1 - APART))
	if time >= SNAP and time < RESET:
		var t := float(time - SNAP) / (RESET - SNAP)
		hoop(hole, 4.0 + 26.0 * (1.0 - pow(1.0 - t, 3.0)), Color(Color.WHITE.lerp(world.IN_COLOR, minf(t * 3.0, 1.0)), 1.0 - t))
	if time >= CLOSE and time < POUR + 10:
		var open := 1.0 - float(time - CLOSE) / (RESET - CLOSE - 2) if time < RESET \
			else float(time - RESET) / (POUR + 10 - RESET)
		open = maxf(open, 0.0)
		iris(hole if time < RESET else middle(), 340.0 * open * open, world.IN_COLOR if time < RESET else world.OUT_COLOR)
	if time >= POUR:
		draw_coming_out(float(time - POUR) / (DONE - 1 - POUR))

func draw_going_in(t: float) -> void:
	for bit in bits:
		var own := clampf((t - bit.late * 0.5) / 0.5, 0.0, 1.0)
		if own >= 1.0:
			continue
		var from: Vector2 = middle() + bit.at - hole
		for tail in 2:   # a short streak behind each one
			var when := maxf(own - tail * 0.07, 0.0)
			var at := hole + from.rotated(when * when * SWIRL) * (1.0 - when * when)
			dot(at, Color(bit.color.lerp(world.IN_COLOR.lightened(0.25), when * 0.8), 1.0 - tail * 0.6))

func draw_coming_out(t: float) -> void:
	var top := door()
	for bit in bits:
		var own := clampf((t - bit.late * 0.6) / 0.4, 0.0, 1.0)
		if own <= 0.0:
			continue
		var to: Vector2 = middle() + bit.at
		var from := top + Vector2((bit.odd - 0.5) * 9.0, 1)
		var at := Vector2(lerpf(from.x, to.x, smoothstep(0.0, 1.0, own)), lerpf(from.y, to.y, own * own))
		dot(at, world.OUT_COLOR.lightened(0.4).lerp(bit.color, own * own))

func dot(at: Vector2, color: Color) -> void:
	world.pen.draw_rect(Rect2(at.floor(), Vector2.ONE), color)

func hoop(center: Vector2, radius: float, color: Color) -> void:
	var dots := int(radius * 5.0)
	for k in dots:
		dot(center + Vector2.from_angle(k * TAU / dots) * radius, color)

# Black everywhere except a circle, with a rippling edge that glows like a portal's.
func iris(center: Vector2, radius: float, color: Color) -> void:
	var x: int = world.view.x - 2
	var end: int = world.view.x + world.SCREEN.x + 2
	for y in range(world.view.y - 2, world.view.y + world.SCREEN.y + 2):
		var dy := y - center.y
		if absf(dy) >= radius:
			world.pen.draw_rect(Rect2(x, y, end - x, 1), Color.BLACK)
			continue
		var half := sqrt(radius * radius - dy * dy)
		half += sin(y * 0.6 + time * 0.9) * minf(half * 0.08, 1.2)
		var left := floorf(center.x - half)
		var right := floorf(center.x + half)
		if left > x:
			world.pen.draw_rect(Rect2(x, y, left - x, 1), Color.BLACK)
		if right < end:
			world.pen.draw_rect(Rect2(right, y, end - right, 1), Color.BLACK)
		for k in 3:
			world.pen.draw_rect(Rect2(left + k, y, 1, 1), Color(color, 0.75 - k * 0.25))
			world.pen.draw_rect(Rect2(right - 1 - k, y, 1, 1), Color(color, 0.75 - k * 0.25))
