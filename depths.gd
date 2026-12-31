# Paints what you see through the holes in the cave walls: the rest of the kingdom, far away
# and mostly gone. There's a set for each kind of place, and each set has two pictures: "far"
# and the "mid" one in front of it.
#
# They're painted in greys; art/cavern.gdshader gives them the color of the room's air.
# Two colors are marks for it: FALL runs (water, or sand), and EMBER glows.
extends "res://ruins.gd"

const SIZE := Vector2i(760, 420)   # it repeats sideways, so nothing may end at the edge
const EMBER := Color(1, 0, 0)
const FAR := Color(0.50, 0.50, 0.50)
const MID := Color(0.50, 0.50, 0.50)
const KINDS: Array[String] = ["works", "fire", "roots", "mage", "crypt"]

func _init(kind: String, far: bool) -> void:
	super(SIZE, hash(kind) % 1000 + (1 if far else 0))
	call(kind + ("_far" if far else "_mid"))

# What goes over the right edge comes back in on the left.
func box(x: float, y: float, w: float, h: float, color: Color) -> void:
	var left := posmod(int(x), wide)
	var many := int(w)
	img.fill_rect(Rect2i(left, int(y), many, int(h)), color)
	if left + many > wide:
		img.fill_rect(Rect2i(left - wide, int(y), many, int(h)), color)

# --- Things to build with ---
# Stone hanging from the roof all the way along.
func roof(low: float, bumps: float, color: Color, spikes: int) -> void:
	for x in wide:
		var turn := x * TAU / wide
		var hang := low + bumps * (sin(turn * 3.0 + low) * 0.6 + sin(turn * 7.0 + 2.0) * 0.35 + sin(turn * 17.0) * 0.18)
		box(x, 0, 1, hang, color)
	for k in spikes:
		spike(pick(0, wide), low - bumps, pick(8, 26), pick(30, 90), color)

func ground(high: float, bumps: float, color: Color) -> void:
	for x in wide:
		var turn := x * TAU / wide
		var top := high + bumps * (sin(turn * 2.0 + high) * 0.6 + sin(turn * 5.0 + 1.0) * 0.4 + sin(turn * 13.0) * 0.12)
		box(x, tall - top, 1, top, color)

# A row of arches, one on top of another. Some have fallen in.
func arcade(x: float, base: float, spans: int, half: float, high: float, floors: int, color: Color) -> void:
	var step := half * 2.0 + 8.0
	for row in floors:
		var low := base - row * (high + 13.0)
		var from := 0 if row == 0 else pick(0, 1)
		var many := spans - from - (0 if row == 0 else pick(0, 1))
		if many < 1:
			break
		var left := x + from * step
		box(left, low - high - 13.0, many * step + 8.0, high + 13.0, color)
		box(left - 2, low - high - 13.0, many * step + 12.0, 3, color.lightened(0.12))
		box(left, low - high - 9.0, many * step + 8.0, 1, color.darkened(0.25))
		for k in many:
			opening(left + 8.0 + half + k * step, low, half, high)
		if row == floors - 1:
			crumble(left - 2, low - high - 13.0, many * step + 12.0, 9)

# Bronze as thick as a house.
func big_pipe(x: float, from: float, to: float, w: float, color: Color) -> void:
	box(x, from, w, to - from, color)
	box(x, from, w * 0.3, to - from, color.darkened(0.22))
	box(x + w * 0.72, from, maxf(w * 0.12, 1.0), to - from, color.lightened(0.16))
	for y in range(int(from) + pick(6, 26), int(to), 44):
		box(x - 2, y, w + 4, 5, color.lightened(0.05))
		box(x - 2, y + 4, w + 4, 1, color.darkened(0.3))

func lying_pipe(x: float, y: float, w: float, h: float, color: Color) -> void:
	box(x, y, w, h, color)
	box(x, y, w, maxf(h * 0.2, 1.0), color.lightened(0.14))
	box(x, y + h * 0.7, w, h * 0.3, color.darkened(0.22))
	for at in range(int(x) + 12, int(x + w), 40):
		box(at, y - 2, 4, h + 4, color.lightened(0.05))

func ring(x: float, y: float, r: float, thick: float, color: Color, gap := 0.0) -> void:
	var many := int(r * 9.0)
	for k in many:
		if k < many * gap:
			continue
		var way := Vector2.from_angle(k * TAU / many + r)
		box(x + way.x * r - thick / 2.0, y + way.y * r - thick / 2.0, thick, thick, color)

func wheel(x: float, y: float, r: float, color: Color) -> void:
	ring(x, y, r, 4, color)
	ring(x, y, r * 0.72, 2, color)
	for k in 10:
		var way := Vector2.from_angle(k * TAU / 10.0 + 0.2)
		for at in range(4, int(r)):
			box(x + way.x * at - 1, y + way.y * at - 1, 2, 2, color)
		box(x + way.x * (r + 3) - 4, y + way.y * (r + 3) - 3, 8, 6, color)   # the buckets
	box(x - 5, y - 5, 10, 10, color.lightened(0.1))

# A root (or a trunk) that wanders from one place to another.
func root(from: Vector2, to: Vector2, thick: float, color: Color) -> void:
	var turn := dice.randf() * 9.0
	var many := int(from.distance_to(to))
	for k in many:
		var way := float(k) / many
		var at := from.lerp(to, way) + Vector2(sin(way * 7.0 + turn) * 13.0 + sin(way * 17.0 + turn) * 4.0, sin(way * 5.0 + turn) * 6.0) * sin(way * PI)
		var w := maxf(thick * (1.0 - way * 0.75) + sin(k * 0.21 + turn) * thick * 0.08, 1.0)
		box(at.x - w / 2.0, at.y - 1, w, 3, color)
		if w > 5.0:
			box(at.x - w / 2.0, at.y - 1, w * 0.25, 3, color.darkened(0.2))
			box(at.x + w * 0.28, at.y - 1, maxf(w * 0.10, 1.0), 3, color.lightened(0.12))

# A mushroom you could live in.
func toadstool(x: float, base: float, high: float, w: float, color: Color) -> void:
	for k in int(high):
		var way := k / high
		var half := w * 0.09 * (1.0 + 0.9 * way * way)
		box(x - half + sin(way * 3.0) * w * 0.05, base - high + k, half * 2.0, 1, color)
	for k in int(w * 0.34):
		var way := k / (w * 0.34)
		var half := w * 0.5 * sqrt(1.0 - (1.0 - way) * (1.0 - way))
		box(x - half, base - high - w * 0.22 + k, half * 2.0, 1, color.lightened(0.07) if way < 0.75 else color.darkened(0.2))
	for k in range(-int(w * 0.42), int(w * 0.42), 5):   # threads under the cap
		box(x + k, base - high + w * 0.12, 1, pick(4, 16), color.darkened(0.1))

# A tall pointed window with a rose of rings in the top, and nothing behind it.
func window(x: float, base: float, half: float, high: float, color: Color) -> void:
	for k in int(high):
		var into := k / (half * 2.2)
		var reach := half if into >= 1.0 else half * pow(into, 0.62)
		box(x - roundf(reach), base - high + k, roundf(reach) * 2.0, 1, NOTHING)
	box(x - 1, base - high + half * 2.4, 2, high - half * 2.4, color)
	ring(x, base - high + half * 1.7, half * 0.52, 2, color)
	box(x - half, base - high * 0.42, half * 2.0, 2, color)

# Somebody standing in the wall, arms crossed.
func sleeper(x: float, base: float, high: float, color: Color) -> void:
	for k in int(high):
		var way := k / high
		var half := high * 0.10 * sqrt(maxf(1.0 - pow(way / 0.11 - 1.0, 2.0), 0.0)) if way < 0.2 else high * (0.15 + 0.03 * sin(way * 3.0))
		box(x - half, base - high + k, half * 2.0, 1, color)
	box(x - high * 0.10, base - high * 0.62, high * 0.2, 2, color.darkened(0.25))

func hanging_rock(x: float, y: float, w: float, color: Color) -> void:
	for k in int(w * 0.7):
		var half := w * 0.5 * pow(1.0 - k / (w * 0.7), 0.8) + sin(k * 0.7 + x) * 1.6
		box(x - half, y + k, maxf(half * 2.0, 1.0), 1, color)
	box(x - w * 0.5, y, w, 2, color.lightened(0.14))

# --- Where the water went ---
func works_far() -> void:
	roof(70, 26, FAR, 7)
	arcade(20, 330, 5, 15, 62, 3, FAR)
	arcade(300, 340, 3, 22, 92, 2, FAR.darkened(0.05))
	arcade(500, 326, 6, 13, 52, 3, FAR)
	for x: int in [236, 266, 470]:
		big_pipe(x, 0, 380, pick(9, 14), FAR.darkened(0.06))
	box(388, 240, 7, 180, FALL)
	box(150, 206, 5, 200, FALL)
	ground(62, 14, FAR.darkened(0.08))

func works_mid() -> void:
	roof(26, 16, MID, 6)
	big_pipe(60, 0, 420, 24, MID)
	big_pipe(98, 0, 420, 12, MID.darkened(0.08))
	lying_pipe(60, 150, 230, 16, MID)
	big_pipe(276, 150, 420, 18, MID)
	wheel(420, 318, 62, MID)
	box(476, 176, 9, 200, FALL)
	column(500, 150, 420, 22, MID, false)
	box(470, 164, 130, 13, MID)
	crumble(470, 164, 130, 7)
	column(574, 176, 420, 16, MID, true)
	for k in 3:
		chain(630 + k * 26, 0, pick(80, 190), MID.darkened(0.1))
	column(690, 270, 420, 20, MID, true)
	ground(26, 16, MID.darkened(0.1))

# --- Where they burned things ---
func fire_far() -> void:
	roof(84, 30, FAR, 8)
	for x: int in [30, 96, 214, 330, 372, 520, 610, 690]:
		var w := pick(18, 36)
		var h := pick(120, 230)
		box(x, 380 - h, w, h, FAR.darkened(0.04 * pick(0, 2)))
		box(x - 3, 380 - h, w + 6, 5, FAR.lightened(0.1))
		for k in range(24, h, 32):
			box(x - 1, 380 - h + k, w + 2, 2, FAR.darkened(0.2))
		if w > 24:   # a furnace mouth, not quite out
			opening(x + w / 2.0, 372, 6, 14, EMBER)
	for k in 4:
		lying_pipe(40 + k * 180, pick(190, 260), 120, 8, FAR.darkened(0.08))
	ground(52, 12, FAR.darkened(0.08))

func fire_mid() -> void:
	roof(30, 18, MID, 5)
	for spot: Vector3 in [Vector3(90, 130, 26), Vector3(330, 90, 20), Vector3(610, 150, 30)]:
		# Pots for melting things, on chains.
		chain(spot.x - spot.z * 0.8, 0, spot.y, MID.darkened(0.1))
		chain(spot.x + spot.z * 0.8, 0, spot.y, MID.darkened(0.1))
		box(spot.x - spot.z - 3, spot.y, spot.z * 2.0 + 6, 4, MID.lightened(0.1))
		for k in int(spot.z * 1.1):
			var half := spot.z * sqrt(maxf(1.0 - pow(k / (spot.z * 1.1), 3.0), 0.0))
			box(spot.x - half, spot.y + 4 + k, half * 2.0, 1, MID if k % 8 else MID.darkened(0.2))
	# A furnace like a head with its mouth open.
	dome(214, 330, 58, MID)
	box(156, 330, 116, 90, MID)
	box(196, 200, 36, 80, MID)
	box(192, 200, 44, 5, MID.lightened(0.1))
	opening(214, 404, 26, 52, MID.darkened(0.55))
	opening(214, 404, 20, 14, EMBER)
	for side: int in [-1, 1]:
		opening(214 + side * 24, 326, 6, 14, MID.darkened(0.55))
	big_pipe(430, 0, 420, 26, MID)
	lying_pipe(430, 210, 150, 15, MID)
	big_pipe(566, 210, 420, 16, MID.darkened(0.06))
	big_pipe(690, 60, 420, 34, MID)
	ground(24, 14, MID.darkened(0.1))

# --- What grew over it ---
func roots_far() -> void:
	roof(66, 30, FAR, 5)
	for x: int in [60, 250, 420, 640]:
		root(Vector2(x, 0), Vector2(x + pick(-60, 60), 420), pick(24, 46), FAR)
	for spot: Vector3 in [Vector3(150, 110, 66), Vector3(330, 170, 84), Vector3(540, 130, 58), Vector3(590, 74, 40), Vector3(720, 150, 74)]:
		toadstool(spot.x, 380, spot.y, spot.z, FAR.darkened(0.05))
	tower(476, 372, 24, 120, FAR)
	tower(20, 372, 18, 90, FAR)
	ground(56, 18, FAR.darkened(0.08))

func roots_mid() -> void:
	roof(24, 18, MID, 0)
	root(Vector2(110, 0), Vector2(60, 420), 56, MID)
	root(Vector2(120, 120), Vector2(280, 420), 26, MID)
	root(Vector2(90, 60), Vector2(-60, 300), 18, MID)
	root(Vector2(470, 0), Vector2(520, 420), 44, MID)
	root(Vector2(490, 150), Vector2(380, 420), 22, MID)
	root(Vector2(480, 80), Vector2(660, 330), 20, MID)
	toadstool(330, 410, 116, 92, MID)
	toadstool(372, 410, 62, 48, MID.darkened(0.08))
	toadstool(640, 410, 96, 70, MID)
	for k in 26:   # threads from the roof
		var x := pick(0, wide)
		box(x, 0, 1, pick(40, 130), MID.darkened(0.1))
	ground(26, 16, MID.darkened(0.1))

# --- Where they worked their magic ---
func mage_far() -> void:
	roof(50, 24, FAR, 6)
	for x: int in [0, 190, 380, 570]:   # one nave after another
		box(x, 96, 176, 330, FAR)
		for k in 3:
			window(x + 32 + k * 56, 372, 20, 190 if k == 1 else 156, FAR)
		box(x - 3, 92, 182, 6, FAR.lightened(0.12))
		box(x, 104, 176, 1, FAR.darkened(0.25))
		if dice.randf() < 0.5:
			crumble(x - 3, 92, 182, 26)
	for x: int in [182, 562]:
		obelisk(x, 372, 14, 220, FAR.darkened(0.06))
	ground(50, 10, FAR.darkened(0.08))

func mage_mid() -> void:
	roof(22, 14, MID, 4)
	# A thing for measuring the sky, that nobody winds any more.
	ring(150, 210, 84, 4, MID)
	ring(150, 210, 66, 3, MID, 0.2)
	ring(150, 210, 44, 3, MID)
	ring(150, 210, 20, 3, MID)
	box(140, 290, 20, 130, MID)
	box(126, 350, 48, 8, MID.lightened(0.08))
	chain(150, 0, 126, MID.darkened(0.1))
	column(280, 60, 420, 26, MID, false)
	column(404, 60, 420, 26, MID, false)
	box(270, 40, 170, 22, MID)
	crumble(270, 40, 170, 9)
	cloth(330, 62, 34, 110, MID.darkened(0.15))
	giant(520, 424, 250, MID, false)
	# Pieces that never came down.
	for spot: Vector3 in [Vector3(620, 150, 44), Vector3(676, 214, 30), Vector3(60, 330, 34), Vector3(610, 250, 18), Vector3(352, 250, 30)]:
		hanging_rock(spot.x, spot.y, spot.z, MID)
	column(700, 236, 420, 24, MID, true)
	ground(24, 12, MID.darkened(0.1))

# --- Where they were put away ---
func crypt_far() -> void:
	roof(40, 14, FAR, 3)
	for row in 5:
		var base := 128 + row * 62
		box(0, base - 60, wide, 60, FAR.darkened(0.03 * (row % 2)))
		box(0, base - 61, wide, 3, FAR.lightened(0.1))
		for k in 19:
			var x := 20 + k * 40
			opening(x, base - 6, 11, 42, FAR.darkened(0.5))
			if dice.randf() < 0.7:
				sleeper(x, base - 6, 34, FAR.darkened(0.14))
	for k in 5:   # and where the wall has gone altogether
		var x := pick(0, wide)
		opening(x, 420, pick(18, 34), pick(140, 280))
	ground(40, 8, FAR.darkened(0.08))

func crypt_mid() -> void:
	roof(24, 12, MID, 3)
	for x: int in [40, 210, 400, 590]:
		column(x, 70, 420, 28, MID, x == 400)
		if x != 400:
			box(x - 12, 50, 52, 22, MID)
	arcade(250, 420, 2, 26, 128, 1, MID)
	for x: int in [130, 500, 690]:
		chain(x, 0, pick(90, 170), MID.darkened(0.1))
		sleeper(x, 414, 110, MID.darkened(0.04))
	ground(18, 8, MID.darkened(0.1))
