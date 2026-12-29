# A bird that hovers around until it sees you, stares for a moment, then charges
# at you, bending your way as it comes. Hold the cyan portal in its way with nothing in your pocket
# and it flies right in; it comes back out twice as fast,
# knocks out other birds, and bounces off stone once (catch it again on the way back!). At full speed it smashes cracked walls.
# Or blast it with sand: that shoves it away and weighs it down,
# and enough of it knocks it out of the air. The stream from a portal you left
# somewhere is much stronger: it stuns the bird right away and carries it along.
extends RefCounted

enum { HOVER, STARE, CHARGE, SHOT, DAZED, STUNNED, LEAVE }

const SIGHT := 150.0        # how far it can see you, in pixels
const THIN := 14            # it notices you below it through a ledge this thick, in pixels
const STARE_TIME := 0.7     # how long it looks at you before it charges
const CHARGE_SPEED := 270.0 # you run at 90
const CURVE := 1.2           # how sharply a charge bends toward you, in radians per second
const LAUNCH_SPEED := 540.0 # when you shoot it back out
const FLY_SPEED := 45.0
const DAZED_TIME := 1.4     # after hitting something
const HUNT_TIME := 8.0      # how long it keeps looking after losing you
const HEARS := 1.7          # it also comes if it can fly to you, up to this many times SIGHT the long way round
const LOST := 0.4           # you can slip out of sight this long before it stops staring
const GRID := 8             # how finely it plans its way around walls
const CALM_TIME := 1.0      # before it can spot you again
const DRY_WEIGHT := 0.008   # how much each grain that hits it weighs it down (1 = drops)
const WET_WEIGHT := 0.016   # wet sand clings
const WATER_WEIGHT := 0.005
const SLOWEST := 0.25       # speed left when it's nearly weighed down
const HAND_PUSH := 12.0     # how hard each grain you shoot by hand shoves it away
const HAND_FASTEST := 220.0 # the most your shots can push it, in pixels per second
const GIVE_UP := 0.25       # seconds of being pushed back before it breaks off a charge
const HAND_FADE := 320.0    # how fast that push dies down
const SHAKE_OFF := 0.35     # how much it shakes off per second
const STUN_TIME := 3.0      # how long a placed portal's stream stuns it
const STUN_GRAINS := 5.0    # how many grains of the stream that takes
const STUN_PUSH := 7.0      # how hard each grain shoves it, in pixels per second
const STUN_FASTEST := 130.0
const SIZE := 4.0           # half its width
const BODY := Color("64525f")
const BONE := Color("f3e6cd")
const EDGE := Color("150e16")
const EYE := Color("ff5a30")
const WING := Color("4a3d4b")
const BEAK := Color("d9bd90")
# A carrion bird that wears a long bone mask, with ragged wings and a strip of temple
# cloth round its neck. One letter per pixel: Body, Rim of sunlight, Wing, feather tips
# (F), far wing (D), Tail, Neck cloth, Mask, mask in shadow (m), Eye, beaK, Leg.
const PAINT := {
	"B": Color("64525f"), "R": Color("cbb0a8"), "W": Color("4a3d4b"), "F": Color("937c86"),
	"D": Color("3d333e"), "T": Color("534552"), "N": Color("c4502f"), "M": Color("f8eed8"),
	"m": Color("c9b79a"), "E": Color("7a2018"), "K": Color("d9bd90"), "L": Color("8c7466")}
const FLAP: Array[Array] = [[
	"..F.F...........",
	"..WWFF...D......",
	"...WWWF.DD......",
	"....WWWWDD.MMM..",
	"T...RRRRRRMMEMM.",
	".TTBBBBBBNNMMMMK",
	"TT.BBBBBNN.mmmKK",
	"..T..BBB.N.....K",
	".....L.L........"], [
	"................",
	"................",
	"FFWW............",
	".FWWWWW..D.MMM..",
	"F..WWWWRRRMMEMM.",
	".TTBBBBBBNNMMMMK",
	"TT.BBBBBNN.mmmKK",
	"..T..BBB.N.....K",
	".....L.L........"], [
	"................",
	"................",
	"................",
	"...........MMM..",
	"T...RRRRRRMMEMM.",
	".TTBWWWBBNNMMMMK",
	"TT.WWWWWNN.mmmKK",
	".FWWWWDD.N.....K",
	"FFWWF..D........",
	".F.F............"]]
const DIVE: Array[String] = [
	"................",
	"................",
	"FFWWWW..........",
	"..FWWWWWRR.MMM..",
	"TTTBBBBBBNMMEMMK",
	".TTBBBBBBNNmmMMK",
	"..FWWWWBBN...mK.",
	"FFWWWW.........."]
const LIMP: Array[String] = [
	"................",
	"......L.L.......",
	"......L.L.......",
	"...BBBBBB.......",
	"..BBBBBBBNN.....",
	".FWRRRRRR.NMMM..",
	"FW..WWW..NMMWMM.",
	"F....WFF....mmKK"]

var world
var pos: Vector2
var home: Vector2
var vel := Vector2.ZERO
var state := HOVER
var time := 0.0             # seconds in this state
var life := 0.0
var beaten := 0.0           # how long it's been losing to your shots this charge
var shove := Vector2.ZERO   # how fast your hand shots are pushing it back
var scorched := 0           # how much fire has hit it
var blasted := 0.0          # grains from a placed portal that hit it just now
var bounces := 0            # left before it stops, once you've launched it
var hunting := 0.0          # seconds left of looking for you
var nest: Vector2           # where it goes back to when it gives up
var ground := Rect2()       # if set, it only bothers you in this part of its screen
var lair = null             # the screen its nest is on
var route := PackedVector2Array()
var listen_wait := 0.0      # seconds until it listens for you again
var unseen := 0.0           # how long you've been out of sight while it stares
var plan_wait := 0.0        # seconds until it plans its way again
var facing := 1.0
var side := 0.0             # which side of you it likes to circle, when there are two
var bend := CURVE           # how sharply this one's charge bends toward you
var weight := 0.0           # sand stuck to it: 0 = clean, 1 = too heavy to fly
var trail := PackedVector2Array()
var bits: Array[Color] = [BODY, WING]   # what flies off it when it breaks

func _init(the_world, at: Vector2, its_ground := Rect2()) -> void:
	ground = its_ground
	world = the_world
	pos = at
	home = at
	nest = at

func enter(next: int) -> void:
	state = next
	time = 0.0
	beaten = 0.0
	trail.clear()

# You left the screen: it forgets about you.
func calm_down() -> void:
	hunting = 0.0
	if state == STARE or state == CHARGE or state == STUNNED:
		home = pos
		enter(HOVER)

# You died with it in your pocket, far from its nest: it's back there.
func go_home() -> void:
	pos = nest
	home = nest
	vel = Vector2.ZERO
	hunting = 0.0
	weight = 0.0
	enter(HOVER)
	lair.birds.append(self)

func launch(from: Vector2, velocity: Vector2) -> void:
	pos = from
	vel = velocity
	facing = signf(vel.x) if vel.x != 0.0 else facing
	if lair != world.here:
		ground = Rect2()
		nest = from  # you brought it to a new screen, so it lives here now
		lair = world.here
	bounces = 1
	shove = Vector2.ZERO
	enter(SHOT)

func update(dt: float) -> void:
	if lair == null:
		lair = world.here
	time += dt
	life += dt
	weight = maxf(weight - SHAKE_OFF * dt, 0.0)
	blasted = maxf(blasted - 20.0 * dt, 0.0)
	if state != SHOT:
		pelted()
		pushed(dt)
	match state:
		HOVER:
			hunting = maxf(hunting - dt, 0.0) if on_its_ground() and not world.by_the_fire() else 0.0
			if hunting > 0.0:
				travel(lookout() if plan_wait <= dt else pos, dt)  # no clear shot: look for one
			elif home.distance_to(nest) > 12.0:
				travel(nest, dt)
			else:
				hover(dt)
			if time > CALM_TIME and sees_player():
				hunting = HUNT_TIME
				enter(STARE)
			elif time > CALM_TIME and (notices_below() or hears_you(dt)):
				hunting = HUNT_TIME
		STARE:
			facing = signf(world.mouth().x - pos.x)
			unseen = 0.0 if sees_player() else unseen + dt
			if unseen > LOST:
				unseen = 0.0
				enter(HOVER)
				time = CALM_TIME   # it knows you're there: straight back to looking
			elif time >= STARE_TIME and unseen == 0.0:
				# Aims at where you are now, then bends after you a little.
				vel = (world.mouth() - pos).normalized() * CHARGE_SPEED
				hunting = HUNT_TIME
				enter(CHARGE)
		CHARGE, SHOT:
			fly(dt)
		DAZED:
			# Drops, then gets its bearings and makes this its new spot.
			var fall := Vector2(0, 30.0 * dt)
			if not blocked(pos + fall):
				pos += fall
			if time >= DAZED_TIME:
				home = pos + Vector2(0, -24)
				enter(HOVER)
		STUNNED:
			tumble(dt)
		LEAVE:
			facing = signf(pos.x - world.W / 2.0)
			pos += Vector2(facing * 50.0, -110.0) * dt

# Slide back from your shots, whatever else it's doing.
func pushed(dt: float) -> void:
	var left := shove.length() * dt
	var way := shove.normalized()
	while left > 0.0:
		var step := way * minf(left, 1.0)
		left -= 1.0
		if blocked(pos + step):
			shove = Vector2.ZERO
			break
		pos += step
		home += step
	shove = shove.move_toward(Vector2.ZERO, HAND_FADE * dt)

# Out cold: it tumbles wherever the stream shoves it, then drops to the ground.
func tumble(dt: float) -> void:
	vel.y += 260.0 * dt
	vel.x = move_toward(vel.x, 0.0, 60.0 * dt)
	for way: Vector2 in [Vector2(vel.x * dt, 0), Vector2(0, vel.y * dt)]:
		var left := way.length()
		while left > 0.0:
			var step := way.normalized() * minf(left, 1.0)
			left -= 1.0
			if blocked(pos + step):
				if way.x != 0.0:
					vel.x = 0.0
				else:
					vel.y = 0.0
				break
			pos += step
	if time >= STUN_TIME:
		home = pos + Vector2(0, -24)
		enter(HOVER)

func hover(dt: float) -> void:
	if blocked(pos):
		travel(nest, dt)
		return
	var goal := home + Vector2(sin(life * 0.9) * 22.0, sin(life * 2.3) * 4.0)
	var step := (goal - pos).limit_length(FLY_SPEED * dt)
	if absf(step.x) > 0.1:
		facing = signf(step.x)
	if not blocked(pos + step):
		pos += step

# Fly somewhere the long way round, past walls and sand.
func travel(goal: Vector2, dt: float) -> void:
	if blocked(pos):
		# Buried, or wedged against the floor: wriggle up and out.
		if world.material(pos + Vector2(0, -4)) != world.STONE:
			pos.y -= 30.0 * dt
		home = pos
		route.clear()
		return
	plan_wait -= dt
	if plan_wait <= 0.0:
		plan_wait = 1.0
		plan(goal)
	if route.is_empty():
		home = pos
		return
	var step := (route[0] - pos).limit_length(FLY_SPEED * dt)
	if blocked(pos + step):
		route.clear()  # clipped a corner or something fell in the way: hop up a bit
		if not blocked(pos + Vector2(0, -1)):
			pos.y -= 1.0
		plan_wait = minf(plan_wait, 0.2)
		home = pos
		return
	pos += step
	home = pos
	if absf(step.x) > 0.1:
		facing = signf(step.x)
	if pos.distance_to(route[0]) < 1.0:
		route.remove_at(0)

func plan(goal: Vector2) -> void:
	var grid := AStarGrid2D.new()
	# In a big room, only the part around the bird and where it's going.
	var area := Rect2(pos, Vector2.ZERO).expand(goal).grow(72.0).intersection(Rect2(0, 0, world.W, world.H))
	grid.region = Rect2i(Vector2i(area.position / GRID), Vector2i((area.size / GRID).ceil()))
	grid.cell_size = Vector2(GRID, GRID)
	grid.offset = Vector2(GRID, GRID) / 2.0
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var from := Vector2i(pos / GRID)
	for y in range(grid.region.position.y, grid.region.end.y):
		for x in range(grid.region.position.x, grid.region.end.x):
			var cell := Vector2i(x, y)
			if cell != from and blocked(grid.get_point_position(cell)):
				grid.set_point_solid(cell)
	var to := Vector2i(goal / GRID).clamp(grid.region.position, grid.region.end - Vector2i.ONE)
	route = grid.get_point_path(from, to, true)
	if not route.is_empty():
		route.remove_at(0)  # that's the square it's already in

func fly(dt: float) -> void:
	trail.append(pos)
	if trail.size() > 5:
		trail.remove_at(0)
	if state == CHARGE:
		if world.by_the_fire():
			home = pos   # it shies away
			hunting = 0.0
			enter(HOVER)
			return
		curve(dt)
	var way := vel.normalized()
	var pace := lerpf(1.0, SLOWEST, weight) if state == CHARGE else 1.0
	if state == CHARGE:
		beaten = beaten + dt if -shove.dot(way) > vel.length() * pace else 0.0
		if beaten > GIVE_UP:
			home = pos
			enter(HOVER)
			return
	var left := vel.length() * dt * pace
	while left > 0.0:
		var step := minf(left, 1.0)
		left -= step
		if blocked(pos + way * step):
			var broke: bool = world.bird_hit(pos + way * (SIZE + 1.0), way)
			if state == SHOT:
				world.thump(6)
				if not broke and bounces > 0 and bounce(way):
					way = vel.normalized()
					continue
			enter(DAZED)
			return
		pos += way * step
		if state == CHARGE and world.bird_meets_player(self):
			return
		if state == SHOT:
			# On the rebound it still hits as hard, but you can catch it again
			# with a fresh click (not the one that launched it).
			if bounces == 0 and not world.bird_shot and world.flies_in(self):
				return
			world.bird_strikes(self)

# Lean toward you, but only until it's gone past.
func curve(dt: float) -> void:
	var to: Vector2 = world.mouth() - pos
	if to.dot(vel) <= 0.0:
		return
	var most := bend * dt * lerpf(1.0, SLOWEST, minf(weight, 1.0))
	vel = vel.rotated(clampf(vel.angle_to(to), -most, most))
	facing = signf(vel.x) if absf(vel.x) > 1.0 else facing

# Turn back off stone. Sand is too soft: it just stops there.
func bounce(way: Vector2) -> bool:
	var side := Vector2(signf(way.x), 0)
	var up := Vector2(0, signf(way.y))
	for corner: Vector2 in [Vector2(-SIZE, 0), Vector2(SIZE, 0), Vector2(0, -3), Vector2(0, 3)]:
		if world.is_grain(world.material(pos + way + corner)):
			return false
	var hit_side := way.x != 0.0 and blocked(pos + side)
	var hit_up := way.y != 0.0 and blocked(pos + up)
	if not hit_side and not hit_up:  # caught a corner dead on
		hit_side = true
		hit_up = true
	if hit_side:
		vel.x = -vel.x
	if hit_up:
		vel.y = -vel.y
	facing = signf(vel.x) if absf(vel.x) > 1.0 else facing
	bounces -= 1
	return true

# Sand and water in the air hit it, stick for a moment, and drop.
func pelted() -> void:
	for g in world.fly_pos.size():
		if world.fly_pos[g].distance_to(pos) > SIZE + 2.0:
			continue
		if world.fly_vel[g].length() < 80.0:
			continue  # already hit it and is dropping away; each grain counts once
		var stream: Vector2 = world.fly_dir[g]
		if stream != Vector2.ZERO:
			if state != STUNNED:
				blasted += 1.0
			else:
				vel = (vel + stream * STUN_PUSH).limit_length(STUN_FASTEST)
				time = 0.0  # stays stunned as long as it's in the stream
		else:
			shove = (shove + world.fly_vel[g].normalized() * HAND_PUSH).limit_length(HAND_FASTEST)
			if state == DAZED or state == STUNNED:
				world.fly_vel[g] = world.fly_vel[g] * 0.15
				continue
		var kind: int = world.fly_kind[g]
		if kind == world.FIRE or kind == world.LAVA:
			scorched += 1
		weight += WET_WEIGHT if kind == world.WET else WATER_WEIGHT if kind == world.WATER else DRY_WEIGHT
		world.fly_vel[g] = world.fly_vel[g] * 0.15
	weight = minf(weight, 1.0)
	if scorched > 9:   # up in flames
		scorched = 0
		world.knock_out(self, Vector2(0, -30))
		return
	if blasted >= STUN_GRAINS and state != STUNNED:
		vel = Vector2.ZERO
		blasted = 0.0
		enter(STUNNED)
		world.thump(5)
	elif weight >= 1.0 and state != STUNNED and state != DAZED:
		weight = 0.5
		enter(DAZED)

func blocked(at: Vector2) -> bool:
	for corner: Vector2 in [Vector2(-SIZE, 0), Vector2(SIZE, 0), Vector2(0, -3), Vector2(0, 3)]:
		if solid(at + corner):
			return true
	return false

func solid(at: Vector2) -> bool:
	var mat: int = world.material(at)
	return world.is_hard(mat) or world.is_grain(mat)

# Stone and sand both hide you. It needs room for its whole body to get to you,
# or it would clip a ledge on the way.
func on_its_ground() -> bool:
	return not ground.has_area() or ground.has_point(world.mouth())

func sees_player() -> bool:
	if not on_its_ground() or world.by_the_fire():
		return false
	return world.mouth().distance_to(pos) <= SIGHT and clear_from(pos)

# Could it charge at you from here without clipping anything?
func clear_from(from: Vector2) -> bool:
	var to: Vector2 = world.mouth() - from
	for k in range(int(to.length()) - 9, 0, -1):   # what blocks it is mostly near you
		if blocked(from + to.normalized() * k):
			return false
	return true

# You're somewhere below it, with nothing thicker than a ledge in between. It can't
# charge through that, but it knows you're there and comes round for a clear shot.
func notices_below() -> bool:
	var to: Vector2 = world.mouth() - pos
	if to.y <= 0.0 or to.length() > SIGHT or not on_its_ground() or world.by_the_fire():
		return false
	var inside := 0
	for k in range(1, int(to.length())):
		inside += int(solid(pos + to.normalized() * k))
		if inside > THIN:
			return false
	return true

# Close by, round a corner: it comes if there's a way to fly to you that isn't too long.
func hears_you(dt: float) -> bool:
	listen_wait -= dt
	if hunting > 0.0 or listen_wait > 0.0:
		return false
	listen_wait = 0.5
	if world.mouth().distance_to(pos) > SIGHT or not on_its_ground() or world.by_the_fire():
		return false
	var goal := lookout()
	if not good_spot(goal):
		return false
	plan(goal)
	var long := 0.0
	var last := pos
	for spot in route:
		long += last.distance_to(spot)
		last = spot
	return last.distance_to(goal) < GRID * 1.5 and long < SIGHT * HEARS

# Somewhere near you with a clear shot: above you if it can, or else from the side,
# or else wherever there's a gap.
func lookout() -> Vector2:
	var you: Vector2 = world.mouth()
	var toward := 1.0 if pos.x >= you.x else -1.0
	for spot: Vector2 in [Vector2(side * 36.0, -50), Vector2(toward * 44.0, -44), Vector2(-toward * 44.0, -44),
			Vector2(toward * 60.0, -20), Vector2(-toward * 60.0, -20)]:
		if good_spot(you + spot):
			return square(you + spot)
	for up in range(7, -2, -1):
		for out in range(2, 10):
			for way: float in [toward, -toward]:
				var at := you + Vector2(way * out, -up) * GRID
				if good_spot(at):
					return square(at)
	return you + Vector2(side * 36.0, -50)

# The middle of the square of its flight plan that this is in.
func square(at: Vector2) -> Vector2:
	return ((at / GRID).floor() + Vector2(0.5, 0.5)) * GRID

func good_spot(at: Vector2) -> bool:
	at = square(at)
	return at.x > 8.0 and at.y > 8.0 and at.x < world.W - 8.0 and at.y < world.H - 8.0 and not blocked(at) and clear_from(at)

func draw() -> void:
	var at := pos.floor()
	if state == STARE:
		# Shakes harder the closer it is to charging.
		at.x += roundf(sin(life * 60.0) * time / STARE_TIME * 1.5)
	var fast := state == CHARGE or state == SHOT
	for k in trail.size():
		dot(trail[k].floor(), Vector2(-3, 0), Color(BONE, 0.07 * (k + 1)), 5)
		dot(trail[k].floor(), Vector2(-2, -1), Color(WING, 0.12 * (k + 1)), 4)
	var pose: Array = LIMP if state == DAZED or state == STUNNED else DIVE if fast \
		else FLAP[1] if state == STARE and time > STARE_TIME * 0.5 \
		else FLAP[[0, 1, 2, 1][int(life * (9.0 if state == STARE else 6.0)) % 4]]
	var dirt: Color = world.COLORS[world.SAND].darkened(0.25)
	# Tilts along the way it's flying.
	var slope := clampf(vel.y / maxf(absf(vel.x), 1.0), -1.0, 1.0) * 0.7 if fast else 0.0
	# A dark edge first, then the bird, so it stands out from the ruins.
	for way: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		for y in pose.size():
			for run in runs(pose[y]):
				if slope == 0.0:
					dot(at + way, Vector2(run.x - 7, y - 5), EDGE, run.y)
				else:
					for x in range(run.x, run.x + run.y):
						dot(at + way, Vector2(x - 7, y - 5 + roundf((x - 7) * slope)), EDGE, 1)
	for y in pose.size():
		for x in pose[y].length():
			var part: String = pose[y][x]
			if part == ".":
				continue
			var color: Color = PAINT[part]
			if part in "BWRTDF":
				color = color.lerp(dirt, minf(weight, 1.0) * 0.8)
			elif part == "E" and (state == STARE or state == CHARGE):
				color = EYE.lightened(0.3 + 0.3 * sin(life * 30.0))
			dot(at, Vector2(x - 7, y - 5 + roundf((x - 7) * slope)), color, 1)
	if state == DAZED or state == STUNNED:
		var stars := 5 if state == STUNNED else 3
		for k in stars:  # going round its head
			var star := Vector2.from_angle(life * 6.0 + k * TAU / stars) * Vector2(6, 2)
			world.draw_rect(Rect2((at + star + Vector2(0, -8)).floor(), Vector2.ONE), Color("ffe08a"))
	if state == STARE:
		world.draw_rect(Rect2(at + Vector2(-1, -15), Vector2(2, 4)), EYE)
		world.draw_rect(Rect2(at + Vector2(-1, -10), Vector2(2, 1)), EYE)

# Where each unbroken stretch of a row starts, and how long it is.
func runs(row: String) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for x in row.length():
		if row[x] == ".":
			continue
		if x > 0 and row[x - 1] != ".":
			found[-1].y += 1
		else:
			found.append(Vector2i(x, 1))
	return found

# A row of pixels, flipped to match the way it's facing.
func dot(at: Vector2, offset: Vector2, color: Color, length: int) -> void:
	var x := offset.x if facing >= 0.0 else -offset.x - length + 1
	world.draw_rect(Rect2(at + Vector2(x, offset.y), Vector2(length, 1)), color)
