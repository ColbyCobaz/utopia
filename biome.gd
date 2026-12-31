# What a part of the world looks like: its air, stone, sand, moss, lamps and background. The
# shaders and scenery.gd read everything from here, so a new biome is a new one of these.
# This is the first: a desert temple nobody has climbed to in a very long time. It is night,
# the shadows are deep blue, and green things have crept in wherever there is a little light.
extends RefCounted

# Material colors, dark to light.
const STONE: Array[Color] = [Color("454a5c"), Color("5a5f70"), Color("757a86"), Color("9a9c9e")]
const SAND: Array[Color] = [Color("b87d45"), Color("d09a55"), Color("e3b66c"), Color("ffe8b4")]
const EARTH: Array[Color] = [Color("33252c"), Color("74483c")]   # soft rock you can blast
const SUNLIT := Color("c4d2dc")     # edges the moon catches
const INSIDE := Color("0e1324")     # deep inside the rock
const INK := Color("1e2840")        # the color of ruins before the dust fades them
const SUN := Color("d4e4ff")        # it's the moon, really
const FRONT := Color("03060e")      # the shapes nearest to you

# The color of the air in each room. Everything far away fades to this. Keep these
# dark: flying sand has to stand out against them.
const AIR := {
	Vector2i(8, 2): Color("282c44"),
	Vector2i(8, 3): Color("1c383e"),
	Vector2i(8, 4): Color("382c42"),
	Vector2i(6, 2): Color("223842"),
	Vector2i(7, 2): Color("1a3650"),
	Vector2i(6, 1): Color("3a2a2c"),
	Vector2i(7, 1): Color("3e2630"),
	Vector2i(6, 3): Color("26404a"),
	Vector2i(7, 3): Color("2c3a3c"),
	Vector2i(6, 4): Color("2a2c56"),
	Vector2i(7, 4): Color("342a5a"),
	Vector2i(1, 1): Color("1a2c4a"),    # Gate: a clear night
	Vector2i(1, 2): Color("22304a"),    # Hall
	Vector2i(2, 2): Color("2a2a40"),    # Wells: soot
	Vector2i(3, 2): Color("2c3264"),    # Shrine: magic in the air
	Vector2i(1, 3): Color("1a3a42"),    # Undergrowth: damp
	Vector2i(3, 1): Color("38283c"),    # Nest
	Vector2i(4, 1): Color("48365e"),    # Edge
	Vector2i(5, 2): Color("33262c"),    # Kiln: old smoke
	Vector2i(5, 3): Color("262a54"),    # Cloister: magic and dust
	Vector2i(0, 0): Color("5c4c47")}
const ANY_AIR := Color("2a3448")

# How much moss there is in each room (0 to 1), and its color: dark to light.
const MOSSY := {
	Vector2i(8, 2): 0.12,
	Vector2i(8, 3): 0.38,
	Vector2i(8, 4): 0.14,
	Vector2i(6, 2): 0.10,
	Vector2i(7, 2): 0.16,
	Vector2i(6, 3): 0.22,
	Vector2i(7, 3): 0.24,
	Vector2i(1, 2): 0.14, Vector2i(3, 2): 0.10, Vector2i(1, 3): 0.42}

# How many plants that shine.
const SHINERS := {
	Vector2i(8, 2): 0,
	Vector2i(8, 3): 2,
	Vector2i(8, 4): 0,
	Vector2i(7, 2): 1,
	Vector2i(6, 3): 1,
	Vector2i(7, 3): 2,
	Vector2i(6, 4): 1,
	Vector2i(1, 1): 1, Vector2i(1, 2): 1, Vector2i(1, 3): 3}

# Moonlight in the open: its color, and how far it slants to the side on its way down.
const MOONLIT := {Vector2i(1, 1): [Color(0.17, 0.21, 0.29), -0.62]}
const MOSS: Array[Color] = [Color("12343a"), Color("1f5648"), Color("4a8a48"), Color("a8cc5c")]
const MOSSES := {
	Vector2i(3, 2): [Color("1a2c4e"), Color("24586a"), Color("3f8f84"), Color("a4dcb0")],
	Vector2i(4, 1): [Color("2a2250"), Color("44387a"), Color("6e62a8"), Color("c0a8e8")]}

# What stands behind each room: open desert, the inside of the temple, or a cave.
const BACK := {
	Vector2i(8, 2): "cave",
	Vector2i(8, 3): "cave",
	Vector2i(8, 4): "cave",
	Vector2i(6, 1): "cave",
	Vector2i(7, 1): "cave",
	Vector2i(6, 2): "cave",
	Vector2i(7, 2): "cave",
	Vector2i(6, 3): "cave",
	Vector2i(7, 3): "cave",
	Vector2i(6, 4): "cave",
	Vector2i(7, 4): "cave",
	Vector2i(1, 1): "open", Vector2i(1, 2): "ruin", Vector2i(2, 2): "cave", Vector2i(3, 2): "cave", Vector2i(5, 2): "cave", Vector2i(5, 3): "cave",
	Vector2i(1, 3): "cave", Vector2i(3, 1): "none", Vector2i(4, 1): "beyond"}

# Rooms with stone of their own: dark to light.
const STONES := {
	Vector2i(8, 2): [Color("3c4056"), Color("50546a"), Color("6c7082"), Color("949698")],
	Vector2i(8, 3): [Color("2e444a"), Color("41595c"), Color("5c7472"), Color("82988c")],
	Vector2i(8, 4): [Color("4a3e54"), Color("5f5066"), Color("7c6a7c"), Color("a8949a")],
	Vector2i(6, 2): [Color("3a4654"), Color("4e5c68"), Color("6a7880"), Color("909c9c")],
	Vector2i(7, 2): [Color("30465a"), Color("445c70"), Color("5e7a8a"), Color("88a2a8")],
	Vector2i(6, 1): [Color("443840"), Color("5a4a4e"), Color("766260"), Color("9c8478")],
	Vector2i(7, 1): [Color("403440"), Color("564650"), Color("725e62"), Color("987e78")],
	Vector2i(6, 3): [Color("46525c"), Color("5e6c74"), Color("7e8c8e"), Color("a8b0a6")],
	Vector2i(7, 3): [Color("3a4648"), Color("4e5c5a"), Color("6a7870"), Color("909a86")],
	Vector2i(6, 4): [Color("40446c"), Color("565c86"), Color("767ea4"), Color("a6accc")],
	Vector2i(7, 4): [Color("48406e"), Color("60568a"), Color("8078a8"), Color("b0a8d0")],
	Vector2i(5, 2): [Color("443c48"), Color("5a505a"), Color("786a6c"), Color("a08c80")],
	Vector2i(5, 3): [Color("444672"), Color("5e608c"), Color("7e82a8"), Color("aeb0cc")],
	Vector2i(2, 2): [Color("3a3a4c"), Color("4e4c5e"), Color("686470"), Color("8c8488")],
	Vector2i(3, 2): [Color("4c5074"), Color("666a8e"), Color("888ca8"), Color("b4b8ca")],
	Vector2i(1, 3): [Color("2c4048"), Color("3e565a"), Color("587070"), Color("7e948a")],
	Vector2i(4, 1): [Color("3a3048"), Color("4e425e"), Color("665876"), Color("8a7a94")]}
const EARTHS := {
	Vector2i(5, 2): [Color("3a2826"), Color("80503c")],
	Vector2i(2, 2): [Color("35292c"), Color("6e5148")],
	Vector2i(1, 3): [Color("2a2c22"), Color("5c5a3c")]}
# The back walls of the caves.
const CAVE_TONES := {
	Vector2i(8, 2): [Color("0b0f1e"), Color("171c30"), Color("262c44"), Color("40465c")],
	Vector2i(8, 3): [Color("08161c"), Color("10282c"), Color("1c3e3e"), Color("305a50")],
	Vector2i(8, 4): [Color("140e1c"), Color("241a30"), Color("3a2a46"), Color("5c4460")],
	Vector2i(6, 2): [Color("0a1218"), Color("14222a"), Color("203640"), Color("36525a")],
	Vector2i(7, 2): [Color("08121e"), Color("102232"), Color("1a364c"), Color("30566c")],
	Vector2i(6, 1): [Color("140d10"), Color("241719"), Color("38252a"), Color("583a38")],
	Vector2i(7, 1): [Color("160c14"), Color("28161e"), Color("40242a"), Color("64383a")],
	Vector2i(6, 3): [Color("0a141a"), Color("14262e"), Color("213c44"), Color("3a5c60")],
	Vector2i(7, 3): [Color("0a1214"), Color("152324"), Color("22383a"), Color("3a5450")],
	Vector2i(6, 4): [Color("0c0e26"), Color("181c3e"), Color("282e5a"), Color("424a80")],
	Vector2i(7, 4): [Color("110c28"), Color("1f1842"), Color("32285e"), Color("504484")],
	Vector2i(5, 2): [Color("120d14"), Color("21181f"), Color("35272c"), Color("543c38")],
	Vector2i(5, 3): [Color("0d0e28"), Color("191c40"), Color("292e5c"), Color("444a80")],
	Vector2i(2, 2): [Color("0c1020"), Color("191c30"), Color("2a2a40"), Color("443a4a")],
	Vector2i(3, 2): [Color("0e1230"), Color("1a2148"), Color("2a3464"), Color("465084")],
	Vector2i(1, 3): [Color("08141e"), Color("10262e"), Color("1c3c40"), Color("305850")]}
# How much of the stone is natural instead of cut into blocks (0 to 1), and how much
# sand has blown in.
const NATURAL := {
	Vector2i(8, 2): 0.15,
	Vector2i(8, 3): 0.9,
	Vector2i(8, 4): 0.4,
	Vector2i(6, 2): 0.2,
	Vector2i(7, 2): 0.35,
	Vector2i(6, 1): 0.3,
	Vector2i(7, 1): 0.5,
	Vector2i(6, 3): 0.12,
	Vector2i(7, 3): 0.4,
	Vector2i(6, 4): 0.15,
	Vector2i(7, 4): 0.1,
	Vector2i(2, 2): 0.62, Vector2i(1, 3): 0.95, Vector2i(4, 1): 0.9, Vector2i(3, 2): 0.2, Vector2i(5, 2): 0.3, Vector2i(5, 3): 0.12}
const BLOWN_IN := {
	Vector2i(8, 2): 0.35,
	Vector2i(8, 3): 0.0,
	Vector2i(8, 4): 0.3,
	Vector2i(6, 2): 0.3,
	Vector2i(7, 2): 0.1,
	Vector2i(6, 1): 0.5,
	Vector2i(7, 1): 0.4,
	Vector2i(6, 3): 0.2,
	Vector2i(7, 3): 0.1,
	Vector2i(6, 4): 0.1,
	Vector2i(7, 4): 0.2,
	Vector2i(2, 2): 0.25, Vector2i(1, 3): 0.0, Vector2i(3, 2): 0.5, Vector2i(4, 1): 0.6, Vector2i(5, 2): 0.5, Vector2i(5, 3): 0.2}

# How bright it is where no light reaches (white = like daylight).
const DARK := {
	Vector2i(8, 2): Color(0.29, 0.32, 0.44),
	Vector2i(8, 3): Color(0.28, 0.37, 0.43),
	Vector2i(8, 4): Color(0.36, 0.33, 0.45),
	Vector2i(6, 2): Color(0.30, 0.36, 0.44),
	Vector2i(7, 2): Color(0.27, 0.35, 0.48),
	Vector2i(6, 1): Color(0.36, 0.32, 0.39),
	Vector2i(7, 1): Color(0.33, 0.29, 0.38),
	Vector2i(6, 3): Color(0.32, 0.38, 0.45),
	Vector2i(7, 3): Color(0.30, 0.36, 0.41),
	Vector2i(6, 4): Color(0.32, 0.34, 0.52),
	Vector2i(7, 4): Color(0.35, 0.33, 0.52),
	Vector2i(5, 2): Color(0.36, 0.32, 0.41), Vector2i(5, 3): Color(0.28, 0.31, 0.50),
	Vector2i(1, 1): Color(0.23, 0.27, 0.41), Vector2i(1, 2): Color(0.25, 0.30, 0.42), Vector2i(2, 2): Color(0.24, 0.26, 0.38),
	Vector2i(3, 2): Color(0.28, 0.32, 0.50), Vector2i(1, 3): Color(0.27, 0.36, 0.44), Vector2i(3, 1): Color(0.46, 0.45, 0.56),
	Vector2i(4, 1): Color(0.46, 0.42, 0.62), Vector2i(0, 0): Color(0.7, 0.66, 0.66), Vector2i(0, 1): Color(0.66, 0.66, 0.80), Vector2i(0, 2): Color(0.66, 0.66, 0.80)}
const ANY_DARK := Color(0.36, 0.40, 0.50)

# How windy it is in each room (1 = blowing hard).
const WIND := {
	Vector2i(8, 2): 0.15,
	Vector2i(8, 3): 0.2,
	Vector2i(8, 4): 0.1,
	Vector2i(6, 2): 0.1,
	Vector2i(7, 2): 0.1,
	Vector2i(6, 1): 0.4,
	Vector2i(7, 1): 0.15,
	Vector2i(6, 3): 0.2,
	Vector2i(7, 3): 0.1,
	Vector2i(6, 4): 0.25,
	Vector2i(7, 4): 0.2,
	Vector2i(5, 2): 0.1, Vector2i(5, 3): 0.1, Vector2i(1, 2): 0.35, Vector2i(2, 2): 0.15, Vector2i(3, 2): 0.1, Vector2i(1, 3): 0.2, Vector2i(0, 0): 0.4}

# The background, farthest first.
# far (0 = here, 1 = never moves), depth, which picture, seed, how faded, stone grain
const LAYERS := [
	[0.90, -19, "paint_far", 11, 0.72, 0.30],
	[0.76, -18, "paint_city", 5, 0.48, 0.45],
	[0.50, -15, "paint_near", 8, 0.28, 0.60],
	[0.22, -14, "paint_wall", 3, 0.14, 0.60]]

# Moonlight coming down through the roof: x of its middle, width at the top, how far down
# it reaches, and how much it leans.
const SHAFTS := {
	Vector2i(7, 2): [Vector4(300, 26, 300, 0.0)],
	Vector2i(6, 3): [Vector4(429, 34, 206, 0.0), Vector4(230, 30, 200, -0.2)],
	Vector2i(7, 3): [Vector4(304, 30, 146, 0.0)],
	Vector2i(6, 4): [Vector4(200, 34, 310, 0.15)],
	Vector2i(1, 2): [Vector4(230, 40, 452, 0.0), Vector4(560, 26, 330, -0.35)],
	Vector2i(1, 3): [Vector4(349, 34, 190, 0.0)],
	Vector2i(3, 2): [Vector4(224, 20, 180, 0.0)]}

# What you see through the holes in a cave's back wall (depths.gd), how much of that wall
# is gone (0 to 1), and whether somebody built it.
const HALLS := {
	Vector2i(6, 2): "works", Vector2i(7, 2): "works", Vector2i(6, 3): "works", Vector2i(7, 3): "works",
	Vector2i(5, 2): "fire", Vector2i(6, 1): "fire", Vector2i(7, 1): "fire", Vector2i(2, 2): "fire",
	Vector2i(1, 3): "roots", Vector2i(8, 3): "roots",
	Vector2i(3, 2): "mage", Vector2i(5, 3): "mage", Vector2i(6, 4): "mage", Vector2i(7, 4): "mage", Vector2i(8, 4): "mage",
	Vector2i(8, 2): "crypt"}
const HOLES := {Vector2i(1, 3): 0.66, Vector2i(8, 3): 0.62, Vector2i(3, 2): 0.56, Vector2i(8, 2): 0.55}
const ANY_HOLES := 0.60
const BUILT_OVER := 0.45   # rooms more natural than this have rock for a back wall
const RUNS := {"works": Color("8cc8d8"), "fire": Color("d09a55"), "roots": Color("7cc0b0"), "mage": Color("b0a8ff"), "crypt": Color("a0a8c0")}
