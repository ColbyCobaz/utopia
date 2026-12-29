# Paints what the mages left behind: one big picture for each room, standing right behind
# you. The story is all in here, and nowhere else is it written down.
extends "res://ruins.gd"

const PALE := Color("d9c09a")
const STONE := Color("a8866a")
const DIM := Color("6f5648")
const DEEP := Color("33262a")
const BRONZE := Color("7c6a4a")
const GOLD := Color("e0b050")
const RED := Color("8e3a34")
const RING := Color("8a60e0")

# A stone mage: a hood with nothing in it but dark, a long robe, and a ring in the chest,
# like the one on your cloak. hands: "" for none, "out" to hold something, "down" for prayer.
func mage(x: float, base: float, high: float, tone: Color, hands := "out", broken := 0.0, ring := true) -> void:
	var wide := high * 0.25
	var top := base - high
	for k in int(high * 0.80):
		var y := top + high * 0.20 + k
		var down := k / (high * 0.80)
		var half := wide * (0.62 + 0.42 * down * down + 0.16 * sin(minf(down * 6.0, 1.57)))
		if down > 0.78:
			half *= 1.0 + (down - 0.78) * 0.5
		row(x, y, half, tone, down)
	# The hood, leaning forward a little.
	if broken < 0.5:
		var r := high * 0.13
		var middle := top + r * 1.15
		for k in range(-int(r * 1.15), int(r * 1.35)):
			var part := k / r
			# Comes to a soft point at the top.
			var half := r * pow(maxf(1.0 + part / 1.16, 0.0), 0.62) if part < 0.0 else r * (1.0 + part * 0.22)
			row(x, middle + k, half, tone.lightened(0.05), 0.0, false)
		for k in range(-int(r * 0.62), int(r * 0.95)):
			# The opening: narrow at the brow, wide at the bottom, in deep shadow.
			var part := clampf((k + r * 0.62) / (r * 1.55), 0.0, 1.0)
			var half := r * (0.18 + 0.52 * sqrt(part)) if part < 0.9 else r * 0.62
			box(x - half - maxf(r * 0.09, 1.0), middle + k, half * 2.0 + maxf(r * 0.18, 2.0), 1, tone.lightened(0.16))
			box(x - half, middle + k, half * 2.0, 1, DEEP.darkened(0.45))
			box(x + half * 0.72, middle + k, half * 0.28, 1, DEEP.darkened(0.15))
		# A scarf of stone.
		for k in int(r * 0.55):
			row(x, middle + r * 1.10 + k, r * (1.30 + 0.25 * sin(k / (r * 0.55) * PI)), tone.lerp(PALE, 0.35), 0.0, false)
	else:
		crumble(x - wide, top + high * 0.20, wide * 2.0, int(high * 0.06))
	if ring:
		disc(x, top + high * 0.47, high * 0.046, DEEP.darkened(0.4))
		hoop(x, top + high * 0.47, high * 0.052, maxf(high * 0.016, 2.0), GOLD.darkened(0.08))
	if hands == "out":
		# Sleeves reaching forward, and two open palms side by side.
		for side: float in [-1.0, 1.0]:
			for k in int(high * 0.25):
				var part := k / (high * 0.25)
				var at := x + side * lerpf(wide * 0.86, wide * 0.42, part)
				box(at - wide * 0.17, top + high * 0.36 + k, wide * 0.34, 1, tone.darkened(0.05 if side > 0.0 else 0.24))
			box(x + side * wide * 0.36 - wide * 0.30, top + high * 0.60, wide * 0.60, high * 0.024, tone.lightened(0.16))
			for finger in 4:
				box(x + side * wide * 0.36 - wide * 0.28 + finger * wide * 0.15, top + high * 0.585, maxf(wide * 0.09, 1.0), high * 0.02, tone.lightened(0.10))
	elif hands == "down":
		for k in int(high * 0.18):
			var part := k / (high * 0.18)
			box(x - wide * 0.34 * (1.0 - part * 0.5), top + high * 0.42 + k, wide * 0.68 * (1.0 - part * 0.5), 1, tone.darkened(0.16))

# One row of robe: dark on the left, light on the right, with folds.
func row(x: float, y: float, half: float, tone: Color, down: float, folds := true) -> void:
	box(x - half, y, half * 2.0, 1, tone)
	box(x - half, y, half * 0.42, 1, tone.darkened(0.34))
	box(x - half * 0.58, y, half * 0.30, 1, tone.darkened(0.16))
	box(x + half * 0.52, y, half * 0.34, 1, tone.lightened(0.10))
	box(x + half - maxf(half * 0.06, 1.0), y, maxf(half * 0.06, 1.0), 1, tone.lightened(0.26))
	if folds and down > 0.12 and half > 5.0:
		for k in range(-3, 4):
			var at := x + half * (k * 0.27 + 0.03 * sin(y * 0.05 + k))
			box(at, y, maxf(half * 0.035, 1.0), 1, tone.darkened(0.30))
			box(at + maxf(half * 0.035, 1.0), y, 1, 1, tone.lightened(0.08))

func disc(x: float, y: float, r: float, color: Color) -> void:
	for k in range(-int(r), int(r) + 1):
		var half := sqrt(maxf(r * r - k * k, 0.0))
		box(x - half, y + k, half * 2.0, 1, color)

func hoop(x: float, y: float, r: float, thick: float, color: Color) -> void:
	for turn in int(r * 7.0) + 12:
		var way := Vector2.from_angle(turn * TAU / (int(r * 7.0) + 12))
		box(x + way.x * r - thick / 2.0, y + way.y * r - thick / 2.0, maxf(thick, 1.0), maxf(thick, 1.0),
			color.lightened(0.25) if way.dot(Vector2(0.6, -0.8)) > 0.4 else color.darkened(0.25) if way.dot(Vector2(0.6, -0.8)) < -0.4 else color)

# Their writing: hooks, dots and bars in columns.
func writing(x: float, y: float, columns: int, rows: int, color: Color) -> void:
	for a in columns:
		for b in rows:
			var sign := pick(0, 5)
			var at := Vector2(x + a * 6, y + b * 6)
			if sign == 0:
				continue
			box(at.x, at.y, 1 + sign % 3, 1, color)
			box(at.x + (sign * 2) % 3, at.y + 1, 1, 2 + sign % 2, color)
			if sign > 3:
				box(at.x + 2, at.y + 3, 1, 1, color)

# A tiny person in a hood, for the wall pictures.
func small(x: float, base: float, high: float, color: Color, arms := 0) -> void:
	for k in int(high):
		var down := k / high
		var half := high * (0.12 + 0.02 * k if down < 0.3 else 0.13 + 0.16 * down)
		if down < 0.3:
			half = high * 0.13 * sqrt(maxf(1.0 - pow(down / 0.15 - 1.0, 2.0), 0.0)) + 0.6
		box(x - half, base - high + k, half * 2.0, 1, color)
	if arms != 0:
		for k in int(high * 0.4):
			box(x + arms * (high * 0.12 + k), base - high * 0.58 - k * 0.45, 1.5, 1.5, color)

func ringlet(x: float, y: float, r: float, color: Color) -> void:
	for turn in int(r * 7) + 6:
		var way := Vector2.from_angle(turn * TAU / (int(r * 7) + 6))
		box(x + way.x * r, y + way.y * r, 1, 1, color)

func frame(x: float, y: float, w: float, h: float) -> void:
	box(x, y, w, h, DIM.darkened(0.12))
	box(x + 2, y + 2, w - 4, h - 4, DIM.darkened(0.30))
	box(x, y, w, 1, STONE)
	box(x + w - 1, y, 1, h, STONE.darkened(0.1))
	for k in range(4, int(w) - 4, 5):
		box(x + k, y + h - 2, 2, 1, STONE.darkened(0.2))

# --- The Gate ---
func paint_gate() -> void:
	var middle := 710.0
	var base := 338.0
	# The front of the temple, cut straight out of a cliff.
	for y in range(0, 352):
		var reach := 214.0 + 7.0 * sin(y * 0.021) + (0.0 if y > 44 else (44 - y) * -1.6)
		box(middle - reach, y, reach * 2.0, 1, DIM.darkened(0.06 + 0.10 * sin(y * 0.11) * sin(y * 0.031)))
	for y in range(8, 340, 17):
		box(middle - 212, y, 424, 1, DIM.darkened(0.34))
		for x in range(int(middle) - 210 + (y / 17 % 2) * 15, int(middle) + 210, 31):
			box(x, y, 1, 17, DIM.darkened(0.30))
	# Great piers and a lintel with an eye.
	for side: float in [-1.0, 1.0]:
		box(middle + side * 84 - 17, 44, 34, 296, STONE.darkened(0.10))
		box(middle + side * 84 + 11, 44, 5, 296, PALE.darkened(0.08))
		box(middle + side * 84 - 17, 44, 8, 296, DIM.darkened(0.2))
		for y in range(70, 330, 26):
			box(middle + side * 84 - 17, y, 34, 2, DIM.darkened(0.2))
		writing(middle + side * 84 - 7, 82, 3, 38, DIM.darkened(0.35))
		box(middle + side * 84 - 22, 320, 44, 20, STONE)
		box(middle + side * 84 - 22, 320, 44, 2, PALE)
	box(middle - 112, 22, 224, 28, STONE)
	box(middle - 112, 22, 224, 3, PALE)
	box(middle - 112, 47, 224, 3, DEEP)
	box(middle - 122, 14, 244, 9, STONE.lightened(0.08))
	for x in range(int(middle) - 104, int(middle) + 104, 9):
		box(x, 30, 4, 12, DIM)
	# The doors: bronze, taller than anything needs to be. Something once leaned on them
	# from the inside.
	box(middle - 67, 50, 134, 290, DEEP)
	for side: float in [-1.0, 1.0]:
		for y in range(52, 340):
			var bulge := 5.0 * exp(-pow((y - 200.0) / 46.0, 2.0))
			box(middle + (1 if side > 0 else -65), y, 64, 1, BRONZE.darkened(0.16 + 0.12 * sin(y * 0.35 + bulge)))
		var left := middle + (1.0 if side > 0.0 else -65.0)
		for y in range(60, 330, 44):
			box(left + 5, y, 54, 34, BRONZE.darkened(0.30))
			box(left + 5, y, 54, 1, BRONZE.darkened(0.5))
			box(left + 5, y + 33, 54, 1, BRONZE.lightened(0.18))
			for x: int in [8, 54]:
				box(left + x, y + 3, 3, 3, GOLD.darkened(0.2))
				box(left + x, y + 28, 3, 3, GOLD.darkened(0.2))
	hoop(middle, 176, 44, 5, GOLD.darkened(0.12))
	hoop(middle, 176, 34, 2, GOLD.darkened(0.3))
	disc(middle, 176, 29, BRONZE.darkened(0.45))
	for turn in 8:
		var way := Vector2.from_angle(turn * TAU / 8.0 + 0.39)
		for r in range(30, 44):
			box(middle + way.x * r - 1, 176 + way.y * r - 1, 2, 2, GOLD.darkened(0.3))
	disc(middle, 176, 9, DEEP)
	box(middle, 52, 1, 288, Color("120c10"))
	for k in 11:   # dents, from inside
		disc(middle + pick(-46, 46), pick(210, 320), pick(3, 6), BRONZE.lightened(0.14))
	# Two of them stand guard. One has lost its head to the desert.
	mage(middle - 152, 342, 268, STONE.darkened(0.04), "out")
	mage(middle + 154, 342, 268, STONE.darkened(0.10), "out", 1.0)
	# The head lies where it fell.
	for k in range(-22, 23):
		var half := 24.0 * sqrt(maxf(1.0 - pow(k / 23.0, 2.0), 0.0))
		row(556, 326 + k, half, STONE, 0.0, false)
	disc(550, 330, 12, DEEP.darkened(0.3))
	column(475, 240, 350, 13, STONE.darkened(0.15), false)
	# Small shrines along the road, for people your size.
	for x: int in [180, 288, 420]:
		column(x, 262 + (x * 7) % 31, 350, 9, DIM, true)
		cloth(x - 3, 282 + (x * 7) % 31, 14, 26, RED)

# --- The Hall ---
func paint_hall() -> void:
	# Under the floor: they put the faces on, and stopped looking like themselves.
	frame(478, 510, 58, 34)
	for k in 3:
		small(490 + k * 16, 540, 22, STONE.darkened(0.1 * k), 0)
		mask(490 + k * 16, 520, 3)
	# Ribs of stone, higher than the light reaches.
	for x: int in [44, 178, 356, 502, 640]:
		for y in range(38, 502):
			var reach := 15.0 + 26.0 * pow(maxf(1.0 - (y - 38) / 110.0, 0.0), 2.0)
			row(x, y, reach, DIM.darkened(0.16), 0.0, false)
		for y in range(150, 480, 48):
			box(x - 17, y, 34, 5, DIM.lightened(0.05))
			box(x - 17, y + 4, 34, 1, DEEP)
		box(x - 20, 484, 40, 18, DIM)
		box(x - 20, 484, 40, 2, STONE)
	# The biggest one, kneeling over the seal, and two more behind.
	mage(116, 502, 236, DIM.lightened(0.02), "down")
	mage(588, 502, 250, DIM.lightened(0.02), "out", 1.0)
	mage(429, 504, 330, STONE.darkened(0.06), "")
	# Its arms come down to the bowl.
	for side: float in [-1.0, 1.0]:
		for k in 96:
			var part := k / 96.0
			var at := 429.0 + side * (62.0 - 26.0 * part + 14.0 * sin(part * PI))
			box(at - 12, 300 + k, 24, 1, STONE.darkened(0.12 if side > 0.0 else 0.32))
			box(at + 10, 300 + k, 2, 1, PALE.darkened(0.1))
		box(429 + side * 34 - 16, 390, 32, 9, STONE.lightened(0.10))
	# Lines run from the bowl to the seal.
	for x: int in [396, 462]:
		for y in range(420, 500, 3):
			box(x, y, 1, 2, GOLD.darkened(0.45))
	# What happened, in four pictures. The last is out of reach of most of the light.
	picture_giving(148, 322)
	picture_making(236, 322)
	picture_hunger(520, 322)
	picture_leaving(520, 242)
	# People stood here, once. There are cloaks on the floor, and sand in them.
	for x: int in [92, 344, 372, 480, 514, 548]:
		empty_cloak(x, 500)

# They knelt, and were given a ring.
func picture_giving(x: float, y: float) -> void:
	frame(x, y, 74, 58)
	small(x + 50, y + 54, 46, STONE, -1)
	ringlet(x + 50, y + 28, 4, GOLD)
	for k in 3:
		small(x + 10 + k * 11, y + 54, 14, PALE.darkened(0.12))
	ringlet(x + 32, y + 24, 3, GOLD.lightened(0.2))

# Seas, fires and towers came out of it.
func picture_making(x: float, y: float) -> void:
	frame(x, y, 74, 58)
	small(x + 14, y + 54, 30, STONE, 1)
	ringlet(x + 32, y + 26, 6, GOLD.lightened(0.1))
	for k in 26:
		box(x + 39 + k, y + 24 + roundf(sin(k * 0.5) * 2.0 + k * 0.4), 2, 1, Color("5a8a94"))
		box(x + 39 + k, y + 28 + roundf(sin(k * 0.6 + 1.0) * 2.0 - k * 0.3), 2, 1, Color("b8623a"))
	for k in 4:
		box(x + 40 + k * 8, y + 46 - k % 2 * 5, 5, 10 + k % 2 * 5, PALE.darkened(0.25))
		box(x + 41 + k * 8, y + 44 - k % 2 * 5, 3, 2, PALE.darkened(0.15))

# Then it wouldn't close.
func picture_hunger(x: float, y: float) -> void:
	frame(x, y, 74, 58)
	disc(x + 38, y + 27, 13, Color("1a1022"))
	ringlet(x + 38, y + 27, 14, RING)
	ringlet(x + 38, y + 27, 17, RING.darkened(0.3))
	for k in 7:
		var way := Vector2.from_angle(k * TAU / 7.0 + 0.4)
		var at := Vector2(x + 38, y + 29) + way * Vector2(27, 19)
		small(at.x, at.y + 5, 9, PALE.darkened(0.15))
		for n in 6:
			box(at.x - way.x * n * 2.0, at.y - way.y * n * 1.5, 1, 1, GOLD.darkened(0.1))

# Only sand was left. And somebody small, going the other way, with a ring on.
func picture_leaving(x: float, y: float) -> void:
	frame(x, y, 74, 58)
	for k in 70:
		var high := 10.0 + 6.0 * sin(k * 0.09)
		box(x + 2 + k, y + 56 - high, 1, high, GOLD.darkened(0.42))
	for k in 60:
		box(x + pick(4, 68), y + pick(4, 44), 1, 1, GOLD.darkened(0.2))
	small(x + 58, y + 46, 13, Color("b23c44"))
	box(x + 57, y + 39, 2, 2, GOLD.lightened(0.2))
	for k in 5:
		box(x + 50 - k * 8, y + 47 + k % 2, 2, 1, DEEP)

func empty_cloak(x: float, base: float) -> void:
	for k in 7:
		var half := 3.0 + k * 1.1
		box(x - half, base - 7 + k, half * 2.0, 1, RED.darkened(0.35 + 0.05 * (k % 3)))
	box(x + 6, base - 3, 7, 2, RED.darkened(0.2))
	ringlet(x, base - 5, 2, GOLD.darkened(0.2))

# --- The Wells ---
# A face to put on over your own.
func mask(x: float, y: float, r: float, color := Color("d8c8a8")) -> void:
	for k in range(-int(r * 1.35), int(r * 1.35) + 1):
		var part := k / (r * 1.35)
		var half := r * sqrt(maxf(1.0 - part * part, 0.0)) * (1.0 - 0.25 * maxf(part, 0.0))
		box(x - half, y + k, half * 2.0 + 1.0, 1, color.darkened(0.12 * maxf(part, 0.0)))
	for side: float in [-1.0, 1.0]:
		box(x + side * r * 0.45 - (0.0 if side < 0.0 else r * 0.15), y - r * 0.35, maxf(r * 0.3, 1.0), maxf(r * 0.55, 1.0), DEEP.darkened(0.5))
	box(x, y - r * 1.1, 1, r * 0.6, RED)

func paint_wells() -> void:
	# Where they kept their faces. One hook is empty.
	for k in 8:
		var hook := Vector2(24 + (k % 4) * 15, 380 + (k / 4) * 17)
		box(hook.x, hook.y - 6, 1, 3, BRONZE)
		if k != 6:
			mask(hook.x, hook.y, 4)
	for x: int in [30, 150, 236]:
		column(x, 282, 360, 13, DIM, false)
	for k in 5:   # shelves of jars
		box(52, 306 + k * 11, 28, 1, DIM)
		for n in 5:
			if pick(0, 3) > 0:
				box(53 + n * 5, 301 + k * 11, 3, 5, [Color("5a8a94"), Color("8e3a34"), Color("6a5a9a"), BRONZE][pick(0, 3)])
	# Pipes, all leading down.
	for x: int in [121, 285]:
		box(x - 3, 150, 8, 152 if x < 200 else 88, BRONZE.darkened(0.2))
		box(x + 2, 150, 2, 152 if x < 200 else 88, BRONZE.lightened(0.15))
		for y in range(160, 300 if x < 200 else 236, 24):
			box(x - 5, y, 12, 4, BRONZE)
	# How to throw it all at once. Nobody has looked at this for a long time.
	picture_whirl(168, 300)
	# One of the letters looks like something you know. It's on every wall they broke.
	letter(172, 304)
	letter(476, 74)
	# The one who shut the door.
	seated(516, 104)
	writing(530, 68, 6, 4, DIM)

func picture_whirl(x: float, y: float) -> void:
	frame(x, y, 56, 34)
	small(x + 10, y + 31, 22, STONE, 1)
	for turn in 30:
		var r := 1.0 + turn * 0.18
		box(x + 10 + cos(turn * 0.6) * r, y + 18 + sin(turn * 0.6) * r, 1, 1, GOLD)
	disc(x + 32, y + 16, 4, GOLD.darkened(0.1))
	for k in 8:
		box(x + 20 + k, y + 17 - k % 2, 1, 1, GOLD.darkened(0.3))
	for row_at in range(int(y) + 3, int(y) + 31):
		if row_at < y + 9 or row_at > y + 23:
			box(x + 42, row_at, 6, 1, DIM.lightened(0.12))
	for k in 9:
		box(x + 39 + pick(0, 12), y + 9 + pick(0, 13), 2, 1, GOLD.darkened(0.3))

# Three bars and a spine, with a spiral growing out of it.
func letter(x: float, y: float) -> void:
	box(x, y, 1, 7, GOLD)
	for k in 3:
		box(x, y + k * 3, 4, 1, GOLD)

func seated(x: float, base: float) -> void:
	for k in 14:
		var half := 3.0 + k * 0.42
		box(x - half, base - 14 + k, half * 2.0, 1, RED.darkened(0.42 + 0.05 * (k % 2)))
	disc(x + 1, base - 17, 4, RED.darkened(0.35))
	disc(x + 2, base - 16, 2.4, Color("d8c8a8"))   # there's only bone in it
	box(x + 2, base - 17, 1, 1, DEEP)
	box(x + 4, base - 17, 1, 1, DEEP)
	ringlet(x, base - 8, 2, GOLD)
	box(x + 7, base - 2, 8, 2, Color("d8c8a8").darkened(0.2))

# --- The Shrine ---
func paint_shrine() -> void:
	for k in 9:   # ribs of the dome
		var way := (k - 4) / 4.0
		for y in range(28, 238):
			var half := 160.0 * sqrt(maxf(1.0 - pow((y - 170.0) / 142.0, 2.0), 0.0)) if y < 170 else 160.0
			box(224 + way * half - 2, y, 5, 1, DIM.darkened(0.15))
			box(224 + way * half + 2, y, 1, 1, STONE.darkened(0.1))
	hoop(224, 92, 26, 3, GOLD.darkened(0.25))
	hoop(224, 92, 20, 1, GOLD.darkened(0.4))
	writing(130, 120, 4, 13, DIM.lightened(0.1))
	writing(300, 110, 4, 7, DIM.lightened(0.1))
	mage(224, 238, 118, PALE.darkened(0.16), "out")
	for k in 4:
		box(180 - k * 8, 234 + k, 88 + k * 16, 2, PALE.darkened(0.2 + k * 0.06))
	for x: int in [160, 290, 330]:
		empty_cloak(x, 236)

# --- The Kiln ---
func paint_kiln() -> void:
	for x: int in [30, 300, 440]:
		for y in range(108, 422):
			row(x, y, 13.0 + 22.0 * pow(maxf(1.0 - (y - 108) / 90.0, 0.0), 2.0), DIM.darkened(0.2), 0.0, false)
	# The flue, going up from the kiln, and the arch over it.
	for y in range(100, 342):
		row(210, y, 26.0 + 30.0 * pow(maxf((y - 270) / 72.0, 0.0), 2.0), BRONZE.darkened(0.36), 0.0, false)
	for y in range(130, 330, 34):
		box(180, y, 60, 5, BRONZE.darkened(0.12))
		box(180, y, 60, 1, BRONZE.lightened(0.15))
	hoop(210, 306, 17, 3, GOLD.darkened(0.3))
	disc(210, 306, 12, DEEP.darkened(0.4))
	picture_whirl(286, 326)
	picture_making(350, 300)
	# The one who worked here, with the last of it still turning in their hands.
	mage(225, 420, 40, PALE.darkened(0.2), "out")
	for k in 5:   # shelves of jars
		box(100, 296 + k * 11, 30, 1, DIM)
		for n in 5:
			if pick(0, 3) > 0:
				box(101 + n * 6, 291 + k * 11, 3, 5, [GOLD.darkened(0.3), Color("8e3a34"), Color("6a5a9a"), BRONZE][pick(0, 3)])
	empty_cloak(402, 420)
	letter(340, 318)

# --- The Cloister ---
func paint_cloister() -> void:
	for x in range(150, 500, 58):   # the gallery's windows
		opening(x, 214, 9, 42, DEEP.darkened(0.2))
		ringlet(x, 172, 3, GOLD.darkened(0.3))
	for x: int in [40, 150, 270]:
		column(x, 300, 440, 13, DIM, false)
	column(424, 384, 440, 10, DIM, false)
	# Two rings, one purple and one pale blue, and somebody between them.
	frame(184, 330, 74, 58)
	ringlet(200, 360, 9, RING)
	ringlet(200, 360, 10, RING.darkened(0.3))
	ringlet(242, 360, 9, Color("5aa8c0"))
	ringlet(242, 360, 10, Color("3a7088"))
	small(200, 372, 14, PALE.darkened(0.1))
	small(242, 372, 14, PALE.darkened(0.1))
	for k in 6:
		box(212 + k * 3, 360, 1, 1, GOLD)
	# The same one, whirling, going up through the roof.
	frame(60, 330, 24, 58)
	for turn in 20:
		box(72 + cos(turn * 0.7) * (2.0 + turn * 0.2), 352 + sin(turn * 0.7) * (2.0 + turn * 0.2), 1, 1, GOLD)
	small(72, 357, 9, PALE)
	for k in 7:
		box(72, 362 + k * 3, 1, 2, GOLD.darkened(0.3))
	mage(352, 440, 52, PALE.darkened(0.16), "out")
	empty_cloak(330, 440)
	empty_cloak(470, 330)
	writing(444, 276, 5, 6, DIM.lightened(0.1))

# --- The Undergrowth ---
func paint_under() -> void:
	# Behind the water door: what the last face was for.
	frame(246, 288, 66, 38)
	for k in 15:
		var turn := k / 14.0
		disc(262 + turn * 30 + sin(turn * 7.0) * 5.0, 320 - turn * 18, 3, Color("6a4038") if k % 2 else Color("94604e"))
	mask(293, 299, 4)
	for k in 3:
		small(273 + k * 11, 323, 9, STONE, 0)
	# Towers that sank. The roots have had them since.
	for spot: Array in [[577, 306, 26], [705, 306, 22], [120, 330, 18], [380, 200, 14]]:
		box(spot[0] - spot[2] / 2.0, spot[1] - 74, spot[2], 76, DIM.darkened(0.3))
		box(spot[0] + spot[2] / 2.0 - 3, spot[1] - 74, 2, 76, DIM)
		opening(spot[0], spot[1] - 30, 4, 20, DEEP.darkened(0.3))
		crumble(spot[0] - spot[2] / 2.0, spot[1] - 74, spot[2], 16)
	mage(262, 204, 74, DIM, "down", 1.0)
	for x: int in [226, 344]:
		empty_cloak(x, 200)
	# What it leaves behind when it grows.
	for k in 9:
		var at := Vector2(610 + k * 7, 326 + absf(k - 4) * 1.4)
		disc(at.x, at.y, 5, Color("6a4038"))
		disc(at.x + 1, at.y - 1, 3, Color("94604e"))

# --- The Edge ---
func paint_edge() -> void:
	for x: int in [20, 118]:
		column(x, 130, 192, 10, DIM, false)
	picture_leaving(33, 131)
	small(214, 190, 13, DIM)   # somebody else stood here, looking
