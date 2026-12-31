# A scarab the size of your head, that lives in the ruins and doesn't want you there. It
# hums around until it sees you, lifts its wing cases and goes red, then charges.
# Hold the empty cyan portal in its way and it flies right in. (See bird.gd for how it
# thinks: it used to be a bird.) Long ago somebody set gold in their shells.
extends "res://bird.gd"

const PARTS := {"S": Color("234a4c"), "H": Color("5fb0a0"), "G": Color("e0b050"), "D": Color("12262c"),
	"E": Color("ffd890"), "L": Color("3a2a30"), "K": Color("2e5a5c"), "R": Color("ff6a3a")}
const CLOSED: Array[String] = [
	".....HHHH.....",
	"...HHSSGSSD...",
	"..HSSSSGSSSD..",
	".HSSGSSGSGSKKK",
	".SSSSSSGSSSKEK",
	".DSSGSSGSGSKKK",
	"..DDSSSGSSD..K",
	"...L.LDDDL....",
	"..L..L...L...."]
const OPEN: Array[String] = [
	"..HHS.........",
	".HSGSSH.......",
	"HSSSSGSH......",
	"DSGSSSSGSS....",
	"..DDRRRRSSKKK.",
	"...RRDDDDSKEK.",
	"....DDDDDDKKK.",
	"...L..L..L...K",
	"..L..L..L....."]

func _init(the_world, at: Vector2, its_ground := Rect2()) -> void:
	super(the_world, at, its_ground)
	bits = [PARTS.S, PARTS.G]

# Any light in a stone nearby is worth more to it than you are. It flies at it, knocks its head
# on the stone, shakes itself, and tries again.
const LURED := 90.0
func hover(dt: float) -> void:
	var beat := fposmod(life, 2.6)
	if beat > 1.7:
		for crack: Dictionary in world.here.cracks:
			if not crack.has("lure") or crack.broken or Vector2(crack.wall.get_center()).distance_to(nest) > LURED:
				continue
			var step: Vector2 = (Vector2(crack.wall.get_center()) - pos).normalized() * (110.0 if beat > 2.0 else -14.0) * dt
			facing = signf(crack.wall.get_center().x - pos.x)
			if not blocked(pos + step):
				pos += step
			elif crack.get("knock", 0.0) < 0.5 and beat > 2.0:
				crack.knock = 1.0
				world.stir_up(pos + step.normalized() * 6.0)
			return
	super(dt)

func draw() -> void:
	var at := pos.floor()
	if state == STARE:
		at.x += roundf(sin(life * 60.0) * time / STARE_TIME * 1.5)
	var fast := state == CHARGE or state == SHOT
	for k in trail.size():
		world.draw_rect(Rect2(trail[k].floor() - Vector2(3, 1), Vector2(6, 2)), Color(PARTS.H, 0.10 * (k + 1)))
	var out := state in [STARE, HOVER]
	paint_on(world, at, facing, life, OPEN if out else CLOSED, state in [STARE, CHARGE], 1.0,
		vel.angle() if fast else PI if state in [DAZED, STUNNED] else 0.0, minf(weight, 1.0))
	if state == DAZED or state == STUNNED:
		for k in 3:
			var star := Vector2.from_angle(life * 6.0 + k * TAU / 3) * Vector2(6, 2)
			world.draw_rect(Rect2((at + star + Vector2(0, -8)).floor(), Vector2.ONE), Color("ffe08a"))

static func paint_on(pen: CanvasItem, at: Vector2, way: float, life: float, pose: Array[String], angry: bool, clear: float, turn := 0.0, dusty := 0.0) -> void:
	var side := 1.0 if way >= 0.0 else -1.0
	if pose == OPEN:   # the thin wings are only a blur
		for k in 4:
			var lift := sin(life * 70.0 + k * 0.7) * 5.0
			pen.draw_line(at + Vector2(-1 * side, -1), at + Vector2((-7 - k) * side, -4 - lift - k), Color(0.85, 0.95, 1.0, 0.30 * clear), 1.0)
	for pass_by in 2:
		for y in pose.size():
			for x in 14:
				var part: String = pose[y][x]
				if part == ".":
					continue
				var spot := Vector2((x - 7) * side, y - 4)
				if turn != 0.0:
					spot = spot.rotated(turn if side > 0.0 else turn - PI).round()
				if pass_by == 0:   # a dark edge first
					pen.draw_rect(Rect2(at + spot - Vector2.ONE, Vector2(3, 3)), Color(0.05, 0.03, 0.05, 0.55 * clear))
					continue
				var color: Color = PARTS[part]
				if part == "E" and angry:
					color = Color("ff5a30").lightened(0.3 + 0.3 * sin(life * 30.0))
				elif part == "R" and not angry:
					color = PARTS.D
				elif part in "SHK":
					color = color.lerp(Color("c08a50"), dusty * 0.7)
				pen.draw_rect(Rect2(at + spot, Vector2.ONE), Color(color, clear))
