# How words and frames look, shared by the message line, the map, the cards and the menu:
# ivory ink, dark plum shadow, and thin carved frames.
extends RefCounted

const INK := Color("fff3da")           # words
const FAINT := Color("cbb291")         # quieter words and thin lines
const SHADOW := Color("2a1a1e")
const PANEL := Color(0.145, 0.095, 0.105, 0.93)

static var letters: Font

# An old-book kind of font, from whatever the computer has.
static func font() -> Font:
	if letters == null:
		var found := SystemFont.new()
		found.font_names = PackedStringArray(["Palatino Linotype", "Palatino", "Book Antiqua", "Georgia", "serif"])
		found.font_weight = 600
		# Hard edges, like everything else. Smoothed letters look blurry this small.
		found.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		found.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		letters = found
	return letters

# The letters on keys, drawn by hand: 5 dots wide and 5 high.
const KEYS := {
	"Q": [".###.", "#...#", "#.#.#", "#..#.", ".##.#"], "S": [".####", "#....", ".###.", "....#", "####."],
	"F": ["#####", "#....", "###..", "#....", "#...."], "E": ["#####", "#....", "###..", "#....", "#####"],
	"R": ["####.", "#...#", "####.", "#..#.", "#...#"], "W": ["#...#", "#...#", "#.#.#", "##.##", "#...#"],
	"L": ["#....", "#....", "#....", "#....", "#####"], "B": ["####.", "#...#", "####.", "#...#", "####."],
	"Y": ["#...#", ".#.#.", "..#..", "..#..", "..#.."],
	"M": ["#...#", "##.##", "#.#.#", "#...#", "#...#"], "T": ["#####", "..#..", "..#..", "..#..", "..#.."]}

static func key(pen: CanvasItem, at: Vector2, letter: String, color: Color) -> void:
	if not KEYS.has(letter):
		pen.draw_string(font(), at + Vector2(-4, 6), letter, HORIZONTAL_ALIGNMENT_CENTER, 12, 8, color)
		return
	for y in 5:
		for x in 5:
			if KEYS[letter][y][x] == "#":
				pen.draw_rect(Rect2(at.floor() + Vector2(x, y), Vector2.ONE), color)

# Words with a dark edge, so you can read them against the bright air.
static func write(pen: CanvasItem, at: Vector2, text: String, wide: float, size: int, color := INK) -> void:
	pen.draw_string_outline(font(), at, text, HORIZONTAL_ALIGNMENT_CENTER, wide, size, 3, Color(SHADOW, color.a * 0.85))
	pen.draw_string(font(), at, text, HORIZONTAL_ALIGNMENT_CENTER, wide, size, color)

# A short line that thins out both ways from a small diamond.
static func flourish(pen: CanvasItem, middle: Vector2, half: float, clear := 1.0) -> void:
	middle = middle.floor()
	for k in range(4, int(half)):
		var faded := clear * (1.0 - k / half)
		pen.draw_rect(Rect2(middle + Vector2(k, 0), Vector2.ONE), Color(FAINT, faded))
		pen.draw_rect(Rect2(middle - Vector2(k, 0), Vector2.ONE), Color(FAINT, faded))
	for y in range(-2, 3):
		var w := 2 - absi(y)
		pen.draw_rect(Rect2(middle + Vector2(-w, y), Vector2(w * 2 + 1, 1)), Color(INK, clear))

# A dark panel with a thin frame that has notched corners.
static func panel(pen: CanvasItem, box: Rect2, clear := 1.0) -> void:
	pen.draw_rect(box, Color(PANEL, PANEL.a * clear))
	pen.draw_rect(box.grow(-2.5), Color(FAINT, 0.55 * clear), false, 1.0)
	for x: float in [box.position.x + 2, box.end.x - 3]:
		for y: float in [box.position.y + 2, box.end.y - 3]:
			for off: Vector2 in [Vector2.ZERO, Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				pen.draw_rect(Rect2(Vector2(x, y) + off, Vector2.ONE), Color(INK, clear))
