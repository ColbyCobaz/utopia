# The Sand Mother: the centipede all the others come from, wearing the face of a mage.
# The mask lies half buried in the last room with a gem on its forehead. Come close and
# it looks up at you. Then she hunts you from below: leg tips feel their way out of the
# sand where she's about to come up, she leaps through where you are, and when she's
# done she rears up and spits burning seeds. The mask splits down the middle: it's her jaws.
# Sometimes she climbs the back wall, crawls along the ceiling until she's over you,
# and lets go. Every slam, and her crawling, brings stalactites down. Catch a seed or a
# stalactite with your empty cyan portal and launch it: that cracks the mask, and shows
# what's looking out from under it.
# When she's hurt badly enough she goes to ground, deep down, to heal. Dig, and
# drag her out with the purple portal. She also opens a sinkhole under you: shoot
# anything into her mouth until she chokes. And wet sand holds her fast.
# Sand just slides off her shell, but the stream from a portal you left somewhere
# knocks her out for a while, and then a catch hurts twice as much.
# Once the mask is broken: her own portals (rift.gd), then the wall and the knot (trial.gd).
extends RefCounted

const Bird := preload("res://bird.gd")
const Ember := preload("res://ember.gd")
const Spike := preload("res://spike.gd")
const Rift := preload("res://rift.gd")   # her portals, once the mask breaks
const Trial := preload("res://trial.gd")   # the wall and the knot, after that

enum { SLEEP, INTRO, UNDER, WARN, LEAP, REST, STUN, DYING, GONE, PIT, DEN, FLOP, PROWL, BREAK, RIFT, SWEEP, COIL }

# Try changing these!
const HITS := 20              # how much she can take. No bar: she cracks and gets shorter
const STUN_HURTS := 2        # how much a catch hurts her while she's knocked out
const LEAPS: Array[int] = [2, 2, 3, 3, 3, 4, 4]   # leaps in a row, more as she gets hurt
const LEAD: Array[float] = [0.25, 0.7]   # how much she leaps at where you're heading: fresh, nearly beaten
const WARNING := 0.75        # seconds the sand boils before she comes out
const HURRY := 0.04          # and how much shorter that gets every time she's hit
const BREATHER := 1.8        # seconds she stays under after resting
const SEEDS: Array[int] = [2, 2, 2, 3, 3, 3, 4]   # how many she spits in a row, more as she gets hurt
const SEED_GAP := 0.85       # seconds between them
const WIND_UP := 0.7         # her throat glows this long before the first
const SPIKES: Array[int] = [1, 1, 2, 2, 2, 3, 3]  # stalactites that come down when she slams
const SPIKE_GAP := 24        # how far apart they hang
const GROW_BACK := 9.0       # seconds until a new one has grown
const REST_TIME := 2.6       # how long she stays up after the last seed
const REST_HEIGHT := 58.0
const STUN_TIME := 3.0
const BLAST_LEAST := 30      # grains your charged blast needs to hurt her when her shell is open
const STUN_GRAINS := 24.0    # how much of a placed portal's stream knocks her out
const STUN_AGAIN := 7.0      # seconds before that can work again
const FLIGHT := 1.35         # seconds from leaving the sand to reaching you; longer = higher
const FALL := 360.0          # gravity for her
const SWIM := 240.0          # her speed under the sand
const LENGTH := 35           # pieces, with the head
const PIT_TIME := 4.5        # how long she keeps a sinkhole going
const PIT_PULL := 42.0       # how fast it drags you in (you run at 90)
const PIT_DEEP := 26.0       # how far down her mouth is
const PIT_RATE := 12         # grains she swallows per tick...
const PIT_MOST := 1500       # ...and altogether. She spits them all out again
const CHOKE_GRAINS := 80    # how much you have to shoot into her mouth
const HALF := 10             # with this many hits left her mask breaks, and she starts using portals
const BREAK_TIME := 3.1      # how long that takes. Nothing hurts either of you
const DENS: Array[int] = [17, 13]   # she goes to ground to heal when she has this many hits left
const DEN_DEEP := 82.0       # how deep
const DEN_TIME := 16.0       # how long you have to dig her up before she gets a hit back
const GRIP_REACH := 18.0     # how close the purple portal has to get to grab her
const GRIP_TIME := 0.6       # and for how long
const BOG_CELLS := 70        # how much wet sand or water where she comes up gets her stuck
const BOG_TIME := 4.0        # how long she's stuck
const REGROW_TIME := 1.6     # how long the light takes to run down her when she heals
const HEALS := 2             # hits she gets back if you leave her down there
const SHORTEST := 11         # pieces left at the very end
const SPACING := 6.0
const DEADLY := 11          # only this many pieces hurt you, the rest is just tail
const CLIMB := 150.0         # how fast she climbs out to the ceiling
const PROWL_SPEED := 125.0   # and crawls along it, after you
const PROWL_TIME := 5.0      # she drops after this long, even if she isn't over you
const HANG := 0.85           # how long she hangs over you first: your chance to move
const HELLO := 2.8           # how long the mask looks at you before the fight
const HELLO_AGAIN := 0.5     # and once you've met

const WAKE_AT := 130         # she wakes when you get this far in
const DEEP := 170.0
const DOOR := Rect2i(1, 106, 3, 22)
const MIDDLE := 260.0
const LEFT := 62.0           # she stays between these
const RIGHT := 458.0

const EDGE := Color("0e080b")
const SHELL: Array[Color] = [Color("1e0f13"), Color("43191c"), Color("742a26"), Color("a84a34"), Color("eda878")]
const LEG: Array[Color] = [Color("5a2622"), Color("a4523a"), Color("f0a868")]
const BONE: Array[Color] = [Color("4e4444"), Color("85776c"), Color("bfb09a"), Color("e6dcc4"), Color("fffaec")]
const EYE := Color("ffb040")
const PALE: Array[Color] = [Color("9a6a5a"), Color("f0cdaa")]
const HEALING := Color("ffe08a")
const GLOW := Color("ff6a2a")
const MUD := Color("5a3a2c")
const CLOTH := Color("9c2f26")      # paint on the mask: whoever wore it was somebody
const GEM_COLOR := Color("70f0c0")
const TURNS := 32

var world
var state := SLEEP
var time := 0.0
var life := 0.0
var hits := HITS
var body := PackedVector2Array()   # the head first
var vel := Vector2.ZERO
var goal := MIDDLE                 # where she'll come out
var leaps := 0                     # left before she rests
var pause := 0.0                   # how long she stays under this time
var spitting := false              # rearing up to spit seeds
var seeds := 0                     # how many are still to come
var next_seed := 0.0
var side := 1.0                    # which side of you the next one goes to
var hanging: Array[Dictionary] = []   # her stalactites: at, and seconds until it has grown back
var resting := false               # come out to look around, not to leap
var pitting := false               # come up to open a sinkhole
var prowling := false              # come up to climb to the ceiling
var hang := -1.0                   # hanging over you: seconds until she lets go
var knocked := 0                   # stalactites she has knocked loose up there
var tilt := 0.0                    # how the mask is turned
var tilt_to := 0.0
var next_twitch := 0.0
var brood: Array[Dictionary] = []  # little ones that spill out of her when she's hit
var mask_at := Vector2.ZERO        # where the mask lies when it's over
var bogged := false                # stuck in wet sand
var rift: Rift
var trial: Trial
var sweeping := false              # about to stand up as a wall
var coiling := false               # about to climb round the basin
var breaking := false              # about to break her mask
var broken := false                # and it's done
var rifting := false               # under the sand, about to tear a hole
var denning := false               # about to go to ground
var dens := DENS.duplicate()
var turn := 0                      # what she does after her leaps, in turns
var depth := 0.0                   # how far down she's sitting
var choke := 0.0
var grip := 0.0
var eaten := PackedByteArray()     # sand she still has to spit out
var spit_at := MIDDLE
var regrown := 0.0                 # a wave of light runs down her when she has healed
var holding := false
var bait := true                   # the gem is still lying there
var safe := 0.0                    # seconds she can't be hurt
var flash := 0.0
var blasted := 0.0
var no_stun := 0.0
var clang := 0.0                   # a blast just bounced off her shell
var clangs := 0                    # how many have (so ears.gd can tell)
var jaws := 0.0
var landed := false
var beaten := false
var pictures := {}

func _init(the_world) -> void:
	world = the_world
	rift = Rift.new(self)
	trial = Trial.new(self)
	for k in LENGTH:
		body.append(Vector2(MIDDLE, DEEP + 40.0 + k * 2.0))

# How far gone she is: 0 = fresh, 6 = one hit left. All her lists of 7 go by this, so
# you can change HITS and the fight still builds up from start to end.
func worn_down() -> float:
	return float(HITS - hits) * 6.0 / (HITS - 1)

# How long she is now.
func pieces() -> int:
	return SHORTEST + ceili(float(LENGTH - SHORTEST) * hits / HITS)

func enter(next: int) -> void:
	state = next
	time = 0.0

# --- Every tick ---
func update(dt: float) -> void:
	time += dt
	life += dt
	grow_spikes(dt)
	burn_out()
	fill_springs()
	spit_out()
	safe = maxf(safe - dt, 0.0)
	flash = maxf(flash - dt, 0.0)
	clang = maxf(clang - dt, 0.0)
	regrown = maxf(regrown - dt, 0.0)
	no_stun = maxf(no_stun - dt, 0.0)
	blasted = maxf(blasted - 14.0 * dt, 0.0)
	turn_face(dt)
	run_brood(dt)
	var open := 0.0
	match state:
		SLEEP:
			if world.pos.x > WAKE_AT:
				wake()
			return
		INTRO:
			if time > HELLO - 0.5:
				rumble(MIDDLE)
				world.thump(2)
			if time > HELLO:
				world.met_boss = true
				body[0] = Vector2(MIDDLE, DEEP)
				vel = Vector2(0, -235)
				come_out()
		UNDER:
			if sweeping:
				goal = trial.behind_you()
			swim(dt)
			if rifting and time >= pause:
				rifting = false
				enter(RIFT)
				rift.start()
			elif time >= pause and absf(body[0].x - goal) < 6.0:
				enter(WARN)
		WARN:
			swim(dt)
			rumble(goal)
			world.thump(1)
			if time >= WARNING - HURRY * worn_down():
				if pitting:
					open_pit()
				elif sweeping:
					enter(SWEEP)
					trial.stand_up()
				elif coiling:
					enter(COIL)
					trial.climb_up()
				elif prowling:
					hang = -1.0
					knocked = 0
					enter(PROWL)
					burst(goal, 30)
				elif is_boggy(goal):
					vel = Vector2.ZERO
					bogged = true
					enter(REST)
					start_spitting(1)   # stuck, she panics: catch that one!
					burst(goal, 20)
				elif resting:
					vel = Vector2.ZERO
					enter(REST)
					start_spitting(SEEDS[clampi(int(worn_down()), 0, SEEDS.size() - 1)])
					burst(goal, 30)
				else:
					aim_leap()
					come_out()
		LEAP:
			open = 1.0
			fly(dt)
		REST:
			# The calm face, and then it snaps.
			open = 1.3 if spitting else 1.6 if sin(life * 2.3) > 0.9 else 0.0
			spit_seeds(dt)
			look_around(dt)
		STUN:
			lie_there(dt)
		PIT:
			open = 1.3
			sink(dt)
		DEN:
			hide(dt)
		FLOP:
			open = 1.0
			flop(dt)
		PROWL:
			open = 1.3 if hang >= 0.0 else 0.15
			prowl(dt)
		BREAK:
			open = 1.6 if time > 1.5 else 0.0
			break_mask(dt)
		RIFT:
			open = 1.3
			rift.update(dt)
		SWEEP:
			open = 1.4
			trial.sweep(dt)
		COIL:
			trial.knot(dt)
			trial.shrug_off()
		DYING:
			fall_apart(dt)
		GONE:
			drop_gem()
			return
	jaws = lerpf(jaws, open, 0.2)
	if state not in [RIFT, SWEEP]:
		follow()
	if state in [LEAP, REST, STUN, PIT, FLOP, PROWL, RIFT]:
		meet_catches()
	if state in [LEAP, REST, STUN, PROWL, RIFT]:
		feel_stream()
	if state in [LEAP, REST, UNDER, WARN, PIT, PROWL, RIFT, SWEEP, COIL] and safe <= 0.0:
		touch_player()
		glance_off()

func wake() -> void:
	enter(INTRO)
	if world.met_boss:
		time = HELLO - HELLO_AGAIN
	# The way back shuts.
	world.fill(DOOR.position.x, DOOR.position.y, DOOR.size.x, DOOR.size.y, world.STONE)
	world.here.veils.clear()
	world.thump(10)

# The rest of her trails behind her head.
func follow() -> void:
	for k in range(1, body.size()):
		var gap := body[k - 1] - body[k]
		if gap.length() > SPACING:
			body[k] = body[k - 1] - gap.normalized() * SPACING
	if state == REST and not bogged and (spitting or time < REST_TIME):
		# Reared up she sways like a snake, every piece a little later than the one above.
		for k in range(1, body.size()):
			var bend := sin(k * 0.62 - life * 2.1) * 10.0 * maxf(sin(minf(k / 11.0, 1.0) * PI), 0.0)
			var spot := Vector2(lerpf(body[0].x, goal, minf(k / 8.0, 1.0)) + bend, body[0].y + k * SPACING * 0.92)
			body[k] = body[k].lerp(spot, 0.22)

func swim(dt: float) -> void:
	var to := Vector2(goal, DEEP + 6.0) - body[0]
	vel = vel.move_toward(to.limit_length(1.0) * minf(SWIM, to.length() * 6.0), 900.0 * dt)
	body[0] += vel * dt
	# A little trail of dust gives her away.
	if world.ticks % 3 == 0 and body[0].y > top_of(body[0].x):
		puff(Vector2(body[0].x, top_of(body[0].x) - 1.0), Vector2(randf_range(-12, 12), randf_range(-30, -8)), 0.35)

# Picks where to come out next, on whichever side of you has more room.
func go_under(how_long: float, to_rest: bool) -> void:
	enter(UNDER)
	pitting = false
	prowling = false
	rifting = false
	sweeping = false
	coiling = false
	pause = how_long
	resting = to_rest
	var you: float = world.pos.x + 4.0
	var far := randf_range(95, 135) if to_rest else randf_range(110, 145)
	var side := 1.0 if you < MIDDLE else -1.0
	if not to_rest and randf() < 0.35 and you - side * far > LEFT and you - side * far < RIGHT:
		side = -side
	goal = clampf(you + side * far, LEFT, RIGHT)

func aim_leap() -> void:
	# A curve through where you are now, a little faster every time she's hurt.
	var t := FLIGHT - 0.03 * worn_down()
	var spot: Vector2 = world.mouth()
	# Running in a straight line won't save you: she aims ahead. Turn back once she's in the air.
	spot.x = clampf(spot.x + world.vel.x * t * lerpf(LEAD[0], LEAD[1], worn_down() / 6.0), 20.0, world.W - 20.0)
	var to: Vector2 = spot - body[0]
	vel = Vector2(to.x / t, to.y / t - 0.5 * FALL * t)

func come_out() -> void:
	enter(LEAP)
	landed = false
	burst(body[0].x, 46)
	world.thump(9)

func fly(dt: float) -> void:
	vel.y += FALL * dt
	body[0] += vel * dt
	if bait and body[0].y < bait_at().y + 4.0:
		bait = false
	if vel.y > 0.0 and not landed and body[0].y > top_of(body[0].x):
		landed = true
		burst(body[0].x, 40)
		world.thump(8)
		drop_spikes(SPIKES[clampi(int(worn_down()), 0, SPIKES.size() - 1)])
	if vel.y > 0.0 and body[0].y > DEEP:
		vel = Vector2(vel.x * 0.4, 60.0)
		leaps -= 1
		if leaps > 0:
			go_under(0.35, false)
		elif leaps == 0:
			# In turns: spit seeds, come from above, or a sinkhole.
			turn += 1
			go_under(0.6, true)
			if broken:
				pass   # after all that, only her seeds
			elif turn % 3 == 2:
				resting = false
				prowling = true
				goal = LEFT if world.pos.x + 4.0 > MIDDLE else RIGHT
			elif turn % 3 == 0:
				resting = false
				pitting = true
				goal = clampf(world.pos.x + 4.0, LEFT + 10.0, RIGHT - 10.0)
		elif breaking:
			start_breaking()
		elif denning:
			go_to_ground()
		else:
			new_round(BREATHER)   # just been hit: a moment to breathe

# --- The ceiling is hers too ---
func roof(x: float) -> float:
	var sum := 0.0
	for k in range(-2, 3):
		sum += ceiling(clampi(int(x) + k * 5, 5, world.W - 6))
	return sum / 5.0 + 8.0

func prowl(dt: float) -> void:
	vel = Vector2.ZERO
	var you: float = world.pos.x + 4.0
	if hang >= 0.0:
		# She lets her head down, and dust trickles onto the spot.
		hang -= dt
		body[0] = body[0].move_toward(Vector2(goal, roof(goal) + 20.0), 40.0 * dt)
		if world.ticks % 2 == 0:
			puff(body[0] + Vector2(randf_range(-8, 8), 8), Vector2(randf_range(-5, 5), randf_range(30, 90)), randf_range(0.5, 1.0))
		if hang < 0.0:
			enter(LEAP)
			landed = false
			leaps = -1
			vel = Vector2(0, 50)
		return
	var high := roof(body[0].x)
	if body[0].y > high + 14.0:
		body[0] = body[0].move_toward(Vector2(goal, high), CLIMB * dt)
		time = 0.0
		return
	body[0].x = clampf(move_toward(body[0].x, you, PROWL_SPEED * dt), LEFT, RIGHT)
	body[0].y = move_toward(body[0].y, high, 90.0 * dt)
	goal = body[0].x
	if world.ticks % 5 == 0:
		puff(body[randi() % 8] + Vector2(0, -6), Vector2(randf_range(-12, 12), 20), 0.5)
	if time > 0.5 + knocked * 1.1 and knocked < 2:
		knocked += 1
		drop_spikes(1)
	if absf(goal - clampf(you, LEFT, RIGHT)) < 6.0 and time > 0.8 or time > PROWL_TIME:
		hang = HANG
		world.thump(5)

func new_round(wait: float) -> void:
	leaps = LEAPS[clampi(int(worn_down()), 0, LEAPS.size() - 1)]
	go_under(wait, false)
	if broken:
		# In turns: her holes, then the wall, then the knot.
		trial.turn += 1
		rifting = trial.turn % 3 == 1
		sweeping = trial.turn % 3 == 2
		coiling = trial.turn % 3 == 0
		if sweeping:
			trial.pick_side()
		elif coiling:
			goal = MIDDLE + (62.0 if world.pos.x + 4.0 < MIDDLE else -62.0)

func look_around(dt: float) -> void:
	if bogged and world.ticks % 2 == 0:
		# Mud flies off her as she struggles.
		world.feathers.append({"at": body[randi() % 5] + Vector2(randf_range(-8, 8), 4), "vel": Vector2(randf_range(-70, 70), randf_range(-90, -20)),
			"time": randf_range(0.3, 0.7), "color": MUD.lightened(randf() * 0.2)})
	var up := spitting or time < (BOG_TIME if bogged else REST_TIME)
	var high := top_of(goal) - (REST_HEIGHT * 0.6 if bogged else REST_HEIGHT) if up else DEEP + 6.0
	var lean := clampf((world.pos.x - goal) * 0.12, -12.0, 12.0)
	var spot := Vector2(goal + ((sin(time * 24.0) * 3.0 if bogged else sin(time * 2.6) * 9.0) + lean if up else 0.0), high + sin(time * 4.0) * 3.0)
	body[0] = body[0].move_toward(spot, 130.0 * dt)
	vel = Vector2.ZERO
	if not up and body[0].y > DEEP:
		if bogged:
			bogged = false
			dry_out(goal)
		new_round(BREATHER)

func start_spitting(how_many: int) -> void:
	spitting = true
	seeds = how_many
	next_seed = WIND_UP
	side = 1.0 if body[0].x > world.mouth().x else -1.0

# One after the other, each to a different side of you.
func spit_seeds(dt: float) -> void:
	if not spitting:
		return
	next_seed -= dt
	if next_seed > 0.0:
		return
	spit_one(side)
	side = -side
	seeds -= 1
	next_seed = SEED_GAP
	if seeds == 0:
		spitting = false
		time = 0.0   # and still looks around for a while: your chance

func spit_one(to_side: float) -> void:
	var from := body[0] + Vector2(0, -6)
	var where := Vector2(to_side * randf_range(62, 84), randf_range(-52, -30)) if seeds % 3 else Vector2(to_side * 20.0, -78)
	world.here.birds.append(Ember.new(world, from, where, Vector2(to_side * 60.0, -190)))
	world.thump(5)

# --- The ceiling ---
# Where each one hangs: every so often, wherever the ceiling has room under it.
func hang_spikes() -> void:
	for x in range(int(LEFT) - 6, int(RIGHT) + 7, SPIKE_GAP):
		if x > 226 and x < 294:
			continue   # the basin is there
		var y := ceiling(x)
		hanging.append({"at": Vector2(x, y + 5.0), "wait": 0.0})

func ceiling(x: int) -> int:
	for y in range(4, 80):
		if world.cells[y * world.W + x] != world.STONE:
			return y
	return 80

func grow_spikes(dt: float) -> void:
	if hanging.is_empty():
		hang_spikes()
	for one in hanging:
		one.wait = maxf(one.wait - dt, 0.0)

# The first one comes down on you, the others around you.
func drop_spikes(how_many: int) -> void:
	var you: float = world.pos.x + 4.0 + world.vel.x * 0.4
	var ready := hanging.filter(func(one: Dictionary) -> bool: return one.wait <= 0.0)
	ready.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return absf(a.at.x - you) < absf(b.at.x - you))
	for k in mini(how_many, ready.size()):
		# Never two next to each other: there's always a way out.
		var one: Dictionary = ready[mini(k * 3, ready.size() - 1)]
		if one.wait > 0.0:
			continue
		one.wait = GROW_BACK
		var spike := Spike.new(world, one.at)
		spike.time = -0.25 * k
		world.here.birds.append(spike)

func draw_hanging(pen: Node2D) -> void:
	for one in hanging:
		var grown := clampf(1.0 - one.wait / (GROW_BACK * 0.6), 0.0, 1.0)
		if grown > 0.0:
			Spike.paint_on(pen, (one.at - Vector2(0, roundf((1.0 - grown) * 13.0))).floor(), PI / 2.0, 0.0, 1.0)

# Once she's beaten, everything she threw goes out.
func burn_out() -> void:
	if state in [DYING, GONE]:
		for bird: Bird in world.here.birds.duplicate():
			if bird.state != Bird.SHOT:
				bird.enter(Bird.LEAVE)
				world.here.birds.erase(bird)

func lie_there(dt: float) -> void:
	if state == STUN and time < 0.8:
		body[0].x += (45.0 if vel.x > 0.0 or body[0].x < LEFT + 20.0 else -45.0) * dt   # slumps over
	for k in body.size():
		if world.material(body[k] + Vector2(0, 7)) in [world.EMPTY, world.WATER]:
			body[k].y += 130.0 * dt
	if state == STUN and time > STUN_TIME:
		no_stun = STUN_AGAIN
		vel = Vector2(0, 60)
		if breaking:
			start_breaking()
		elif denning:
			go_to_ground()
		else:
			new_round(1.2)

# --- The sinkhole ---
func open_pit() -> void:
	enter(PIT)
	choke = 0.0
	spit_at = goal
	depth = top_of(goal) + PIT_DEEP
	vel = Vector2.ZERO

# She swallows sand from below, so everything above slides down to her: you too.
func sink(dt: float) -> void:
	body[0] = body[0].move_toward(Vector2(goal, depth), 90.0 * dt)
	world.thump(1)
	var gap: float = goal - world.pos.x - 4.0
	if absf(gap) < 90.0 and absf(gap) > 2.0 and world.on_ground():
		world.rem.x += signf(gap) * PIT_PULL * dt
	var mouth := body[0] + Vector2(0, -7)
	# Slowly at first, so you've got a moment to see it coming.
	var left := int(lerpf(3.0, PIT_RATE, minf(time / 1.5, 1.0))) if eaten.size() < PIT_MOST else 3
	for y in range(int(mouth.y) + 5, int(mouth.y) - 9, -1):
		for x in range(int(mouth.x) - 9, int(mouth.x) + 10):
			var i: int = y * world.W + x
			if left > 0 and world.cells[i] in [world.SAND, world.WET, world.WATER]:
				eaten.append(world.cells[i])
				world.cells[i] = world.EMPTY
				left -= 1
	# Whatever you shoot in there goes down the wrong way.
	for g in range(world.fly_pos.size() - 1, -1, -1):
		if world.fly_pos[g].distance_to(mouth) < 16.0 and world.fly_vel[g].length() > 50.0:
			eaten.append(world.fly_kind[g])
			choke += 1.0
			world.fly_kind.remove_at(g)
			world.fly_dir.remove_at(g)
			world.fly_pos.remove_at(g)
			world.fly_vel.remove_at(g)
	if choke > CHOKE_GRAINS:
		pull_out()
	elif time > PIT_TIME:
		new_round(BREATHER)

# None of the sand is ever lost: it comes back up as a fountain.
func spit_out() -> void:
	if state in [PIT, STUN, FLOP] or eaten.is_empty():
		return
	for k in mini(12, eaten.size()):
		var x := clampf(spit_at + randf_range(-7, 7), 6.0, world.W - 7.0)
		var y := top_of(x) - 1.0
		if y < 83.0 or world.cells[int(y) * world.W + int(x)] != world.EMPTY:
			continue
		world.fly_kind.append(eaten[eaten.size() - 1])
		world.fly_dir.append(Vector2.ZERO)
		world.fly_pos.append(Vector2(x, y))
		world.fly_vel.append(Vector2(randf_range(-55, 55), randf_range(-210, -110)))
		eaten.remove_at(eaten.size() - 1)

# --- The mask breaks ---
func start_breaking() -> void:
	breaking = false
	enter(BREAK)
	rift.close()
	# In front of you, where you can see it.
	goal = clampf(world.pos.x + (95.0 if world.pos.x < MIDDLE else -95.0), LEFT + 10.0, RIGHT - 10.0)
	for k in body.size():
		body[k] = Vector2(goal, DEEP + k * 2.0)

func break_mask(dt: float) -> void:
	safe = 1.0
	vel = Vector2.ZERO
	var before := time - dt
	if time < 0.5:
		rumble(goal)
		return
	if before < 0.5:
		burst(goal, 40)
		world.thump(8)
	var up := top_of(goal) - REST_HEIGHT - 6.0
	if time < 2.5:
		# She rears up, very still. Then she shakes, and it comes apart.
		var shake := clampf((time - 0.9) * 2.5, 0.0, 1.0) if time < 1.5 else 0.3
		body[0] = body[0].move_toward(Vector2(goal, up), 260.0 * dt)
		body[0] += Vector2(randf_range(-2.5, 2.5), 0) * shake
	if before < 1.5 and time >= 1.5:
		broken = true
		flash = 0.3
		world.thump(20)
		world.flash(body[0], 110.0, world.IN_COLOR, 0.8)
		for k in 46:
			world.feathers.append({"at": body[0] + Vector2(randf_range(-7, 7), randf_range(-10, 10)), "vel": Vector2.from_angle(randf() * TAU) * randf_range(40, 200) + Vector2(0, -50),
				"time": randf_range(0.6, 1.6), "color": [BONE[2], BONE[3], BONE[4], CLOTH, world.IN_COLOR][k % 5]})
	if before < 1.7 and time >= 1.7:
		# Something behind it could always do this. A hole opens under her, and she drops in.
		rift.holes.append({"at": Vector2(goal, top_of(goal) - 1.0), "way": Vector2.UP, "open": 0.0, "full": 0.0})
		rift.time = 0.0
		rift.glow = 0.5
		rift.gone = -1.0
		rift.tears += 1
	for hole in rift.holes:
		hole.open = move_toward(hole.open, 0.0 if time > BREAK_TIME - 0.35 else 1.0, dt * 3.5)
	if time > 2.35:
		body[0] = body[0].move_toward(Vector2(goal, DEEP), 420.0 * dt)
	if time > BREAK_TIME:
		rift.close()
		safe = 0.0
		new_round(0.5)

# --- Going to ground ---
func go_to_ground() -> void:
	denning = false
	enter(DEN)
	grip = 0.0
	goal = clampf(body[0].x, LEFT + 40.0, RIGHT - 40.0)
	depth = minf(top_of(goal) + DEN_DEEP, world.H - 20.0)

func hide(dt: float) -> void:
	body[0] = body[0].move_toward(Vector2(goal, depth + sin(life * 3.0)), 110.0 * dt)
	vel = Vector2.ZERO
	# The sand over her heaves as she breathes.
	if fmod(time, 1.1) < 0.45:
		rumble(goal)
	# Get the purple portal down to her and hold on.
	if world.in_open > 0.5 and world.in_at.distance_to(body[0]) < GRIP_REACH:
		grip += dt
		world.thump(3)
		body[0] += Vector2(randf_range(-1.5, 1.5), randf_range(-1.5, 1.5))
		if grip > GRIP_TIME:
			pull_out()
			return
	else:
		grip = maxf(grip - dt * 0.3, 0.0)
	if time > DEN_TIME:
		# Too late: she's got some strength back.
		heal(mini(hits + HEALS, HITS))
		leaps = LEAPS[clampi(int(worn_down()), 0, LEAPS.size() - 1)]
		aim_leap()
		come_out()

func heal(up_to: int) -> void:
	hits = up_to
	while body.size() < pieces():
		body.append(body[body.size() - 1])
	regrown = REGROW_TIME
	world.thump(10)

# Drops off whatever she's holding on to.
func let_go() -> void:
	enter(LEAP)
	landed = false
	leaps = -1
	vel = Vector2(0, 50)

# Yanked out of the sand, she lands on her back.
func pull_out() -> void:
	enter(FLOP)
	landed = false
	burst(goal, 60)
	world.thump(16)
	var side := signf(MIDDLE - goal) if absf(MIDDLE - goal) > 130.0 else signf(goal - world.pos.x)
	# High enough to clear the hole, however deep she was.
	var up := maxf(body[0].y - top_of(goal + side * 60.0), 0.0) + 42.0
	vel = Vector2((side if side != 0.0 else 1.0) * 75.0, -sqrt(2.0 * FALL * up))

func flop(dt: float) -> void:
	vel.y += FALL * dt
	body[0] += vel * dt
	body[0].x = clampf(body[0].x, LEFT, RIGHT)
	if vel.y > 0.0 and body[0].y > top_of(body[0].x) - 6.0:
		body[0].y = top_of(body[0].x) - 6.0
		burst(body[0].x, 30)
		# Landing on her back cracks her shell, and brings down more of the ceiling:
		# catch some of it and hit her now for more.
		drop_spikes(2)
		world.drop_piece(body[0])
		crack(1)
		shed()
		safe = 0.3
		enter(STUN if hits > 0 else DYING)

# --- Water ---
func is_boggy(x: float) -> bool:
	var top := int(top_of(x))
	var wet := 0
	for y in range(maxi(top - 6, 0), mini(top + 9, world.H)):
		for at in range(int(x) - 11, int(x) + 12):
			wet += int(world.cells[y * world.W + at] in [world.WET, world.WATER])
	return wet >= BOG_CELLS

# Thrashing about dries the patch, so it only holds her once.
func dry_out(x: float) -> void:
	for y in range(int(top_of(x)) - 6, mini(int(top_of(x)) + 26, world.H)):
		for at in range(int(x) - 18, int(x) + 19):
			if world.cells[y * world.W + at] == world.WET:
				world.cells[y * world.W + at] = world.SAND

func fill_springs() -> void:
	if world.ticks % 4 == 0:
		for spring: Vector2i in world.here.get("springs", []):
			if world.cells[spring.y * world.W + spring.x] == world.EMPTY:
				world.cells[ceiling(spring.x) * world.W + spring.x] = world.WATER   # drips off the ceiling

func awake() -> bool:
	return state not in [SLEEP, GONE]

# --- Getting hurt ---
func showing(k: int) -> bool:
	if state == RIFT:
		return rift.out(k)
	return (k == 0 and state == PIT) or world.material(body[k]) in [world.EMPTY, world.WATER]

func thick(k: int) -> float:
	var from_tail := body.size() - 1 - k
	return 9.0 if k == 0 else minf(7.0, 2.8 + from_tail * 0.5)

func meet_catches() -> void:
	if safe > 0.0:
		return
	for bird: Bird in world.here.birds.duplicate():
		if bird.state != Bird.SHOT:
			continue
		for k in body.size():
			if showing(k) and body[k].distance_to(bird.pos) < thick(k) + Bird.SIZE + 1.0:
				world.here.birds.erase(bird)
				for f in 12:
					world.feathers.append({"at": bird.pos, "vel": Vector2.from_angle(randf() * TAU) * randf_range(20, 90),
						"time": randf_range(0.4, 1.0), "color": bird.bits[0 if f % 3 else 1]})
				hurt(STUN_HURTS if state == STUN else 1, bird.vel.normalized())
				return

# How far this spot is from the part of her you can see.
func near(at: Vector2) -> float:
	var least := INF
	if state in [SLEEP, INTRO, DYING, GONE, BREAK]:
		return least
	for k in body.size():
		if showing(k):
			least = minf(least, maxf(body[k].distance_to(at) - thick(k), 0.0))
	return least

# Her shell opens when she's knocked out, thrown on her back, stuck in mud, or worn out from spitting.
func soft() -> bool:
	return state in [STUN, FLOP] or (state == REST and (bogged or not spitting))

# Everything you had in your pocket, right in the shell. Most of the time that does nothing.
func blasted_by(way: Vector2, at: Vector2, total: int) -> void:
	if safe > 0.0 or state in [DYING, GONE]:
		return
	if state == COIL and world.ramming:
		# You, at full speed. Nothing else gets her off there.
		world.knot_known = true
		trial.lose_coat()
		goal = clampf(body[0].x, LEFT, RIGHT)
		pull_out()
		return
	if state == COIL and trial.there:
		trial.chip(at, 16.0)
		return
	if soft() and total >= BLAST_LEAST:
		hurt(STUN_HURTS if state in [STUN, FLOP] else 1, way)
		return
	ring_out(at, way)

# Sparks, where something just bounced off her shell.
func ring_out(at: Vector2, way: Vector2) -> void:
	clang = 0.25
	clangs += 1
	var spot := body[0]
	for k in body.size():
		if showing(k) and body[k].distance_to(at) < spot.distance_to(at):
			spot = body[k]
	for k in 26:
		world.feathers.append({"at": spot, "vel": (-way).rotated(randf_range(-1.1, 1.1)) * randf_range(70, 230),
			"time": randf_range(0.12, 0.4), "color": Color("fff2c8") if k % 3 else Color("ffb866")})

func crack(much: int) -> void:
	hits = maxi(hits - much, 0)
	while not dens.is_empty() and hits <= dens[0]:
		dens.remove_at(0)
		denning = true
	if hits <= HALF and hits > 0 and not broken:
		breaking = true
		denning = false
		dens.clear()
	flash = 0.35
	safe = 1.3
	world.thump(16)

func shed() -> void:
	while body.size() > pieces():
		shatter(body[body.size() - 1], thick(body.size() - 1))
		body.remove_at(body.size() - 1)
	# Something lives under her shell.
	for k in 3:
		if brood.size() < 9:
			brood.append({"at": body[randi() % 4] + Vector2(randf_range(-4, 4), 0), "vel": Vector2(randf_range(-80, 80), randf_range(-90, -20)),
				"time": randf_range(1.6, 2.6), "way": -1.0 if randf() < 0.5 else 1.0})

# They fall out, run for it and dig themselves in. They never hurt you.
func run_brood(dt: float) -> void:
	for k in range(brood.size() - 1, -1, -1):
		var one := brood[k]
		one.time -= dt
		var floor_at := top_of(one.at.x) - 1.0
		if one.at.y < floor_at - 1.0:
			one.vel.y += FALL * dt
			one.at += one.vel * dt
		else:
			one.at.x = clampf(one.at.x + one.way * 75.0 * dt, 6.0, world.W - 7.0)
			one.at.y = floor_at + maxf(0.5 - one.time, 0.0) * 14.0
		if one.time <= 0.0:
			brood.remove_at(k)

func hurt(much: int, way: Vector2) -> void:
	if soft():
		world.drop_piece(body[0])
	rift.close()
	bogged = false
	spitting = false
	crack(much)
	shed()
	for k in 3:
		shatter(body[k], 5.0)
	if hits == 0:
		vel = way * 40.0 + Vector2(0, -90)
		enter(DYING)
		return
	# She's flung back and dives.
	vel = Vector2(way.x * 70.0, -110.0)
	leaps = 0
	landed = false
	enter(LEAP)
	leaps = -1

# The stream from a placed portal, on her head or neck.
func feel_stream() -> void:
	if state == STUN or no_stun > 0.0:
		return
	for g in world.fly_pos.size():
		if world.fly_dir[g] == Vector2.ZERO or world.fly_vel[g].length() < 60.0:
			continue
		for k in 6:
			if showing(k) and world.fly_pos[g].distance_to(body[k]) < thick(k) + 1.0:
				blasted += 1.0
				world.fly_vel[g] = world.fly_vel[g].bounce((world.fly_pos[g] - body[k]).normalized()) * 0.3
				break
	if blasted > STUN_GRAINS:
		rift.close()
		knock_out()

func knock_out() -> void:
	blasted = 0.0
	spitting = false
	vel = Vector2.ZERO
	enter(STUN)
	world.thump(12)

func touch_player() -> void:
	var box := Rect2(world.pos, Vector2(world.PW, world.PH))
	for k in body.size() if state in [SWEEP, COIL] else mini(body.size(), DEADLY):
		var near := body[k].clamp(box.position, box.end)
		if showing(k) and near.distance_to(body[k]) < thick(k) + (2.0 if state == PIT and k == 0 else -2.5):
			world.die(Vector2(box.get_center().x - body[k].x, 0))
			return

func fall_apart(dt: float) -> void:
	vel.y = minf(vel.y + 200.0 * dt, 60.0)
	if time < 1.4:
		# One last thrash.
		body[0] += vel * dt + Vector2(sin(time * 40.0) * 2.0, 0)
		if body[0].y > top_of(body[0].x) - 8.0:
			body[0].y = top_of(body[0].x) - 8.0
		flash = 0.1 if int(time * 20.0) % 4 == 0 else flash
		return
	lie_there(0.0)
	if world.ticks % 5 != 0:
		return
	var last := body.size() - 1
	shatter(body[last], thick(last) + 2.0)
	world.thump(5)
	if last > 0:
		body.remove_at(last)
		return
	world.thump(18)
	enter(GONE)
	mask_at = Vector2(clampf(body[0].x + 13.0, 60.0, 460.0), 0)
	beaten = true
	world.save.due = true
	# Always over the sand, never inside the stone at the sides.
	var at_x := clampi(int(body[0].x) - 3, 52, 460)
	var spot := Vector2i(at_x, int(minf(body[0].y, top_of(at_x + 3)) - 12.0))
	world.gem = Rect2i(spot, Vector2i(6, 6))
	world.here.gem = world.gem
	# The way back opens.
	world.fill(DOOR.position.x, DOOR.position.y, DOOR.size.x, DOOR.size.y, world.EMPTY)
	world.here.veils.append(Rect2i(0, DOOR.position.y, 1, DOOR.size.y))
	open_way_on()

# You beat her in an earlier game: no fight, and her gem is waiting on the sand.
const LEFT_GEM := Rect2i(257, 120, 6, 6)
func stay_beaten() -> void:
	beaten = true
	open_way_on()
	bait = false
	mask_at = Vector2(MIDDLE + 16.0, 0)
	enter(GONE)

# The wall she was guarding comes down.
const WAY_ON := Rect2i(516, 106, 3, 22)
func open_way_on() -> void:
	world.fill(WAY_ON.position.x, WAY_ON.position.y, WAY_ON.size.x, WAY_ON.size.y, world.EMPTY)
	world.here.veils.append(Rect2i(519, WAY_ON.position.y, 1, WAY_ON.size.y))

func drop_gem() -> void:
	if not world.gem.has_area():
		return   # you have it
	var below := Vector2(world.gem.position) + Vector2(3, 6)
	if world.ticks % 2 == 0 and world.material(below) == world.EMPTY:
		world.gem.position.y += 1
	elif world.is_grain(world.material(below - Vector2(0, 1))):
		world.gem.position.y -= 1   # sand fell on it: it stays on top
	world.here.gem = world.gem

# --- Sand and dust ---
func top_of(x: float) -> float:
	var at := clampi(int(x), 4, world.W - 5)
	for y in range(82, world.H - 1):   # from below the hanging basin
		if world.cells[y * world.W + at] in [world.SAND, world.WET, world.STONE]:
			return y
	return world.H - 8

func puff(at: Vector2, way: Vector2, lasts: float) -> void:
	if world.feathers.size() < 160:
		world.feathers.append({"at": at, "vel": way, "time": lasts, "color": Color("e3b66c").darkened(randf() * 0.35)})

func rumble(x: float) -> void:
	for k in 3:
		var at := x + randf_range(-11, 11)
		puff(Vector2(at, top_of(at) - 1.0), Vector2(randf_range(-20, 20), randf_range(-110, -30) * minf(0.4 + time, 1.0)), randf_range(0.25, 0.55))

# Real sand gets thrown up where she breaks through.
func burst(x: float, grains: int) -> void:
	for k in grains:
		var at := clampi(int(x + randf_range(-12, 12)), 5, world.W - 6)
		var y := int(top_of(at))
		var i: int = y * world.W + at
		if not world.is_grain(world.cells[i]) or world.cells[i - world.W] != world.EMPTY:
			continue
		world.fly_kind.append(world.cells[i])
		world.fly_dir.append(Vector2.ZERO)
		world.fly_pos.append(Vector2(at + 0.5, y - 0.5))
		world.fly_vel.append(Vector2((at - x) * randf_range(2.0, 7.0), randf_range(-170, -60)))
		world.cells[i] = world.EMPTY

func shatter(at: Vector2, size: float) -> void:
	for k in int(size * 2.0):
		world.feathers.append({"at": at + Vector2.from_angle(randf() * TAU) * randf() * size,
			"vel": Vector2.from_angle(randf() * TAU) * randf_range(30, 130) + Vector2(0, -40),
			"time": randf_range(0.5, 1.3), "color": [SHELL[1], SHELL[3], SHELL[4], BONE[3]][k % 4]})

# Anything you shoot at her shell just sparks off it. You need something harder.
func glance_off() -> void:
	for g in range(world.ticks % 4, world.fly_pos.size(), 4):
		if world.fly_vel[g].length() < 90.0 or world.feathers.size() > 160:
			continue
		for k in body.size():
			if showing(k) and body[k].distance_to(world.fly_pos[g]) < thick(k) + 2.0:
				world.feathers.append({"at": world.fly_pos[g], "vel": (world.fly_pos[g] - body[k]).normalized() * randf_range(60, 130),
					"time": randf_range(0.1, 0.25), "color": Color("fff2c8")})
				break

# --- Clues, drawn over the sand, so you can tell what she's up to without words ---
func draw_clues(pen: Node2D) -> void:
	rift.draw(pen)
	trial.draw(pen)
	if state == DEN:
		# Light seeps to her through the sand, faster and brighter until she's healed.
		var done := clampf(time / DEN_TIME, 0.0, 1.0)
		# It runs down from the top of the sand, so it also shows where to dig.
		var top := top_of(goal)
		for k in 34:
			var t := fposmod(life * (0.3 + 0.5 * done) + k * 0.381, 1.0)
			var wide := (float((k * 37) % 61) - 30.0) * (1.0 - t * 0.85)
			var at := Vector2(body[0].x + wide + sin(life * 3.0 + k) * 2.0, lerpf(top + 2.0, body[0].y, t))
			var bright := minf(t * 6.0, 1.0) * (0.55 + 0.45 * done)
			pen.draw_line(at - Vector2(0, 5), at, Color(HEALING, bright * 0.35), 1.0)
			pen.draw_rect(Rect2(at.floor(), Vector2.ONE * (2.0 if k % 2 == 0 else 1.0)), Color(HEALING, bright))
		var beat := pow(maxf(sin(life * (4.0 + 5.0 * done)), 0.0), 3.0)
		for ring in 3:
			pen.draw_circle(body[0].floor(), 6.0 + ring * 5.0 + beat * 3.0, Color(GLOW, (0.16 + 0.2 * beat) * (0.6 + 0.4 * done)))
	elif state == PIT and time > 0.3:
		# Air rushing down her throat.
		var mouth := body[0] + Vector2(0, -9)
		for k in 24:
			var t := fposmod(life * 1.5 + k * 0.273, 1.0)
			var side := -1.0 if k % 2 == 0 else 1.0
			var from := mouth + Vector2(side * (6.0 + (k * 7) % 30) * (1.0 - t) * 1.4, -62.0 * (1.0 - t))
			pen.draw_line(from, from + (mouth - from).limit_length(5.0), Color("ffe6b4", 0.9 * sin(t * PI)), 1.0)

# --- Looks. She's drawn behind the sand, so it hides whatever is under it. ---
func bait_at() -> Vector2:
	return Vector2(MIDDLE, top_of(MIDDLE) - 11.0 - risen() + sin(world.ticks * 0.06))

func draw(pen: Node2D, lights: Array[Dictionary]) -> void:
	draw_hanging(pen)
	draw_brood(pen)
	if state in [SLEEP, INTRO]:
		# Only the face, looking out of the sand.
		var spot := Vector2(MIDDLE, top_of(MIDDLE) + 4.0 - risen())
		if state == INTRO:
			for k in range(6, 0, -1):
				draw_piece(pen, spot + Vector2(sin(life * 3.0 + k) * 1.5, k * SPACING), Vector2.UP, k, brightness(spot, lights))
			draw_fingers(pen, MIDDLE, clampf(time - 0.5, 0.0, 1.0) * clampf((HELLO - 0.3 - time) * 4.0, 0.0, 1.0))
		draw_face(pen, spot, brightness(spot, lights))
	elif state == GONE and mask_at.x > 0.0:
		# All that's left of her: an empty mask.
		var spot := Vector2(mask_at.x, top_of(mask_at.x) - 2.0)
		draw_mask(pen, spot, 1.25, 0.0, brightness(spot, lights))
	if bait:
		var at := bait_at().floor()
		pen.draw_rect(Rect2(at - Vector2(3, 3), Vector2(6, 6)), GEM_COLOR)
		pen.draw_rect(Rect2(at - Vector2(2, 2), Vector2(2, 2)), Color.WHITE)
	if state in [SLEEP, INTRO, GONE]:
		return
	if state == WARN:
		draw_fingers(pen, goal, clampf(time / 0.45, 0.0, 1.0))
	for k in range(body.size() - 1, -1, -1):
		var at := body[k]
		if state == COIL and trial.shiver > 0.0:
			at += Vector2(randf_range(-1.6, 1.6), randf_range(-1.6, 1.6)) * trial.shiver
		if state == RIFT and not rift.out(k):
			continue
		if at.y > world.H + 14.0 or at.x < -14.0 or at.x > world.W + 14.0:
			continue
		var shine := brightness(at, lights)
		if bogged:
			shine *= Color(0.62, 0.5, 0.44)
		if regrown > 0.0:
			# The light runs from her head to the pieces she's just grown back.
			var wave := (1.0 - regrown / REGROW_TIME) * (body.size() + 3.0)
			shine += Color(2.6, 2.0, 0.9) * maxf(1.0 - absf(wave - k) / 2.5, 0.0)
		if state == COIL:
			# Where the healing has reached, she's gold. All gold, and you're too late.
			if trial.there and k >= body.size() * (1.0 - trial.done()):
				shine = shine.lerp(Color(2.2, 1.7, 0.8), 0.75)
		if flash > 0.0 and int(flash * 30.0) % 2 == 0:
			shine = Color(6, 6, 6)
		shine.a = 1.0
		if k == 0:
			draw_face(pen, at, shine)
		else:
			if clang > 0.0:
				shine += Color(0.9, 0.85, 0.7) * clang * 4.0   # hard, like metal
			draw_piece(pen, at, body[k - 1] - at, k, shine)
			if state == COIL:
				trial.draw_coat(pen, at, k, brightness(at, lights))
	if soft() and safe <= 0.0:
		# The plates stand open, and you can see how warm she is in there: a wave of light
		# running down the seams.
		for k in range(1, body.size()):
			if not showing(k):
				continue
			var beat := 0.5 + 0.5 * sin(life * 9.0 - k * 0.8)
			var across := (body[k - 1] - body[k]).normalized().orthogonal()
			var wide := int(thick(k) * 0.65)
			for n in range(-wide, wide + 1):
				var bow := (body[k] - body[k - 1]).normalized() * (1.0 - absf(float(n)) / (wide + 1.0)) * 1.5
				var heat := beat * (1.0 - 0.5 * absf(float(n)) / (wide + 1.0))
				pen.draw_rect(Rect2((body[k] + across * n + bow).floor(), Vector2(1, 2 if absi(n) < wide - 1 else 1)), Color(GLOW.lerp(Color("fff4b8"), 0.35 + 0.65 * heat), 0.65 + 0.35 * heat))
	if state == REST and spitting:
		# Fire gathers in her throat before each one.
		var full := clampf(1.0 - next_seed / WIND_UP, 0.0, 1.0)
		for ring in 3:
			pen.draw_circle(body[0].floor(), 1.0 + (2.0 + ring * 2.5) * full, Color(GLOW.lerp(Color("fff0a0"), full), 0.3 * full))
	if state == PIT:
		# A glow in her throat that swells as she chokes.
		var full := clampf(choke / CHOKE_GRAINS, 0.0, 1.0)
		for ring in 3:
			pen.draw_circle((body[0] + Vector2(0, -3)).floor(), 3.0 + ring * 2.5 + full * 5.0, Color(GLOW.lerp(Color("fff0a0"), full), 0.25 + 0.2 * full))

# How far the face has come up out of the sand to look at you, before the fight.
func risen() -> float:
	if state != INTRO:
		return 0.0
	return 24.0 * smoothstep(0.7, 1.5, time) * (1.0 - smoothstep(HELLO - 0.75, HELLO - 0.5, time))

# Her neck moves like an insect's: still, then all at once.
func turn_face(dt: float) -> void:
	next_twitch -= dt
	var quick := 0.12
	match state:
		SLEEP:
			tilt = 0.5
			tilt_to = 0.5
		INTRO:
			tilt_to = 0.5 if time < 0.7 else -0.15 if time < 1.75 else 1.1
			quick = 0.07 if time < 1.7 else 0.4
		REST:
			if next_twitch <= 0.0:
				next_twitch = randf_range(0.35, 1.3)
				tilt_to = [0.0, -0.35, 0.35, 0.9, -0.9].pick_random()
			if spitting:
				tilt_to = clampf(tilt_to, -0.3, 0.3)
			quick = 0.4
		LEAP, FLOP, RIFT:
			# Forehead first on the way up, mouth first on the way down.
			tilt_to = vel.normalized().x * (1.0 if vel.y < 0.0 else -1.0)
			if state == FLOP:
				tilt_to += PI
		PROWL:
			# Upside down up there, until she has found you.
			tilt_to = 0.0 if hang >= 0.0 else PI
			quick = 0.16
		SWEEP:
			tilt_to = trial.way * 0.5 + sin(life * 6.0) * 0.2
		COIL:
			tilt_to = trial.angle + PI if trial.there else 0.0   # forehead outward
			quick = 1.0 if trial.there else 0.12
		BREAK:
			tilt_to = 0.0 if time < 0.9 else sin(life * 40.0) * 0.35
			quick = 0.4
		STUN, DYING:
			tilt_to = 1.4 + sin(life * 30.0) * 0.08
		_:
			tilt_to = 0.0
	tilt = lerpf(tilt, tilt_to, quick)

func brightness(at: Vector2, lights: Array[Dictionary]) -> Color:
	var sum := Color(0.92, 0.88, 0.86)
	for light in lights:
		var near := maxf(1.0 - at.distance_to(light.at) / (light.radius * 1.3), 0.0)
		sum += Color(light.color, 1.0) * near * float(light.strength) * 0.35
	return Color(sum.r, sum.g, sum.b, 1.0)

# Leg tips feeling their way out of the sand, like fingers around an edge.
func draw_fingers(pen: Node2D, x: float, out: float) -> void:
	if out <= 0.0:
		return
	var wide := 2.0 if pitting or sweeping else 1.0
	for k in 8:
		var way := -1.0 if k % 2 == 0 else 1.0
		var foot := x + way * (4.0 + k * 1.9) * wide
		var high := (13.0 - k * 0.8) * clampf(out * 1.8 - k * 0.1, 0.0, 1.0)
		var root := Vector2(foot, top_of(foot) + 3.0)
		var knee := root + Vector2(way * 2.0 + sin(life * 11.0 + k * 1.7) * 1.2, -high)
		var tip := knee + Vector2(way * high * 0.55, high * (0.35 + 0.25 * sin(life * 9.0 + k)))
		pen.draw_line(root, knee, EDGE, 3.0)
		pen.draw_line(root, knee, LEG[1], 1.0)
		pen.draw_line(knee, tip, LEG[2], 1.0)

func draw_brood(pen: Node2D) -> void:
	for one in brood:
		for k in 5:
			var at: Vector2 = one.at + Vector2(-one.way * k * 1.6, sin(life * 26.0 - k * 1.3) * 0.9)
			pen.draw_rect(Rect2(at.floor(), Vector2(2, 2) if k == 0 else Vector2(2, 1)), PALE[1 if k % 2 == 0 else 0])

func draw_piece(pen: Node2D, at: Vector2, ahead: Vector2, k: int, shine: Color) -> void:
	var angle := ahead.angle()
	draw_legs(pen, at.floor(), angle, k, shine)
	pen.draw_texture(bake(int(roundf(thick(k))), angle), at.floor() - Vector2(15, 15), shine)

func draw_legs(pen: Node2D, at: Vector2, angle: float, k: int, shine: Color) -> void:
	var forward := Vector2.from_angle(angle)
	var limp := state in [STUN, FLOP, DYING]
	var last := k == body.size() - 1
	# They ripple from tail to head, two by two.
	var wave := sin(life * (26.0 if state in [PROWL, SWEEP] else 13.0) - k * 0.9)
	var long := 1.0 if k > 2 else 0.75
	for side: float in [-1.0, 1.0]:
		var out := forward.orthogonal() * side
		var hip := at + out * (thick(k) - 1.5)
		var knee := hip + out * 5.0 * long + forward * (wave * side * 2.5 + 1.5)
		var foot := knee + out * 5.0 * long + forward * (wave * side * 3.5 - 3.5) + Vector2(0, 1.5)
		if limp:
			# Curled up, and still twitching.
			var twitch := 1.5 * maxf(sin(life * 23.0 + k * 2.3 + side) - 0.6, 0.0)
			knee = hip + out * 5.0 + Vector2(0, -3.0 - twitch)
			foot = hip + out * 1.5 + Vector2(0, -8.0 + twitch * 2.0)
		if last:
			# The last two trail behind her.
			knee = at + out * 4.0 - forward * 7.0
			foot = knee - forward * 9.0 + out * (2.0 + wave)
		pen.draw_line(hip, knee, EDGE, 3.0)
		pen.draw_line(hip, knee, LEG[0] * shine, 2.0)
		pen.draw_line(knee, foot, LEG[1] * shine, 1.0)
		pen.draw_rect(Rect2(foot.floor(), Vector2.ONE), LEG[2] * shine)

# --- The face ---
func seen_eyes() -> bool:
	return not (state in [SLEEP, GONE] or state == INTRO and time < 0.35)

func draw_face(pen: Node2D, at: Vector2, shine: Color) -> void:
	at = at.floor()
	# Long feelers, tasting the air.
	for side: float in [-1.0, 1.0]:
		if state == SLEEP:
			break
		var from := at + Vector2(side * 4.0, -7.0).rotated(tilt)
		var way := Vector2(side * 0.7, -1.0).rotated(tilt).normalized()
		for n in 15:
			way = way.rotated(side * 0.11 + sin(life * 3.1 + n * 0.45 + side * 2.0) * 0.09)
			var next := from + way * 2.6
			pen.draw_line(from, next, LEG[1 if n < 8 else 0] * shine, 1.0)
			from = next
	# The real head, behind the mask, with too many eyes round the edge.
	pen.draw_circle(at, 11.0, EDGE)
	pen.draw_circle(at, 10.0, SHELL[1] * shine)
	pen.draw_arc(at, 9.0, -1.4, 0.2, 8, SHELL[3] * shine, 1.0)
	if seen_eyes() and state != INTRO:
		for k in 8:
			if sin(life * 1.7 + k * 2.4) < -0.75 or state in [STUN, DYING] and k % 3 > 0:
				continue   # they don't all blink at once
			var spot := Vector2.from_angle(-PI / 2.0 + (k - 3.5) * 0.52).rotated(tilt) * 9.5
			pen.draw_rect(Rect2((at + spot).floor(), Vector2.ONE), EYE)
	var gape := jaws * 4.0 if state != INTRO else 0.0
	if gape > 0.8:
		# The mask opens like a door. Teeth behind it, and a throat.
		pen.draw_set_transform(at, tilt)
		pen.draw_rect(Rect2(-gape - 1.0, -9, gape * 2.0 + 2.0, 18), Color("30070c"))
		pen.draw_rect(Rect2(-gape * 0.4, -6, gape * 0.8, 12), GLOW.darkened(0.45))
		for n in 6:
			for side: float in [-1.0, 1.0]:
				var root := Vector2(side * (gape + 1.0), -8.0 + n * 3.0)
				pen.draw_line(root, root + Vector2(-side * minf(gape, 3.5), 1.0), BONE[4], 1.0)
		pen.draw_set_transform(Vector2.ZERO)
	draw_mask(pen, at, tilt, gape, shine)
	# Two hooked fangs, folded under the chin like hands.
	if state in [SLEEP, INTRO]:
		return
	for side: float in [-1.0, 1.0]:
		var root := at + Vector2(side * 9.0, 4.0).rotated(tilt)
		var bend := at + Vector2(side * (11.0 + jaws * 4.0), 11.0).rotated(tilt)
		var tip := at + Vector2(side * (2.0 + jaws * 6.0), 16.0).rotated(tilt)
		pen.draw_line(root, bend, EDGE, 5.0)
		pen.draw_line(bend, tip, EDGE, 4.0)
		pen.draw_line(root, bend, SHELL[2] * shine, 3.0)
		pen.draw_line(bend, tip, SHELL[3] * shine, 2.0)
		pen.draw_rect(Rect2(tip.floor(), Vector2.ONE), SHELL[4] * shine)

func draw_mask(pen: Node2D, at: Vector2, turned: float, gape: float, shine: Color) -> void:
	var worn := 4 if state == GONE or broken else ceili((HITS - hits) * 4.0 / HITS)
	for side: int in [-1, 1]:
		pen.draw_set_transform(at + Vector2(side * gape, 0).rotated(turned), turned + side * gape * 0.045)
		pen.draw_texture(bake_mask(side, worn), Vector2(-12, -14), shine)
		if seen_eyes():
			# A pinprick of light deep in each eye, always on you.
			var to: Vector2 = (world.mouth() - at).rotated(-turned).normalized() * 1.4
			if state in [STUN, DYING]:
				to = Vector2.from_angle(life * 9.0 * side) * 1.4
			var pupil := (Vector2(side * 3.6 - 0.5, -1.5) + to).round()
			pen.draw_rect(Rect2(pupil, Vector2(1, 2) if state == REST else Vector2.ONE), world.IN_COLOR.lightened(0.45) if broken else EYE if state != LEAP else Color("fff0a0"))
	pen.draw_set_transform(Vector2.ZERO)

const CRACKS: Array = [   # shows from this much damage, then the points it runs through
	[1, Vector2(8, -5), Vector2(5, -6), Vector2(3, -9), Vector2(1, -10)],
	[1, Vector2(5, 2), Vector2(4, 5), Vector2(6, 8)],
	[2, Vector2(-1, -7), Vector2(-3, -5), Vector2(-3, -9), Vector2(-5, -11)],
	[3, Vector2(-1, 10), Vector2(-3, 7), Vector2(-3, 4), Vector2(-6, 3)],
]
# Half a face, calm and blank. The more she's hurt, the more of it is gone,
# and there are eyes underneath.
func bake_mask(side: int, worn: int) -> ImageTexture:
	var key := "mask %d %d" % [side, worn]
	if pictures.has(key):
		return pictures[key]
	var img := Image.create(25, 29, false, Image.FORMAT_RGBA8)
	for py in 29:
		for px in 25:
			var x := px - 12
			var y := py - 14
			if x * side < 0 or (x == 0 and side < 0):
				continue
			var up := y / 12.5
			if absf(up) >= 1.0:
				continue
			# Wide forehead, narrow chin.
			var wide := 8.6 * sqrt(1.0 - up * up) * (1.0 - 0.28 * maxf(up, 0.0))
			var far := absf(x) / wide if wide > 0.0 else 2.0
			if far > 1.0:
				continue
			if absf(x) > wide - 1.0 or absf(y) > 11:
				img.set_pixel(px, py, BONE[0])
				continue
			# What's missing.
			var gone := false
			if side > 0:
				gone = worn >= 2 and x + y * 0.6 < -1.5 and y < -4 and x > 1 + (y & 1) and x - y > 10 + (y & 1) or worn >= 4 and y > 3 and x > 2 + (y & 1)
			else:
				gone = worn >= 3 and -x - y > 9 - (y & 1) and y < -3 and y > -11
			if gone:
				var eye := posmod(x * 2 + y * 3, 7) == 0
				img.set_pixel(px, py, EYE if eye and state != GONE else SHELL[0])
				continue
			# Hollow eyes, sagging at the outside, and a small mouth that never closed.
			var eye_at := Vector2((absf(x) - 3.7) / 2.3, (y + 1.2 - (absf(x) - 3.7) * 0.35) / 3.1).length()
			if eye_at < 1.0:
				img.set_pixel(px, py, EDGE)
				continue
			if Vector2(x / 1.9, (y - 7.0) / 1.5).length() < 1.0:
				img.set_pixel(px, py, EDGE)
				continue
			# Old paint: a line down the forehead, and one under each eye, like tears.
			if absf(x) < 1 and y < -3 and y > -11 or absf(x) == 4 and y > 2 and y < 8:
				img.set_pixel(px, py, CLOTH)
				continue
			var light := x / 8.6 * 0.4 - up * 0.55 + (1.0 - far) * 0.35
			var tone := 4 if light > 0.62 else 3 if light > 0.1 else 2 if light > -0.3 else 1
			if eye_at < 1.35 or absf(x) <= 1 and y > 3 and y < 5:
				tone = maxi(tone - 1, 1)   # sunken round the eyes
			var cracked := false
			for crack: Array in CRACKS:
				if worn >= crack[0]:
					for n in range(1, crack.size() - 1):
						var spot := Vector2(x, y)
						if Geometry2D.get_closest_point_to_segment(spot, crack[n], crack[n + 1]).distance_to(spot) < 0.55:
							cracked = true
			if cracked:
				img.set_pixel(px, py, EDGE)
				continue
			img.set_pixel(px, py, BONE[tone])
	pictures[key] = ImageTexture.create_from_image(img)
	return pictures[key]

# One plate of her back, turned and shaded pixel by pixel, and kept for next time.
func bake(size: int, angle: float) -> ImageTexture:
	var turn_by := posmod(roundi(angle / TAU * TURNS), TURNS)
	var key := "plate %d %d" % [size, turn_by]
	if pictures.has(key):
		return pictures[key]
	var img := Image.create(31, 31, false, Image.FORMAT_RGBA8)
	var spin := -turn_by * TAU / TURNS
	var long := maxf(size * 0.72, 3.4)
	for y in 31:
		for x in 31:
			var own := Vector2(x - 15, y - 15).rotated(spin)   # x is forward, y is sideways
			var spot := Vector2(own.x / long, own.y / size)
			var far := spot.length()
			if far > 1.0 + 1.0 / size:
				continue
			if far > 1.0 or own.x < -long * 0.55:
				img.set_pixel(x, y, EDGE)
				continue
			# Wet and hard, lit from the upper right.
			var out := Vector2(spot.x * 0.6, spot.y).rotated(-spin)
			var light := out.dot(Vector2(0.55, -0.83)) * 0.9 + 0.3 * (1.0 - far)
			var tone := 0 if light < -0.35 else 1 if light < 0.12 else 2 if light < 0.5 else 3
			if light > 0.5 and light < 0.64 and absf(own.x) < 1.2:
				tone = 4
			if absf(own.y) < 0.7:
				tone = maxi(tone - 1, 0)   # a seam down her back
			img.set_pixel(x, y, SHELL[tone])
	pictures[key] = ImageTexture.create_from_image(img)
	return pictures[key]
