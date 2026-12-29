# What you leave behind at the violet portal when you step through: it bulges, pulls you in
# pixel by pixel, nearest first, and snaps shut. Only for looks: you're already on your way.
extends RefCounted

const LASTS := 16         # ticks (60 = one second)
const SHUT := 11          # when it starts to close
const SPIN := 2.4         # how far round you're swirled on the way in
const BULGE := 0.45       # how much bigger it gets as it swallows

var world
var at: Vector2           # the violet portal
var body: Vector2         # where the middle of you was
var time := 0
var picture: Image        # what you looked like; hero.gd fills it in
var corner := Vector2i.ZERO
var bits: Array[Dictionary] = []

func _init(the_world, portal: Vector2, middle: Vector2) -> void:
	world = the_world
	at = portal
	body = middle

func update() -> bool:
	time += 1
	return time >= LASTS

# How open the portal is; portals.gd draws it.
func open() -> float:
	var t := float(time) / SHUT
	if time <= SHUT:
		return 1.0 + BULGE * sin(PI * minf(t, 1.0))
	return 1.0 - float(time - SHUT) / (LASTS - SHUT)

func come_apart() -> void:
	var far := 1.0
	for y in range(corner.y - 6, corner.y + 18):
		for x in range(corner.x - 6, corner.x + 14):
			var color := picture.get_pixel(x, y)
			if color.a < 0.5:
				continue
			var off := Vector2(Vector2i(x, y) - corner) - Vector2(world.PW, world.PH) / 2.0
			var late := (body + off).distance_to(at)
			far = maxf(far, late)
			bits.append({"from": body + off - at, "color": Color(color, 1.0), "late": late})
	for bit in bits:
		bit.late /= far

func draw() -> void:
	if picture != null and bits.is_empty():
		come_apart()
	for bit in bits:
		# The far end of you is stretched out behind.
		var own := clampf((float(time) / SHUT - bit.late * 0.45) / 0.55, 0.0, 1.0)
		if own >= 1.0:
			continue
		for tail in 2:
			var t := maxf(own - tail * 0.12, 0.0)
			var spot: Vector2 = at + bit.from.rotated(t * t * SPIN) * (1.0 - t * t)
			world.pen.draw_rect(Rect2(spot.floor(), Vector2.ONE), Color(bit.color.lerp(world.IN_COLOR, t * 0.6), 1.0 - tail * 0.55))
	if time >= SHUT:   # a thin ring runs out as it snaps shut
		var t := float(time - SHUT) / (LASTS - SHUT)
		var size := 4.0 + 11.0 * sqrt(t)
		for k in 90:
			world.pen.draw_rect(Rect2((at + Vector2.from_angle(TAU * k / 90.0) * size).floor(), Vector2.ONE), Color(world.IN_COLOR.lightened(0.2), 0.45 * (1.0 - t)))
