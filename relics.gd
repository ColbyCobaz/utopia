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

# What's painted on the walls is older than the cracks in them: thin plaster, straight on the
# stone, that has been coming off ever since. What's left has no straight edge anywhere.
# Pictures tell the story, so nothing may grow over them. They're marked by being the
# tiniest bit see-through, and art/carved.gdshader leaves those alone.
var wall := Color("2a2a40")          # the color of the wall in this room
var pictures: Array[Rect2i] = []
var under: Array[Image] = []         # what was there before the plaster
const FLAKES := 5                    # how far it has come off around the edge

func plaster() -> Color:
	return wall.lerp(DIM, 0.34).lightened(0.05)

func frame(x: float, y: float, w: float, h: float) -> void:
	var area := Rect2i(int(x) - FLAKES, int(y) - FLAKES, int(w) + FLAKES * 2, int(h) + FLAKES * 2).intersection(Rect2i(0, 0, wide, tall))
	pictures.append(area)
	under.append(img.get_region(area))
	img.fill_rect(area, plaster())

func picture() -> ImageTexture:
	var lumps := FastNoiseLite.new()
	lumps.seed = dice.seed % 1000
	lumps.frequency = 0.055
	var fine := FastNoiseLite.new()
	fine.seed = 77
	fine.frequency = 0.30
	for n in pictures.size():
		var area := pictures[n]
		var bare := img.get_pixelv(area.position)   # nobody paints right into the corner
		var kept := {}
		for y in area.size.y:
			for x in area.size.x:
				var part := (Vector2(x, y) + Vector2(0.5, 0.5)) / Vector2(area.size) * 2.0 - Vector2.ONE
				var deep := (1.0 - pow(pow(absf(part.x), 5.0) + pow(absf(part.y), 5.0), 0.2)) * minf(area.size.x, area.size.y) * 0.5
				var spot := area.position + Vector2i(x, y)
				var rough := lumps.get_noise_2d(spot.x, spot.y) * 11.0 + fine.get_noise_2d(spot.x, spot.y) * 1.2
				var painted := not img.get_pixelv(spot).is_equal_approx(bare)
				if deep + rough * (0.45 if painted else 1.0) > (0.6 if painted else 3.2):
					if painted or lumps.get_noise_2d(spot.x + 300, spot.y) < 0.40:
						kept[Vector2i(x, y)] = painted
		for y in area.size.y:
			for x in area.size.x:
				var at := Vector2i(x, y)
				var spot := area.position + at
				if not kept.has(at):
					img.set_pixelv(spot, under[n].get_pixelv(at))
					continue
				var stain := floorf(clampf(lumps.get_noise_2d(spot.x * 0.7 + 90, spot.y * 0.7) + 0.5, 0.0, 0.99) * 4.0) / 4.0
				var color := bare.lightened(0.05 * stain)
				if kept[at]:
					# Paint fades unevenly, and some of it is just gone.
					if fine.get_noise_2d(spot.x + 50, spot.y * 1.4) < 0.40:
						color = img.get_pixelv(spot).lerp(bare, 0.08 + 0.20 * stain)
				elif not kept.has(at + Vector2i.UP) or not kept.has(at + Vector2i.RIGHT):
					color = color.lightened(0.13)   # you can see how thick it is
				elif not kept.has(at + Vector2i.DOWN) or not kept.has(at + Vector2i.LEFT):
					color = color.darkened(0.35)
				img.set_pixelv(spot, Color(color, 0.9))
	return super()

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

# A column with a round shaft, a foot and a head.
func column(x: float, top: float, base: float, w: float, color: Color, broken: bool) -> void:
	for k in int(w):
		var way := (k + 0.5) / w
		var tone := color.darkened(0.34) if way < 0.2 else color.darkened(0.14) if way < 0.42 else color.lightened(0.10) if way > 0.62 and way < 0.86 else color
		if k % 4 == 2:   # grooves
			tone = tone.darkened(0.2)
		box(x + k, top, 1, base - top, tone)
	for y in range(int(top) + pick(18, 30), int(base) - 10, pick(26, 38)):   # drums
		box(x, y, w, 1, color.darkened(0.4))
		box(x, y + 1, w, 1, color.lightened(0.08))
	for k in 3:
		box(x - 1 - k, base - 6 + k * 2, w + 2 + k * 2, 2, color.lightened(0.06 - 0.05 * k))
	box(x - 3, base - 1, w + 6, 1, color.darkened(0.4))
	if broken:
		crumble(x, top, w, 9)
		return
	for k in 3:
		box(x - 3 + k, top + 3 + k * 2, w + 6 - k * 2, 2, color.darkened(0.06 * k))
	box(x - 4, top, w + 8, 3, color.lightened(0.10))
	box(x - 4, top + 2, w + 8, 1, color.darkened(0.3))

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
	# Behind the bars: somebody who got in there without a door.
	ringlet(190, 319, 5, CYAN.darkened(0.2))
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
	mage(224, 238, 118, PALE.darkened(0.16), "out")
	for k in 4:
		box(180 - k * 8, 234 + k, 88 + k * 16, 2, PALE.darkened(0.2 + k * 0.06))
	for x: int in [160, 290, 330]:
		empty_cloak(x, 236)
	# Somebody asking for something. Over there on the cliff is a ring, all by itself.
	frame(126, 136, 58, 42)
	small(140, 174, 16, PALE.darkened(0.08), 1)
	for k in 10:
		box(176 - k * 0.3, 142 + k * 3, 8, 3, STONE.darkened(0.25 + 0.04 * (k % 3)))
	ringlet(173, 149, 5, CYAN)
	ringlet(173, 149, 4, CYAN.darkened(0.35))
	trail(Vector2(171, 155), Vector2(166, 173), 13, GOLD)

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
	# The one who worked here, in the middle of a storm.
	frame(172, 382, 36, 28)
	small(190, 407, 15, PALE.darkened(0.08))
	for turn in 34:
		var r := 4.0 + turn * 0.20
		box(190 + cos(turn * 0.62) * r, 397 + sin(turn * 0.62) * r * 0.85, 1 + turn % 2, 1, GOLD)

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
	# Their feet are in one, and their head is in the other.
	frame(368, 393, 56, 32)
	small(382, 424, 15, PALE.darkened(0.08))
	box(376, 407, 13, 9, plaster())
	ringlet(382, 417, 6, RING)
	small(412, 412, 15, PALE.darkened(0.08))
	box(406, 405, 13, 8, plaster())
	ringlet(412, 404, 6, CYAN)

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
# Out there: pieces of the kingdom that came loose, on their way to the ring.
func paint_beyond() -> void:
	var far := Color("261c40")
	var near := Color("33264f")
	for spot: Vector3 in [Vector3(176, 92, 30), Vector3(262, 52, 22), Vector3(300, 236, 26), Vector3(536, 78, 24)]:
		island(spot.x, spot.y, spot.z, far)
	for spot: Vector3 in [Vector3(214, 148, 58), Vector3(318, 104, 40), Vector3(540, 176, 46), Vector3(268, 300, 50)]:
		island(spot.x, spot.y, spot.z, near)

func island(x: float, y: float, w: float, color: Color) -> void:
	var turn := x * 0.7
	for k in int(w * 0.8):   # torn off at the bottom
		var half := w * 0.5 * pow(1.0 - k / (w * 0.8), 0.75) + sin(k * 0.6 + turn) * 1.7
		box(x - half + sin(k * 0.12 + turn) * 2.0, y + k, maxf(half * 2.0, 1.0), 1, color if k % 9 else color.darkened(0.18))
		box(x + half + sin(k * 0.12 + turn) * 2.0 - 1, y + k, 1, 1, color.lightened(0.16))
	box(x - w * 0.5, y, w, 1, color.lightened(0.28))
	if w > 38.0:
		var many := 2 if w < 50.0 else 3
		var step := w * 0.72 / many
		var left := x - w * 0.36
		box(left, y - w * 0.52, many * step, w * 0.52, color)
		box(left - 2, y - w * 0.52, many * step + 4, 1, color.lightened(0.22))
		for k in many:
			opening(left + step * (k + 0.5), y, step * 0.32, w * 0.38)
		crumble(left - 2, y - w * 0.52, many * step + 4, 7)
	else:
		box(x - 3, y - w * 0.9, 5, w * 0.9, color)
		box(x + 1, y - w * 0.9, 1, w * 0.9, color.lightened(0.18))
		crumble(x - 3, y - w * 0.9, 5, 5)
		box(x + w * 0.22, y - w * 0.35, 4, w * 0.35, color)
	for k in 9:   # and what has crumbled off it
		box(x + pick(-int(w * 0.6), int(w * 0.6)), y + w * 0.8 + pick(-4, 16), pick(1, 3), pick(1, 2), color)

func paint_edge() -> void:
	for x: int in [20, 118]:
		column(x, 130, 192, 10, DIM, false)
	picture_leaving(33, 131)
	small(214, 190, 13, DIM)   # somebody else stood here, looking

# --- The rooms in between. Every one has a picture of somebody doing what you're about to. ---
const FOAM := Color("5a8a94")
const CYAN := Color("5aa8c0")

# Niches with a ring of wedge stones over each one.
func arches(from: int, to: int, step: int, base: float, half: float, high: float, tone: Color) -> void:
	for x in range(from, to, step):
		var spring := base - high + half * 1.25   # where the curve begins
		for side: int in [-1, 1]:
			var at := x - half - 6 if side < 0 else x + half
			for y in range(int(spring), int(base)):
				var course := floori((base - y) / 8.0)
				box(at, y, 6, 1, DIM.darkened(0.10 + 0.07 * float(posmod(course * 5 + x, 3))) if fposmod(base - y, 8.0) >= 1.0 else DEEP)
			box(at + (0 if side < 0 else 5), spring, 1, base - spring, DEEP.lightened(0.06) if side < 0 else STONE.darkened(0.15))
			box(at - 2, spring - 2, 10, 3, STONE.darkened(0.12))
			box(at - 1, base - 4, 8, 4, DIM)
		for turn in int(half * 10.0):
			var a := PI + PI * turn / (half * 10.0)
			var wedge := floori(turn / (half * 10.0) * 9.0)
			var joint := fposmod(turn / (half * 10.0) * 9.0, 1.0) < 0.10
			for r in range(int(half) - 1, int(half) + 7):
				box(x + cos(a) * r, spring + sin(a) * r * 1.25, 1, 2, DEEP if joint else DIM.lightened(0.05) if wedge % 2 else DIM.darkened(0.12))
		box(x - 3, spring - half * 1.25 - 9, 7, 9, STONE.darkened(0.05))   # the keystone
		box(x - 1, spring - half * 1.25 - 6, 2, 2, DEEP)
		opening(x, base, half, high, tone)
		for k in int(high * 0.5):   # a little light on the back of it, low down
			box(x - half + 2, base - k, half * 2.0 - 4, 1, tone.lightened(0.10 * (1.0 - k / (high * 0.5))))

func pipe(x: float, top: float, base: float, wide: float) -> void:
	for k in int(wide):
		var way := (k + 0.5) / wide
		var tone := BRONZE.darkened(0.55) if way < 0.16 else BRONZE.darkened(0.38) if way < 0.55 else BRONZE.darkened(0.12) if way > 0.68 and way < 0.82 else BRONZE.darkened(0.28)
		box(x + k, top, 1, base - top, tone)
	for y in range(int(top) + 8, int(base), 30):
		box(x - 2, y, wide + 4, 5, BRONZE.darkened(0.22))
		box(x - 2, y, wide + 4, 1, BRONZE.lightened(0.10))
		box(x - 2, y + 4, wide + 4, 1, DEEP)
		for k in range(0, int(wide) + 2, 4):   # bolts
			box(x - 1 + k, y + 2, 1, 1, GOLD.darkened(0.15))
		if pick(0, 2) == 0:   # it has leaked here
			for k in pick(2, 4):
				box(x + pick(1, int(wide) - 2), y + 5, 1, pick(5, 20), Color("4f6a5c") if k % 2 else BRONZE.darkened(0.55))

# Dots along a line.
func trail(from: Vector2, to: Vector2, count: int, color: Color) -> void:
	for k in count:
		var at := from.lerp(to, (k + 0.5) / count)
		box(at.x + pick(-1, 1), at.y + pick(-1, 1), 1, 1, color)

func paint_sluice() -> void:
	ringlet(306, 172, 4, CYAN.darkened(0.2))
	for x: int in [260, 330]:
		column(x, 218, 330, 13, DIM.darkened(0.1), false)
	for x: int in [420, 456]:
		column(x, 100, 180, 9, DIM, false)
	pipe(352, 100, 208, 12)
	arches(136, 230, 44, 278, 11, 48, DEEP.darkened(0.25))
	# Somebody small, pouring themselves a hill.
	frame(262, 240, 62, 40)
	for k in 26:
		box(282 + k, 277 - minf(k, 25 - k) * 0.8, 1, minf(k, 25 - k) * 0.8 + 1, GOLD.darkened(0.2))
	small(275, 278, 15, PALE, 1)
	trail(Vector2(281, 266), Vector2(294, 262), 8, GOLD)
	for y in range(118, 270, 12):   # how high the water used to stand
		box(62, y, 5 if y % 36 else 10, 1, GOLD.darkened(0.35))
	empty_cloak(206, 278)

func paint_cistern() -> void:
	for x: int in [44, 194, 392]:
		for y in range(84, 190):
			row(x, y, 11.0 + 26.0 * pow(maxf(1.0 - (y - 84) / 60.0, 0.0), 2.0), DIM.darkened(0.22), 0.0, false)
	for x: int in [284, 105]:
		mage(x, 326, 196, DIM.darkened(0.12), "down", 1.0 if x < 200 else 0.0)
	# In the air, with nothing under them but what they throw down.
	frame(364, 116, 56, 44)
	small(392, 140, 14, PALE)
	for k in 5:
		trail(Vector2(392, 142), Vector2(382 + k * 5, 157), 6, FOAM.lightened(0.2) if k % 2 else GOLD)
	box(367, 152, 9, 6, STONE.darkened(0.3))
	box(408, 152, 9, 6, STONE.darkened(0.3))
	writing(210, 120, 4, 6, DIM.lightened(0.1))

func paint_flue() -> void:
	for x: int in [90, 330, 612, 740]:
		pipe(x, 40, 214, 26)
	for x in range(280, 420, 46):
		arches(x, x + 1, 9, 180, 9, 58, Color("2a1614"))
	hoop(490, 130, 30, 4, BRONZE.darkened(0.15))
	disc(490, 130, 22, Color("241214"))
	# Down with everything, and up you go.
	frame(20, 104, 44, 60)
	small(42, 126, 14, PALE)
	disc(42, 156, 7, GOLD.darkened(0.15))
	disc(42, 156, 4, Color("fff0b0"))
	for k in 7:
		box(34 + k * 3, 132 + (k * 5) % 9, 1, 5, GOLD.darkened(0.3))
	for k in 6:   # soot
		box(pick(300, 640), pick(80, 130), pick(8, 20), 1, DEEP.darkened(0.3))
	empty_cloak(560, 180)
	empty_cloak(826, 96)

func paint_breach() -> void:
	mage(210, 172, 78, DIM.darkened(0.1), "")
	for x: int in [30, 108, 312, 392]:
		column(x, 90, 162, 10, DIM.darkened(0.05), x == 312)
	pipe(170, 60, 84, 9)
	pipe(246, 60, 84, 9)
	frame(50, 100, 46, 34)
	for k in 40:
		box(53 + k, 128, 1, 4, Color("b8623a"))
		if k % 3 == 0:
			box(53 + k, 104 + k % 7, 1, 20, FOAM)
	writing(330, 104, 5, 5, DIM.lightened(0.05))

func paint_aqueduct() -> void:
	arches(154, 330, 46, 210, 15, 92, DEEP.darkened(0.2))
	box(130, 104, 206, 5, STONE.darkened(0.25))
	for x: int in [362, 398]:
		column(x, 60, 210, 11, DIM, false)
	# One ring in the hand, one on the wall, and the water goes where you want it.
	frame(420, 134, 62, 46)
	small(432, 176, 15, PALE, 1)
	ringlet(443, 168, 4, RING)
	ringlet(470, 142, 4, CYAN)
	trail(Vector2(470, 146), Vector2(470, 172), 14, FOAM.lightened(0.2))
	box(463, 173, 14, 3, STONE)
	# And you can stand on it.
	frame(270, 126, 40, 56)
	ringlet(290, 177, 4, CYAN)
	trail(Vector2(290, 174), Vector2(290, 152), 16, GOLD)
	small(290, 151, 13, PALE)
	empty_cloak(196, 210)

func paint_pipes() -> void:
	for x: int in [86, 128, 236, 300, 356]:
		pipe(x, 28 if x < 260 else 42, 150, 10 + x % 5)
	pipe(180, 150, 284, 16)
	pipe(226, 150, 284, 10)
	box(22, 62, 236, 8, BRONZE.darkened(0.25))
	box(22, 62, 236, 1, BRONZE.lightened(0.1))
	mage(41, 150, 58, DIM, "out")   # beside the hatch, not on it
	letter(330, 112)

func paint_falls() -> void:
	arches(96, 290, 46, 262, 13, 84, DEEP.darkened(0.2))
	mage(180, 326, 160, DIM.darkened(0.05), "out")
	column(24, 184, 262, 9, DIM, false)
	# Fall in there, and come out over here, just as fast.
	frame(398, 144, 66, 52)
	small(412, 164, 11, PALE)
	for k in 4:
		box(409 + k * 2, 146 + k % 2, 1, 5, GOLD.darkened(0.3))
	ringlet(412, 188, 5, RING)
	ringlet(438, 160, 5, CYAN)
	small(454, 166, 11, PALE)
	trail(Vector2(440, 160), Vector2(450, 160), 6, GOLD)
	empty_cloak(272, 262)

func paint_spire() -> void:
	# Rings inside rings, all the way up.
	for r: int in [96, 78, 58, 36]:
		hoop(360, 160, r, 3, GOLD.darkened(0.5 - r * 0.001))
	mage(360, 290, 190, DIM.lightened(0.02), "out")
	for x: int in [30, 142]:
		column(x, 186, 262, 9, DIM, false)
	arches(520, 521, 40, 262, 12, 52, DEEP.darkened(0.2))
	# The last picture anybody made down here. It wound itself around the light, and nothing
	# they threw could hurt it. So one of them went.
	frame(528, 132, 74, 54)
	for k in 26:
		var a := k * 0.21 + 0.6
		disc(582 + cos(a) * 11.0, 158 + sin(a) * 11.0, 3, Color("94604e") if k % 2 else Color("6a4038"))
	mask(582 + cos(0.6) * 11.0, 158 + sin(0.6) * 11.0, 3)
	ringlet(533, 172, 5, CYAN)
	disc(552, 166, 5, GOLD)
	disc(552, 166, 3, PALE)
	trail(Vector2(537, 171), Vector2(548, 167), 9, GOLD)

func paint_croft() -> void:
	# They were put away standing up, two and two, and somebody took the masks.
	for x: int in [44, 192]:
		mage(x, 200, 116, DIM.darkened(0.08), "down", 0.0 if x < 100 else 0.8)
	for x: int in [290, 412]:
		column(x, 68, 200, 11, DIM.darkened(0.12), false)
	for x: int in [322, 344, 366, 388]:
		empty_cloak(x, 200)
	arches(258, 456, 40, 110, 12, 40, DEEP.darkened(0.2))
	# Up there is water, and down here the floor goes away.
	frame(306, 116, 74, 44)
	box(309, 146, 26, 11, STONE.darkened(0.3))
	box(351, 146, 26, 11, STONE.darkened(0.3))
	ringlet(364, 123, 4, CYAN)
	trail(Vector2(364, 127), Vector2(364, 144), 6, FOAM.lightened(0.2))
	small(343, 150, 14, PALE, 1)

func paint_roots() -> void:
	# One of the big ones went this deep. The roots have grown through it since.
	mage(226, 214, 168, DIM.darkened(0.16), "out", 0.8)
	for x: int in [96, 334]:
		pipe(x, 60, 200, 10)
	writing(300, 160, 5, 4, DIM.lightened(0.05))

# Where they bred beetles, because a beetle will do what a hand can't: it always goes for the
# light. Most of the cells are empty now.
func paint_hive() -> void:
	for side: int in [0, 1]:
		var left := 16 if side == 0 else 206
		for a in 9 if side == 0 else 8:
			for b in 6:
				var at := Vector2(left + a * 17, 92 + b * 14 + (a % 2) * 7)
				if pick(0, 9) < 3 or at.x > 160 and side == 0 or at.y > 176 or side == 0 and at.y > 126:
					continue
				cell(at.x, at.y, pick(0, 7))
	for x: int in [100, 226, 318]:
		column(x, 120 if x < 200 else 96, 222, 10, DIM.darkened(0.05), x == 318)
	# One of them, with a small gold thing coming down to their hand.
	frame(24, 150, 60, 42)
	small(44, 188, 17, PALE.darkened(0.08), 1)
	ringlet(63, 172, 5, CYAN)
	disc(49, 166, 0, GOLD)
	box(74, 158, 5, 3, GOLD)
	box(73, 157, 3, 1, GOLD.lightened(0.3))
	box(79, 159, 1, 1, RED)
	mage(266, 222, 84, DIM.darkened(0.02), "out")
	for x: int in [140, 300]:
		empty_cloak(x, 222)

# A six-sided hole with a rim. Now and then there's still a shell in it.
func cell(x: float, y: float, what: int) -> void:
	for k in range(-6, 7):
		var half := 8.0 - maxf(absf(k) - 1.0, 0.0) * 0.9
		box(x - half, y + k, half * 2.0, 1, BRONZE.darkened(0.30 if k < 0 else 0.12))
	for k in range(-5, 6):
		var half := 6.6 - maxf(absf(k) - 1.0, 0.0) * 0.9
		box(x - half, y + k, half * 2.0, 1, DEEP.darkened(0.45 - 0.02 * k))
	if what < 2:
		for k in range(-2, 3):
			box(x - 4 + absf(k) * 0.6, y + 2 + k, 8 - absf(k) * 1.2, 1, Color("3a6a68").darkened(0.12 * (k + 2)))
		box(x - 1, y, 1, 4, GOLD.darkened(0.1))
