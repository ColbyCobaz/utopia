# Her second phase: she tears portals of her own. One opens and glows, you see where she's
# headed when the second one opens, and then she comes through, one hole to the other.
# Stuff enough into a hole and it chokes shut on her, which knocks her out.
extends RefCounted

# Try changing these!
const LUNGES: Array[int] = [3, 5]        # in a row: at half health, nearly beaten
const GLOWS: Array[float] = [1.25, 0.9]  # seconds the first hole glows before she comes
const LOCK := 0.55           # the second hole opens this long before, and then she can't change her mind
const SPEED: Array[float] = [270.0, 330.0]
const GAP := 0.45            # seconds between one lunge and the next
const CHOKE := 45.0          # grains in a hole that choke it
const HOLE := 13.0           # how big they are
const TUG := 42.0            # loose grains this close are drawn in
const COMET_TUG := 90.0      # and your charged blast from this far
const TOO_CLOSE := 85.0      # she never opens one nearer to you than this...
const TOO_FAR := 205.0       # ...or so far that you couldn't see it

var boss
var world
var left := 0                # lunges still to come
var time := 0.0
var glow := 1.0              # how long this one glows
var last_kind := -1
var holes: Array[Dictionary] = []   # at, way (out of the wall), open 0 to 1, full 0 to 1
var path := PackedVector2Array()
var along := PackedFloat32Array()   # how far each point of the path is from the start
var gone := -1.0             # how far her head has come, or -1 if she hasn't started
var waiting := 0.0
var struck := false
# So ears.gd can tell.
var tears := 0
var lunges := 0
var chokes := 0

func _init(the_boss) -> void:
	boss = the_boss
	world = boss.world

func hurry() -> float:   # 0 at half health, 1 with one hit left
	return clampf((boss.worn_down() - 3.0) / 3.0, 0.0, 1.0)

func start() -> void:
	left = roundi(lerpf(LUNGES[0], LUNGES[1], hurry()))
	next_one()

func next_one() -> void:
	left -= 1
	time = 0.0
	gone = -1.0
	waiting = 0.0
	struck = false
	path.clear()
	holes.clear()
	glow = lerpf(GLOWS[0], GLOWS[1], hurry())
	tear(pick())
	for k in boss.body.size():
		boss.body[k] = holes[0].at

func tear(spot: Array) -> void:
	holes.append({"at": spot[0], "way": spot[1], "open": 0.0, "full": 0.0})
	tears += 1
	world.thump(4)

# Somewhere on the floor, the ceiling or the walls, never the same kind twice in a row.
func pick() -> Array:
	var you: Vector2 = world.mouth()
	var spots := []
	for side: float in [8.0, world.W - 9.0]:
		spots.append([0, Vector2(side, 98), Vector2(1.0 if side < 100 else -1.0, 0)])
	for k in 8:
		var x := randf_range(80, world.W - 80)
		if x < 226 or x > 294:   # not behind the basin
			spots.append([1, Vector2(x, boss.ceiling(int(x)) + 3.0), Vector2.DOWN])
		x = randf_range(boss.LEFT, boss.RIGHT)
		spots.append([2, Vector2(x, boss.top_of(x) - 1.0), Vector2.UP])
	spots = spots.filter(func(one: Array) -> bool:
		var far := absf(one[1].x - you.x)
		return one[0] != last_kind and far < TOO_FAR and (far > TOO_CLOSE or one[0] == 1))
	if spots.is_empty():
		var x := clampf(you.x + (110.0 if you.x < boss.MIDDLE else -110.0), boss.LEFT, boss.RIGHT)
		spots = [[2, Vector2(x, boss.top_of(x) - 1.0), Vector2.UP]]
	# The kinds get an equal chance, however many spots each has.
	var kinds := {}
	for one: Array in spots:
		kinds[one[0]] = true
	var kind: int = kinds.keys().pick_random()
	last_kind = kind
	var one: Array = spots.filter(func(s: Array) -> bool: return s[0] == kind).pick_random()
	return [one[1], one[2]]

# A curve from the first hole, through you, into the floor behind you.
func aim() -> void:
	var from: Vector2 = holes[0].at
	var you: Vector2 = world.mouth() + Vector2(world.vel.x * 0.3, 0)
	you.x = clampf(you.x, 24.0, world.W - 24.0)
	var way := signf(you.x - from.x) if absf(you.x - from.x) > 1.0 else 1.0
	var beyond: float = [78.0, 34.0, 6.0][last_kind]   # from a wall she sweeps, from the floor she drops on you
	var to_x := clampf(you.x + way * beyond, 20.0, world.W - 20.0)
	var to := Vector2(to_x, boss.top_of(to_x) - 1.0)
	var bend := you * 2.0 - (from + to) / 2.0   # goes right through you
	if last_kind == 2 and you.y > 122.0:
		bend = (from + to) / 2.0 - Vector2(0, 165)   # up and over, down onto you
	path.clear()
	along.clear()
	var sum := 0.0
	for k in 49:
		var t := k / 48.0
		var at := from.lerp(bend, t).lerp(bend.lerp(to, t), t)
		if k > 5 and k < 43:   # she skims over the sand, not through it
			at.y = clampf(at.y, 30.0, boss.top_of(at.x) - 7.0)
		if k > 0:
			sum += at.distance_to(path[k - 1])
		path.append(at)
		along.append(sum)
	tear([to, Vector2.UP])

func spot(far: float) -> Vector2:
	if far <= 0.0:
		return path[0]
	var k := along.bsearch(far)
	if k >= path.size():
		return path[path.size() - 1]
	return path[k - 1].lerp(path[k], (far - along[k - 1]) / maxf(along[k] - along[k - 1], 0.01))

# Is this piece of her out between the holes?
func out(k: int) -> bool:
	var far: float = gone - k * boss.SPACING
	return gone >= 0.0 and far > 0.0 and far < along[along.size() - 1]

func update(dt: float) -> void:
	time += dt
	var showing: bool = gone < 0.0 or out(boss.body.size() - 1) or gone < along[along.size() - 1] + boss.body.size() * boss.SPACING
	for hole in holes:
		hole.open = move_toward(hole.open, 1.0 if showing else 0.0, dt * 3.5)
		eat(hole, dt)
		if hole.full >= CHOKE:
			choke(hole)
			return
	# The camera looks at whatever is about to happen.
	boss.goal = clampf(boss.body[0].x if gone > 0.0 else holes[0].at.x, boss.LEFT, boss.RIGHT)
	if path.is_empty():
		if time > glow - LOCK:
			aim()
		return
	if gone < 0.0:
		if time < glow:
			return
		gone = 0.0
		lunges += 1
		world.thump(8)
	gone += lerpf(SPEED[0], SPEED[1], hurry()) * dt
	for k in boss.body.size():
		boss.body[k] = spot(gone - k * boss.SPACING)
	boss.vel = (spot(gone) - spot(gone - 5.0)) / 5.0 * SPEED[0]
	var whole := along[along.size() - 1]
	if gone > whole and not struck:
		struck = true
		boss.burst(holes[1].at.x, 24)
		boss.drop_spikes(1)
		world.thump(7)
	if gone > whole + boss.body.size() * boss.SPACING:
		waiting += dt
		if waiting > GAP:
			if left > 0:
				next_one()
			else:
				leave()

# Down into the sand, to come up and catch her breath.
func leave() -> void:
	var x: float = holes[1].at.x if holes.size() > 1 else holes[0].at.x
	holes.clear()
	path.clear()
	gone = -1.0
	for k in boss.body.size():
		boss.body[k] = Vector2(x, boss.DEEP + k * 2.0)
	boss.vel = Vector2.ZERO
	boss.go_under(0.6, true)

# Loose grains near a hole fall in. That's what portals do.
func eat(hole: Dictionary, dt: float) -> void:
	if hole.open < 0.5:
		return
	hole.full = maxf(hole.full - 5.0 * dt, 0.0)
	for comet: Dictionary in world.comets:
		var to: Vector2 = hole.at + hole.way * 5.0 - comet.at
		if to.length() < COMET_TUG and to.dot(comet.vel) > 0.0:
			comet.vel = comet.vel.lerp(to.normalized() * comet.vel.length(), 0.2)
	for g in range(world.fly_pos.size() - 1, -1, -1):
		var gap: Vector2 = hole.at - world.fly_pos[g]
		var far := gap.length()
		if far > TUG:
			continue
		if far > HOLE:
			world.fly_vel[g] += gap / far * 700.0 * dt
			continue
		world.fly_kind.remove_at(g)
		world.fly_dir.remove_at(g)
		world.fly_pos.remove_at(g)
		world.fly_vel.remove_at(g)
		hole.full += 1.0

# Your charged blast, right into one.
func blasted(at: Vector2, reach: float, total: int) -> bool:
	for hole in holes:
		if hole.open > 0.3 and hole.at.distance_to(at) < reach + HOLE:
			hole.full += total
			return true
	return false

func near(at: Vector2) -> float:
	var least := INF
	for hole in holes:
		if hole.open > 0.3:
			least = minf(least, maxf(hole.at.distance_to(at) - HOLE * 0.6, 0.0))
	return least

# It slams shut with her in it.
func choke(hole: Dictionary) -> void:
	chokes += 1
	for k in 40:
		world.feathers.append({"at": hole.at, "vel": Vector2.from_angle(randf() * TAU) * randf_range(40, 190),
			"time": randf_range(0.3, 0.9), "color": world.IN_COLOR.lightened(randf() * 0.5) if k % 2 else Color("e3b66c")})
	world.flash(hole.at, 80.0, world.IN_COLOR, 0.5)
	# Spat out in front of it, if she wasn't out already.
	if gone < 40.0 or not out(0):
		var head: Vector2 = hole.at + hole.way * 34.0
		head.x = clampf(head.x, 24.0, world.W - 24.0)
		for k in boss.body.size():
			boss.body[k] = head.lerp(hole.at, minf(k * boss.SPACING / 34.0, 1.0))
	close()
	boss.knock_out()

func close() -> void:
	holes.clear()
	path.clear()
	gone = -1.0

func draw(pen: Node2D) -> void:
	for n in holes.size():
		draw_hole(pen, holes[n], n)

# A number from 0 to 1 that looks random but is always the same for the same knot.
func rough(a: int, b: int) -> float:
	return fposmod(sin(a * 127.1 + b * 311.7) * 43758.547, 1.0)

# The edge of a rip, from knot to knot, so it's all straight bits and corners.
func ragged(u: float, seed_of: int) -> float:
	var knot := floorf(u / 5.0)
	return lerpf(rough(int(knot), seed_of), rough(int(knot) + 1, seed_of), u / 5.0 - knot)

# Which way a rip runs.
func lies(hole: Dictionary, n: int) -> Vector2:
	return Vector2(hole.way).orthogonal().rotated((rough(int(hole.at.x) * 7 + n * 31, 1) - 0.5) * 0.9)

# From 0 to 1 while it glows: 1 is when she comes.
func soon() -> float:
	return clampf(time / glow, 0.0, 1.0) if gone < 0.0 else 1.0

# Yours are clean. Hers are ripped open by hand: a crooked gash that never holds still,
# with cracks running out of it and threads of the world still hanging across.
func draw_hole(pen: Node2D, hole: Dictionary, n: int) -> void:
	var open: float = hole.open
	if open <= 0.02:
		return
	var full := clampf(hole.full / CHOKE, 0.0, 1.0)
	var life: float = boss.life
	var soon: float = self.soon()
	var at: Vector2 = hole.at.floor()
	if full > 0.0:
		at += Vector2(randf_range(-1.5, 1.5), randf_range(-1.5, 1.5)).round() * full
	var id := int(hole.at.x) * 7 + n * 31
	# It jerks from one shape to the next instead of flowing, quicker when she's about to come.
	var jerk := int(life * lerpf(4.0, 11.0, soon))
	var a := lies(hole, n)                                   # along the rip
	var b := a.orthogonal()                                  # across it
	var long := 25.0 * minf(open * 1.5, 1.0)                 # first a slit...
	var wide := 9.0 * open * open + 0.6                      # ...then it's forced apart
	var violet: Color = world.IN_COLOR
	var r := int(long) + 3
	for y in range(-r, r + 1):
		for x in range(-r, r + 1):
			var p := Vector2(x, y)
			var u := p.dot(a)
			var v := p.dot(b)
			if absf(u) > long or absf(v) > wide + 6.0:
				continue
			var taper := pow(1.0 - absf(u) / long, 0.65)
			v -= (ragged(u, id) - 0.5) * 9.0 * (0.4 + 0.6 * taper)
			var side := 1 if v > 0.0 else 2
			var lip := wide * taper * (0.45 + 0.75 * ragged(u + 200.0, id + side)) + (rough(int(u + 200.0) / 3, jerk + side) - 0.5) * 1.6
			var deep := lip - absf(v)   # how far inside the edge
			if deep < 0.0:
				continue
			var color := Color("07030d")
			if deep < 1.2:
				# Bright in places, almost out in others.
				var hot := rough(int(u + 200.0) / 4, jerk + side * 9)
				color = Color("5a2aa0").lerp(violet.lightened(0.45), hot * hot)
			elif deep < 2.4 and rough(x, y + jerk) > 0.45:
				color = Color("3a1a70")
			elif rough(x, y) > 0.965:
				color = Color("7a5ac0")
			if deep > 1.2 and full > 0.0 and absf(u) / long < full + (rough(x, y) - 0.5) * 0.3:
				color = Color("c08a4a").darkened(0.35 * rough(y, x))   # what you've stuffed in
			pen.draw_rect(Rect2(at + p, Vector2.ONE), color)
	# Threads that haven't torn yet.
	for k in 3:
		var u := (rough(id, k + 20) - 0.5) * long * 1.1
		var mid := (ragged(u, id) - 0.5) * 7.0
		var half := wide * 0.7 * (1.0 - absf(u) / long)
		if rough(jerk, k) > 0.25:
			pen.draw_line(at + a * u + b * (mid - half), at + a * (u + 3.0 - k * 2.0) + b * (mid + half), Color(violet.darkened(0.25), 0.8), 1.0)
	# And cracks in the air around it, there and gone again.
	for k in 6:
		if rough(jerk / 2, k + id) < 0.3:
			continue
		var from_u := (long - 1.0) * (1.0 if k == 0 else -1.0) if k < 2 else (rough(id, k) - 0.5) * long * 1.5
		var out_way := a * signf(from_u) if k < 2 else b * (1.0 if k % 2 else -1.0)
		var spot_at := at + a * from_u + (Vector2.ZERO if k < 2 else out_way * wide * 0.8)
		for step in 3:
			var next := spot_at + out_way.rotated((rough(id + k, step + jerk / 3) - 0.5) * 2.2) * (5.0 - step) * open
			pen.draw_line(spot_at, next, Color(violet.lightened(0.2), (0.85 - step * 0.25) * open), 1.0)
			spot_at = next
	if gone >= 0.0:
		return
	# Air rushing in, faster and faster until she comes.
	for k in 14:
		var t := fposmod(life * (0.8 + 1.4 * soon) + k * 0.271, 1.0)
		var way := Vector2(hole.way).rotated((k / 13.0 - 0.5) * 2.6)
		var from := at + way * lerpf(38.0, 8.0, t)
		pen.draw_line(from, from + way * 4.0, Color(world.IN_COLOR.lightened(0.35), 0.75 * sin(t * PI) * open), 1.0)
	# Two eyes in the dark, just before.
	if n == 0 and soon > 0.55:
		var out_a_bit := Vector2(hole.way) * 2.0
		for s: float in [-1.0, 1.0]:
			pen.draw_rect(Rect2((at + out_a_bit + Vector2(hole.way).orthogonal() * s * 4.0).floor(), Vector2(2, 2)), boss.EYE)
