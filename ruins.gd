# Paints the background: cliffs cut into giant stairs, and the temple at the top of them,
# worn down by wind and filling up with sand. Each layer is one long picture running behind
# every room, so the rooms look out on different parts of the same place.
#
# Everything is painted in greys; art/backdrop.gdshader turns it into stone and fades it
# into the dust. FALL isn't a real color but a mark: the shader makes it run.
extends RefCounted

const NOTHING := Color(0, 0, 0, 0)
const FALL := Color(0, 0, 1)       # falling sand

var img: Image
var wide: int
var tall: int
var dice := RandomNumberGenerator.new()

func _init(size: Vector2i, number: int) -> void:
	wide = size.x
	tall = size.y
	dice.seed = number
	img = Image.create(wide, tall, false, Image.FORMAT_RGBA8)

func picture() -> ImageTexture:
	return ImageTexture.create_from_image(img)

# --- Brushes ---
func box(x: float, y: float, w: float, h: float, color: Color) -> void:
	img.fill_rect(Rect2i(int(x), int(y), int(w), int(h)), color)

func pick(from: int, to: int) -> int:
	return dice.randi_range(from, to)

# An arched opening you can see through, standing on `base`.
func opening(center: float, base: float, half: float, height: float, color := NOTHING) -> void:
	for k in int(height):
		var up := height - k   # rows left to the floor
		var into := k / (half * 1.25)
		var reach := half if into >= 1.0 else half * sqrt(1.0 - (1.0 - into) * (1.0 - into))
		box(center - roundf(reach), base - up, roundf(reach) * 2, 1, color)

func dune(base: float, height: float, length: float, turn: float, color: Color) -> void:
	for x in wide:
		var wave := sin(x / length + turn) * 0.6 + sin(x / length * 2.3 + turn * 3.0) * 0.28 + sin(x / length * 0.41 + turn) * 0.5
		var top := base - wave * height
		box(x, top, 1, tall - top, color)
		# The side facing away from the sun.
		if cos(x / length + turn) < 0.1:
			box(x, top + 2, 1, 5 + wave * 3, color.darkened(0.1))

func dome(center: float, base: float, radius: float, color: Color) -> void:
	for y in int(radius):
		var half := roundf(sqrt(radius * radius - y * y))
		box(center - half, base - y, half * 2, 1, color)
	box(center - 1, base - radius - 5, 2, 6, color)

# A broken, uneven top edge: bites taken out of a wall.
func crumble(x: float, y: float, w: float, deep: int) -> void:
	var at := x
	var bite := pick(0, deep)
	while at < x + w:
		var step := pick(2, 6)
		bite = clampi(bite + pick(-4, 4), 0, deep)
		box(at, y, minf(step, x + w - at), bite, NOTHING)
		at += step

func tower(x: float, base: float, w: float, h: float, color: Color) -> void:
	box(x, base - h, w, h + 60, color)
	box(x - 2, base - h + 7, w + 4, 3, color.lightened(0.06))
	box(x - 1, base - h * 0.55, w + 2, 2, color.darkened(0.1))
	for row in int(h / 16.0) - 1:
		for k in int(w / 9.0):
			if dice.randf() < 0.55:
				opening(x + 5 + k * 9, base - h + 24 + row * 16, 1.5, 6, color.darkened(0.4))
	match pick(0, 2):
		0: dome(x + w / 2, base - h, w / 2 - 1, color)
		1: crumble(x, base - h, w, 9)
		2:
			for k in int(w / 6.0) + 1:
				box(x + k * 6, base - h - 4, 3, 4, color)

func column(x: float, top: float, base: float, w: float, color: Color, broken: bool) -> void:
	box(x, top, w, base - top, color)
	for k in range(2, int(w) - 1, 3):
		box(x + k, top, 1, base - top, color.darkened(0.12))
	for y in range(int(top) + pick(14, 24), int(base), pick(22, 30)):
		box(x, y, w, 1, color.darkened(0.25))
	if broken:
		crumble(x, top, w, 8)
	else:
		box(x - 2, top + 3, w + 4, 3, color)
		box(x - 4, top, w + 8, 3, color.lightened(0.05))

func chain(x: float, top: float, length: float, color: Color) -> void:
	for y in range(0, int(length), 4):
		box(x, top + y, 1, 3, color)
		box(x - 1, top + y + 1, 3, 1, color)

# Torn cloth, longer in some places than others.
func cloth(x: float, y: float, w: float, h: float, color: Color) -> void:
	box(x - 2, y - 2, w + 4, 2, color.darkened(0.5))
	for k in int(w):
		var hem := h - absf(sin(k * 1.3)) * 7 - absf(sin(k * 0.37)) * 9
		box(x + k, y, 1, hem, color if k % 5 < 3 else color.darkened(0.16))
	for k in range(2, int(w) - 3, 5):
		box(x + k, y + h * 0.35, 2, 2, color.lightened(0.16))

# Rock hanging down, rough and pointed.
func spike(x: float, y: float, w: float, length: float, color: Color) -> void:
	var turn := dice.randf() * 9.0
	for k in int(length):
		var half := w * 0.5 * pow(1.0 - k / length, 1.4) + sin(k * 0.35 + turn) * 0.9
		if half > 0.3:
			box(x - half + sin(k * 0.09 + turn) * 2.0, y + k, maxf(half * 2.0, 1.0), 1, color)

# A cliff cut into huge steps, climbing one way (way = 1: to the right).
func stairs(x: float, base: float, steps: int, w: float, h: float, way: int, color: Color) -> void:
	for k in steps:
		var at := x + k * w if way > 0 else x
		var high := (k + 1) * h
		box(at, base - high, (steps - k) * w, high + 200, color)
		# A worn lip on every step, and a few blocks missing.
		box(at - 1, base - high, (steps - k) * w + 2, 2, color.lightened(0.10))
		box(at, base - high + 2, (steps - k) * w, 1, color.darkened(0.22))
		if dice.randf() < 0.5:
			box(at + pick(2, maxi(int((steps - k) * w) - 8, 3)), base - high, pick(4, 9), pick(2, 4), NOTHING)

# A needle of rock the wind has eaten into, narrow at the waist.
func needle(x: float, base: float, w: float, h: float, color: Color) -> void:
	var turn := dice.randf() * 9.0
	for k in int(h) + 60:
		var up := k / h
		var half := w * 0.5 * (0.35 + 0.65 * minf(up, 1.0)) + sin(k * 0.13 + turn) * w * 0.10 + sin(k * 0.5) * 0.7
		if k < h * 0.16:
			half += w * 0.18
		box(x - half, base - h + k, half * 2.0, 1, color if (k + int(turn)) % 13 else color.darkened(0.12))

func obelisk(x: float, base: float, w: float, h: float, color: Color) -> void:
	for k in int(h) + 60:
		var half := minf(w * 0.30 + k * w * 0.20 / h, w * 0.5) if k > w * 0.5 else k * 0.6
		box(x - half, base - h + k, maxf(half * 2.0, 1.0), 1, color)
	for row in int(h / 9.0) - 1:   # writing
		box(x - 1 - row % 2, base - h + w + row * 9, 3, 2, color.darkened(0.3))
		box(x + (row % 3) - 1, base - h + w + 3 + row * 9, 1, 3, color.darkened(0.3))

# A bell on a chain, big enough to stand under.
func bell(x: float, top: float, down: float, r: float, color: Color) -> void:
	chain(x, top, down, color.darkened(0.15))
	for k in int(r * 2.0):
		var way := k / (r * 2.0)
		var half := r * (0.42 + 0.34 * sqrt(way) + 0.30 * pow(way, 5.0))
		box(x - half, top + down + k, half * 2.0, 1, color if k % 7 else color.darkened(0.2))
	box(x - r * 1.08, top + down + r * 2.0 - 2, r * 2.16, 2, color.lightened(0.12))
	box(x - 1, top + down + r * 2.0, 3, 3, color.darkened(0.3))

# A giant statue in robes, worn almost smooth. Sand runs out of the hands. Some have lost
# their heads.
func giant(x: float, base: float, high: float, color: Color, headless: bool) -> void:
	var w := high * 0.30
	for y in int(high * 0.76):   # the robe
		var down := y / (high * 0.76)
		var half := w * (0.62 + 0.52 * down * down)
		box(x - half, base - high * 0.76 + y, half * 2, 1, color)
		for fold in range(-3, 4):
			box(x + fold * half * 0.28, base - high * 0.76 + y, 1, 1, color.darkened(0.22 if down > 0.3 else 0.0))
	for y in int(w * 0.5):       # shoulders
		var half := w * (0.66 + 0.30 * sqrt(y / (w * 0.5)))
		box(x - half, base - high * 0.76 + y, half * 2, 1, color.lightened(0.05))
	if headless:
		crumble(x - w, base - high * 0.76, w * 2.0, 6)
	var hood := 0.0 if headless else high * 0.135
	for y in range(-int(hood), int(hood * 1.5)):
		var half := hood * sqrt(maxf(1.0 - pow(y / (hood * 1.02), 2.0), 0.0)) if y < 0 else hood * (1.0 + y / hood * 0.18)
		box(x - half, base - high * 0.84 + y, half * 2, 1, color.lightened(0.08))
	for y in range(-int(hood * 0.55), int(hood * 0.95)):
		var half := hood * 0.58 * sqrt(maxf(1.0 - pow((y - hood * 0.2) / (hood * 0.78), 2.0), 0.0))
		box(x - half, base - high * 0.84 + y, half * 2, 1, color.darkened(0.45))
	# Cupped hands, always running over.
	var hands := base - high * 0.46
	box(x - 3, hands + 2, 6, base - hands, FALL)
	box(x - w * 0.42, hands - 2, w * 0.84, 3, color.lightened(0.16))
	box(x - w * 0.30, hands + 1, w * 0.60, 3, color.lightened(0.04))

# --- Layers, farthest first ---
# Cliffs so big that they have weather.
func paint_far() -> void:
	var rock := Color(0.52, 0.52, 0.52)
	var base := tall * 0.86
	var x := pick(-20, 10)
	while x < wide:
		match maxi(pick(-1, 3), 0):   # mostly steps
			0:
				# Up one side of a mountain, down the other.
				var steps := pick(8, 12)
				var w := pick(8, 12)
				var h := pick(10, 15)
				stairs(x, base, steps, w, h, 1, rock)
				stairs(x + steps * w - 2, base, steps - 2, w, h, -1, rock.darkened(0.06))
				tower(x + steps * w - 12, base - steps * h + 4, 12, pick(16, 34), rock)
				x += steps * w * 2 + pick(-40, 10)
			1:
				needle(x + 12, base, pick(12, 26), pick(50, 120), rock)
				x += pick(26, 60)
			2:
				obelisk(x + 8, base, pick(6, 10), pick(60, 100), rock)
				x += pick(18, 40)
			3:
				var w := pick(8, 14)
				tower(x, base, w, pick(36, 84), rock)
				x += w + pick(6, 34)
	dune(base + 2, 9, 60, 0.4, rock.darkened(0.04))

func paint_city() -> void:
	var stone := Color(0.52, 0.52, 0.52)
	var base := tall * 0.82
	var x := pick(0, 14)
	var last := -1
	while x < wide:
		var kind := pick(0, 8) % 7
		if kind == last:
			kind = (kind + 1) % 7
		last = kind
		match kind:
			0:   # a judge
				var high := pick(110, 165)
				giant(x + 38, base + 30, high, stone, dice.randf() < 0.35)
				x += 78 + pick(10, 34)
			1:   # a line of arches that used to carry water
				var spans := pick(2, 4)
				box(x, base - 62, spans * 30 + 8, 160, stone)
				for k in spans:
					opening(x + 19 + k * 30, base + 40, 10, 88)
				crumble(x, base - 62, spans * 30 + 8, 8)
				x += spans * 30 + pick(20, 44)
			2:
				var steps := pick(6, 9)
				var way := 1 if dice.randf() < 0.6 else -1
				var w := pick(13, 19)
				var h := pick(18, 25)
				stairs(x, base, steps, w, h, way, stone)
				obelisk(x + (steps * w - 8 if way > 0 else 8), base - steps * h, 9, 46, stone)
				x += steps * w + pick(6, 26)
			3:
				obelisk(x + 8, base, pick(11, 16), pick(80, 140), stone)
				x += pick(34, 60)
			4:   # a dome on a drum
				var r := pick(18, 28)
				box(x, base - 34, r * 2 + 6, 140, stone)
				dome(x + r + 3, base - 34, r, stone)
				for k in range(8, r * 2, 11):
					opening(x + k, base - 12, 3, 15, stone.darkened(0.4))
				x += r * 2 + pick(18, 44)
			5:
				needle(x + 18, base, pick(24, 40), pick(80, 150), stone)
				x += pick(46, 76)
			6:   # sand pouring off a cliff
				var steps := pick(3, 4)
				stairs(x, base, steps, 16, 30, 1, stone)
				box(x + steps * 16 - 10, base - steps * 30 + 2, 6, steps * 30, FALL)
				x += steps * 16 + pick(14, 40)
	dune(base + 22, 11, 56, 1.1, stone.darkened(0.06))

func paint_near() -> void:
	var stone := Color(0.50, 0.50, 0.50)
	var x := pick(4, 16)
	while x < wide:
		match pick(0, 5):
			0:   # a row of columns holding up a beam
				var many := pick(2, 4)
				var top := pick(int(tall * 0.25), int(tall * 0.5))
				for k in many:
					column(x + k * 32, top + 12, tall, 11, stone, false)
				box(x - 8, top, many * 32 - 5, 12, stone)
				box(x - 10, top + 9, many * 32 - 1, 2, stone.darkened(0.25))
				crumble(x - 8, top, many * 32 - 5, 7)
				cloth(x + 14, top + 12, 15, pick(34, 62), stone.darkened(0.18))
				if many > 2:
					bell(x + 54, top + 12, pick(10, 24), 7, stone.darkened(0.1))
				x += many * 32 + pick(30, 70)
			1:   # broken columns
				for k in pick(2, 3):
					column(x, pick(int(tall * 0.45), int(tall * 0.8)), tall, pick(10, 15), stone, true)
					x += pick(24, 42)
				x += pick(10, 40)
			2:
				var steps := pick(3, 5)
				stairs(x, tall * 0.86, steps, pick(16, 24), pick(14, 22), -1 if dice.randf() < 0.5 else 1, stone)
				x += steps * 20 + pick(20, 50)
			3:
				needle(x + 18, tall * 0.92, pick(20, 36), pick(90, 190), stone)
				x += pick(56, 96)
			4:   # one arch, still standing
				var top := tall * dice.randf_range(0.40, 0.6)
				box(x, top, 64, tall, stone)
				opening(x + 32, tall, 23, tall - top - 14)
				crumble(x, top, 64, 9)
				x += 64 + pick(30, 70)
			5:
				obelisk(x + 10, tall * 0.9, pick(15, 20), pick(120, 180), stone)
				x += pick(50, 90)
	dune(tall * 0.92, 9, 44, 4.0, stone.darkened(0.1))

# What's still standing of the wall right behind you: tall piers with a broken arch
# between some of them, and bells that nobody rings.
func paint_wall() -> void:
	var stone := Color(0.46, 0.46, 0.46)
	var dark := stone.darkened(0.30)
	var pale := stone.lightened(0.10)
	@warning_ignore("integer_division")
	var storey := tall / 2
	for floor_at: int in [tall + 6, storey + 4]:
		var x := pick(-10, 40)
		# The upper row stands on piers that go all the way down.
		var foot := float(tall + 6)
		while x < wide:
			var half := pick(38, 58)
			var high := pick(118, 160)
			var pier := pick(18, 30)
			var top := floor_at - high - 22
			var fallen := dice.randf()
			if fallen < 0.55:   # the arch is still up
				box(x, top, half * 2 + pier * 2, 24 + half, stone)
				opening(x + pier + half, floor_at, half + 4, high + 5, dark)
				opening(x + pier + half, floor_at, half, high)
				box(x + pier + half - 4, floor_at - high - 9, 8, 11, pale)
				crumble(x, top, half * 2 + pier * 2, 10)
				box(x + 2, top + 12, half * 2 + pier * 2 - 4, 2, dark)
				if fallen < 0.30:
					bell(x + pier + half, floor_at - high, pick(12, 40), pick(9, 13), stone.darkened(0.12))
				else:
					cloth(x + pier + half + pick(-24, 4), floor_at - high + 4, 18, pick(40, 80), dark)
			for side in 2:
				var at := x + side * (half * 2 + pier)
				var from := top + 8 if fallen < 0.55 else floor_at - pick(30, 130)
				if fallen >= 0.55 and floor_at < tall:
					continue
				column(at, from, foot, pier, stone, fallen >= 0.55)
				if from < floor_at - 90:
					carve(at + pier / 2.0 - 1, floor_at - 74, dark, pale)
				box(at - 3, floor_at - 9, pier + 6, 9, stone.lightened(0.04))
			x += half * 2 + pier * 2 + pick(50, 130)
		# Rubble and drifts along the bottom.
		for at in wide if floor_at > tall else 0:
			var heap := sin(at * 0.05 + floor_at) * 6.0 + sin(at * 0.017) * 8.0 + sin(at * 0.31) * 1.5
			if heap > 0.0:
				box(at, floor_at - heap, 1, heap + 4, stone.lightened(0.05))

# A worn carving: a sun with an eye in it, over waves of sand.
func carve(x: float, y: float, dark: Color, pale: Color) -> void:
	for turn in 40:
		var way := Vector2.from_angle(turn * TAU / 40)
		box(x + way.x * 9, y + way.y * 9, 1, 1, dark)
		if turn % 5 == 0:
			for r in range(11, 15):
				box(x + way.x * r, y + way.y * r, 1, 1, dark)
	for k in range(-6, 7):
		var lid := roundf(3.4 * sqrt(1.0 - k * k / 42.0))
		box(x + k, y - lid, 1, lid * 2, dark)
	box(x - 1, y - 2, 3, 3, pale)
	for row in 3:
		for k in 25:
			box(x - 12 + k, y + 19 + row * 5 + roundf(sin(k * 0.55 + row) * 1.4), 1, 1, dark)
