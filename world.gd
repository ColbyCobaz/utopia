extends Node2D

const Ending := preload("res://ending.gd")
const Atlas := preload("res://atlas.gd")
const Map := preload("res://map.gd")
const Bird := preload("res://bird.gd")
const Death := preload("res://death.gd")
const Unlock := preload("res://unlock.gd")
const Signs := preload("res://signs.gd")
const Rings := preload("res://rings.gd")
const Intro := preload("res://intro.gd")
const PauseMenu := preload("res://pause_menu.gd")
const Fps := preload("res://fps.gd")
const Terminal := preload("res://terminal.gd")
const Title := preload("res://title.gd")
const Scenery := preload("res://scenery.gd")
const Hero := preload("res://hero.gd")
const Passing := preload("res://passing.gd")
const Swallow := preload("res://swallow.gd")
const Ride := preload("res://ride.gd")
const Controls := preload("res://controls.gd")
const Portals := preload("res://portals.gd")
const Pocket := preload("res://pocket.gd")
const Follow := preload("res://camera.gd")
const Save := preload("res://save.gd")
const Look := preload("res://look.gd")
const Ears := preload("res://ears.gd")

const SCREEN := Vector2i(320, 180)   # how much of a room you see at once
var W := SCREEN.x                    # how big this room is
var H := SCREEN.y
const PW := 8
const PH := 14
# What things are made of. native/sand.c has the same list. BIRD is only ever carried.
# ROCK is stone soft enough to blast; AETHER is the mages' magic, which falls up.
enum { EMPTY, STONE, SAND, WATER, WET, BIRD, GLASS, ROCK, WOOD, OIL, FIRE, LAVA, AETHER, STEAM, VINE, MELT, OBSIDIAN, KINDS }
const LOOSE: Array[int] = [SAND, WET, WATER, OIL, LAVA, MELT, FIRE, STEAM, AETHER]   # what the portals can carry
const FLYING := {SAND: Color("ffc95e"), WET: Color("d99a63"), WATER: Color("86dcf0"), OIL: Color("8a6a9a"),
	FIRE: Color("ffa83c"), LAVA: Color("ff7a2c"), AETHER: Color("b8b4ff"), STEAM: Color("d8e4e8"),
	MELT: Color("ffd07a"), ROCK: Color("a07a5c")}   # in the air
const FLOATS := {AETHER: -0.45, STEAM: -0.25, FIRE: -0.12}   # how gravity pulls on these in the air (1 = normal)
const COLORS: Array[Color] = [
	Color("2a1a1f"), Color("8a5a40"), Color("e3b66c"), Color("4a9cc0"),
	Color("9a6a42"), Color("d8c9a8"), Color("a8e0d0"), Color("6e4a38"), Color("7a5236"), Color("3c2c48"),
	Color("ff9a30"), Color("e8541c"), Color("9a90ff"), Color("c0d0d4"), Color("5a8a5c"), Color("ffc060"), Color("4a4064")]

# You carry sand in a pocket dimension. The violet portal sucks it in from
# wherever you aim; the cyan portal beside you shoots it back out.
const IN_COLOR := Color("a060ff")
const OUT_COLOR := Color("50e0f0")
# Stepping through: open the violet one on bare stone and walk into it, and you come out
# of the cyan one as fast as you went in. Only in the test room for now.
const STEP_SAND := 40        # suck in more than this and you're digging, not stepping through
const STEP_SLOWEST := 120.0  # you always pop out at least this fast
const STEP_FASTEST := 300.0
const STEP_FORGETS := 900.0  # how quickly your speed is forgotten once you've hit something
const BOLT_SPEED := 24.0   # how fast the sticky portal flies out, in pixels per tick
const ZOOP_START := 6.0    # recalling it: starting speed...
const ZOOP_SPEEDUP := 4.8  # ...and how much faster it gets every tick
const EMPTY_COLOR := Color("8a8a94")  # aiming trail when your pocket is empty
const VOID_COLOR := Color("1a0830")
const EXIT_DISTANCE := 13   # how far from you the cyan portal opens
const EXIT_CLOSE := 8        # when digging in a tight spot, it can be this close
const PORTAL_TICKS := 6.0   # how long a portal takes to open or close
const HAND_REACH := 9.0     # how far your hands float out, in pixels
const HAND_SPEED := 0.4     # how quickly hands move (1 = instantly)
# Portal settings: tweak these!
const POCKET := 600          # how much you can carry...
const POCKET_GROWS := 60    # ...and how much more for every shard you find
const STIR_TIME := 0.45      # hold E this long to whirl everything in your pocket into one ball
const HANG_TIME := 1.6       # how long that holds you up in the air
const COMET_SPEED := 300.0   # how fast the ball flies
const COMET_KICK := 330.0    # how hard a full one throws you back (aim down to fly up)
const BLAST_SIZE := 0.95     # how big a hole it makes
const GULP_REACH := 36      # how far away you can suck from, in pixels
const CATCH_RADIUS := 7     # half the height of the open cyan portal
const GULP_RADIUS := 5      # size of the bite
const GULP_RATE := 12       # grains per tick
const PULL_REACH := 32.0    # the purple portal tugs on loose stuff this far away, in pixels
const PULL_POWER := 520.0   # how hard (falling is 300, so more than that lifts things)
const PULL_RATE := 4        # how much it can pick up per tick (higher = more)
const PULL_SPEED := 75.0    # it never drags anything faster than this
const PULL_SWIRL := 0.45    # how much things circle on the way in (0 = straight)
const SPIT_RATE := 6        # grains per tick
const SPIT_SPEED := 180.0
const STREAM_HALF := 2.5    # half as wide as the stream is where it leaves the portal
const GRAIN_GRAVITY := 300.0
const SPLAT_CHOICES := 24    # how many gaps it compares (more = flatter ledges)
const SPLAT_SEARCH := 400   # how hard wet sand looks for a spot where it will hold
const SPIT_LIFT := 450.0    # push you get from spitting downward in the air
const FLOW_REACH := 100     # holding both buttons: how far back the cyan portal can open
const FLOW_TILT := 0.35     # holding both buttons: how much sand arcs up behind you
const RECOIL_GROUND := 35.0 # how fast hand-held shots slide you back on the ground
const RECOIL_AIR := 120.0   # same, in the air (you run at 90)
const STREAM_PUSH := 0.5    # how hard sand from a placed portal shoves you
const BURST_POWER := 1.7     # a placed portal starts this many times faster...
const BURST_TICKS := 20     # ...then settles to normal over this long
const BURST_RECHARGE := 30  # ticks it must be off before it can burst again
const BIRD_KICK := 320.0    # how hard launching a bird by hand throws you back
const KICK_HOP := 120.0     # a sideways launch also pops you up this fast
const KICK_BRAKE := 600.0   # how fast you slow down from it, once you land or steer against it
const LAUNCH_DRAG := 150.0  # how fast you slow down after being launched
const STEP_UP := 4          # stone lips up to this tall you run right over
const STEP_HEIGHT := 6      # sand deeper than this blocks you
const WET_GULP_COST := 3    # wet sand is this many times slower to gulp
const WATER_REACH := 40     # how far water looks for a lower spot
const WATER_SPEED := 12     # how many pixels it can flow per tick
const LEVEL_RATE := 40      # how many pixels a pool can level per tick
const STREAM_WIDTH := 8     # falling water this thin is a waterfall, not part of a pool
const SOAK_PER_TICK := 6    # how fast water soaks into sand
const SOAK_DEPTH := 90      # how far it can seep through sand that's already wet
const GRAINS_PER_DROP := 3  # how many grains one drop of water can wet
const MIX_RATE := 1         # drops per tick that soak into the sand you carry
const LEDGE_MAX := 12       # how far wet sand can stick out from a wall
const CLUMP_MAX := 600       # clumps bigger than this are too heavy to slip
const SLIP_TICKS := 6       # ticks per pixel a ledge slips (higher = slower)
const SLIP_TICKS_STOOD := 2 # same, while you're standing on it
const DRAIN_RATE := 8        # how much water a gate's drain swallows per tick
const GATE_WAIT := 20        # ticks a gate stays up after the water stops
const MELT_TICKS := 20       # how long sand has to sit in a hot sunbeam to melt
const DRY_TICKS := 30        # and wet sand, to dry out
const GLASS_REACH := 14      # sand flying through the beam is pulled onto glass this close by
const COOL_TICKS := 70       # how long new glass glows
const REST := 40             # ticks without a change before a row of cells is skipped
const FALL_PACE: Array[int] = [8, 30, 60]  # after falling this far, things drop 2, 3, 4 pixels a tick
const TUMBLE := 7            # sand slides one pixel along the ground for every this many it fell...
const TUMBLE_MAX := 4        # ...up to this far
const SPLASH_FALL := 26      # things that fell further than this can splash
const SAND_SPLASH := 0.10    # how often a grain hops when it lands hard
const WATER_SPLASH := 0.30   # same, for a drop of water
const SINK := 0.45           # how fast sand and mud sink in water (1 = like air)
const BOUNCE := 0.30         # how often a shot grain bounces off what it hits
const MUD_CLIFF := 7         # how tall a wall of wet sand can stand before it slumps
const MUD_SLUMP := 0.02      # how fast it slumps (1 = at once)
const OOZE_CLIFF := 2        # the same two, for wet sand with water against it: mud
const OOZE_SLUMP := 0.05
const PATCH := 16              # how wide a patch of moving sand is woken up at once
# What the compiled sand needs to know, in the order native/sand.c lists them. Changing
# a number above works as always; only adding one here means changing sand.c too.
const RULES := [PATCH, REST, SOAK_PER_TICK, SOAK_DEPTH, GRAINS_PER_DROP, FALL_PACE[0], FALL_PACE[1], FALL_PACE[2],
	SPLASH_FALL, SAND_SPLASH, WATER_SPLASH, TUMBLE, TUMBLE_MAX, SINK,
	MUD_CLIFF, MUD_SLUMP, OOZE_CLIFF, OOZE_SLUMP,
	WATER_REACH, WATER_SPEED, STREAM_WIDTH, LEVEL_RATE,
	LEDGE_MAX, CLUMP_MAX, SLIP_TICKS, SLIP_TICKS_STOOD, SPLAT_SEARCH, SPLAT_CHOICES, PW, PH]
enum State { WIDTH, HEIGHT, FLIP, FRESH, NOW, TICKS, X, Y, FLYING, HOPS, COUNT }  # sand.c has the same list
const MOST_HOPS := 301         # grains that can jump up in one tick
const START := Vector2i(40, 150)
const GEM := Rect2i(284, 160, 6, 6)
# For testing: 1-6 pour things at the mouse, R restarts the room, C changes the camera, and
# you can teleport from the map (M) and the pause menu. Only when it's run from Godot:
# the finished game doesn't have them (unless you start it with  -- --cheats ).
var cheats := OS.is_debug_build() or "--cheats" in OS.get_cmdline_user_args()
const USE_MAP := true          # false for the old one-screen Sand Room

var TANK_MAX := POCKET
var cells := PackedByteArray()
var pen: CanvasItem = self   # what the meters and text are drawn on
var pos := START
var use_map := USE_MAP
var map   # which rooms there are; see map.gd
var camera: Follow = Follow.new(self)
var view := Vector2i.ZERO    # the corner of the room that's in the corner of the screen
var quiet := {}              # which rows of cells have stopped moving
var hops := PackedFloat32Array()   # grains that hit the ground hard this tick
var camera_key_held := false
var room := Vector2i.ZERO    # which screen you're on
var rooms := {}              # screen -> its cells, veils, doors, pickup and gem
var here := {}               # the one you're on
var save: Save
var rest := NOWHERE          # the room with the rest spot you come back to
var rest_time := 0           # ticks since it was lit, for the flare
var woken := {}               # rooms with a stone ring that you've woken (rings.gd)
var rings := Rings.new(self)
var signs := Signs.new(self)   # how things work, on the walls
var traveled_once := false
var recalled_once := false    # have you ever called the cyan portal back?
var at_rest := false         # standing at one now
var gem_taken := false
var entry := START           # where you came in, for R
var has_sticky := true       # can you leave the cyan portal on stone?
var gem := GEM
var message := ""
var message_time := 0.0
var vel := Vector2.ZERO
var rem := Vector2.ZERO
var coyote := 0.0
var jump_buffer := 0.0
var flip := false
var tank := 0          # everything you're carrying
var tank_wet := 0      # how much of that is wet
var tank_water := 0    # and how much is water; the rest is dry sand
var shoot_kind: int = SAND  # SAND, WET, WATER or BIRD; E switches
var stuff := PackedInt32Array()   # how much of everything else you carry
var stir := 0.0        # how long you've been stirring your pocket
var hang := 0.0        # how long you've been hanging in the air doing it
var comets: Array[Dictionary] = []
var flashes: Array[Dictionary] = []   # short bursts of light: at, radius, color, time
var burning := 0.0     # how long you've been standing in fire
var bugs_hit := 0
var caught: Array[Bird] = []  # the bird in your pocket; it leaves no room for anything else
var kind_before: int = SAND   # what was loaded before you caught one
var bird_shot := false        # one bird per click, and no sand right behind it
var first_catch := true
var told_ledge := false
var map_open := false         # M shows the map
var has_map := true           # once you've found it
var map_click := false        # the mouse was already down, so it isn't a new click
var hands_off := false        # clicks are for the map, until you let go
var map_key_held := false
var atlas := Atlas.new(self)  # draws it
var feathers: Array[Dictionary] = []
var shake := 0                # ticks of screen shake left
var switch_held := false
var spit_held := false
var ticks := 0
var ending: Ending = null     # set once you reach the Edge
var caught_time := 0.0
var death: Death = null       # set while you're dying and coming back
var unlock: Unlock = null     # set while you're being shown what you found
var intro: Intro = null       # set while you're waking up at the start
var pause: PauseMenu
var fps: Fps
var flying := false           # for testing: through walls, and nothing hurts
var title: Title = null       # set while the title screen is up
var stuck_once := false       # have you ever stuck the portal somewhere?
var can_charge := true        # can you whirl up your pocket and throw it all at once?
var charged_once := false
var can_step := true          # can you go in through the purple portal and out of the cyan one?
var stepped_once := false
var told_gate := false
var ramming := false          # what just burst was you, as the ball
var met_boss := false         # her entrance is shorter once you've seen it
var heat := {}                # cell -> ticks it's been cooking
var cooling := {}             # new glass -> ticks until it stops glowing
var lit := {}                 # every cell a hot sunbeam goes through -> is it past the mirror?
var main_level := {}          # where you were, while you're in the test room
var fly_kind := PackedByteArray()  # SAND, WET or WATER
var fly_dir := PackedVector2Array()  # which way a placed portal shot it (zero = your own shot)
var in_stream := false
var last_shot := -1000      # when the placed portal last fired
var burst_start := -1000
var kicked := false        # flying back from launching a bird
var was_wet := false       # in water last tick
var recoil := 0.0          # sideways kick from your own shots this tick
var fly_pos := PackedVector2Array()  # spat grains still in the air
var fly_vel := PackedVector2Array()
var pulled_kind := PackedByteArray()
var pulled := PackedVector2Array()   # grains just gulped, for drawing only
var won := false
var jump_was_held := false
var passing: Passing = null    # set while you're inside the pocket, on your way through
var swallowed: Swallow = null  # the violet portal you just left through, closing
var ride: Ride = null          # set while you're the ball yourself
var controls := Controls.new(self)   # what you're pressing, on keys or a controller
var step_ready := true      # false until you've left the violet portal again
var step_taken := 0         # grains sucked in since you opened the violet one
var step_speed := 0.0       # how fast you were going just now
var stepped := 0            # how often you've gone through (for the sound)
var in_at := Vector2.ZERO   # violet portal
var in_open := 0.0          # 0 = shut, 1 = fully open
var out_at := Vector2.ZERO  # cyan portal
var out_dir := Vector2.RIGHT
var out_open := 0.0
var catching := false       # empty cyan portal held open: birds can fly in
var pouring: int = SAND      # what came out of it last
var firing := false         # sand is coming out of the cyan portal right now
var placed := false         # the cyan portal is stuck somewhere
var placed_at := Vector2.ZERO
var placed_dir := Vector2.RIGHT
var placed_room := Vector2i.ZERO  # which screen it's on
enum { NO_BOLT, BOLT_OUT, BOLT_MISS, BOLT_BACK }
var bolt := NO_BOLT         # the sticky portal in flight
var bolt_at := Vector2.ZERO
var bolt_to := Vector2.ZERO
var bolt_facing := Vector2.RIGHT
var bolt_speed := 0.0
var bolt_trail := PackedVector2Array()
var puff_at := Vector2.ZERO  # little burst where it hits
var puff_time := 0
var puff_color := OUT_COLOR
var far_busy := 0           # ticks left to keep that screen moving while you're elsewhere
var far_kind := PackedByteArray()  # grains in the air over there
var far_dir := PackedVector2Array()
var far_pos := PackedVector2Array()
var far_vel := PackedVector2Array()
var place_held := false
var in_hand := Vector2(-4, 3)   # sucking hand, measured from the middle of your body
var out_hand := Vector2(4, 3)   # shooting hand
var in_glow := 0.0              # 0 = plain hand, 1 = fully portal-colored
var out_glow := 0.0
var scenery: Scenery
var flowing := false        # both buttons: sand goes straight through

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	SandCore.rules(PackedFloat64Array(RULES))
	stuff.resize(KINDS)
	hops.resize(MOST_HOPS * 5)
	cells.resize(W * H)
	if use_map:
		map = make_map()
	save = Save.new(self)
	var back := use_map and save.restore()
	if back:
		grow_pocket()
		come_back()
	else:
		restart_level()
	ears = Ears.new(self)
	pause = PauseMenu.new(self)
	add_child(pause)
	fps = Fps.new()
	add_child(fps)
	if cheats:
		add_child(Terminal.new(self))   # after the pause menu, so Escape closes this first
	if save.file == "":
		hold_mouse(true)
	scenery = Scenery.new(self)
	add_child(scenery)
	add_child(Portals.new(self, scenery))
	add_child(Hero.new(self, scenery))
	add_child(Pocket.new(self, scenery))
	# Meters, text and the cursor go on top of everything.
	pen = Node2D.new()
	pen.z_index = 10
	pen.draw.connect(draw_hud)
	add_child(pen)
	add_child(ears)
	if save.file != "":
		show_title(back)

# --- The title screen ---
func show_title(has_save: bool) -> void:
	hold_mouse(false)
	Title.set_full(wants_full_screen())
	if room != Map.START_ROOM:
		here.cells = cells.duplicate()
		load_room(Map.START_ROOM)
	message_time = 0.0
	pos = map.start()
	entry = pos
	vel = Vector2.ZERO
	title = Title.new(self, has_save)
	add_child(title)
	camera.cut()
	camera.update()

func wants_full_screen() -> bool:
	var saved := ConfigFile.new()
	return saved.load(Title.SETTINGS) == OK and saved.get_value("screen", "full", false) == true

func close_title() -> void:
	title.queue_free()
	title = null
	let_go()
	hold_mouse(true)

# Continue: at the last fire you lit.
func carry_on() -> void:
	close_title()
	come_back()

# New game.
func begin() -> void:
	close_title()
	restart_level()
	save.write_now()
	play_intro()

# The desert goes on by itself behind the menu.
func waiting(dt: float) -> void:
	step_sim()
	move_grains(dt)
	move_feathers(dt)
	update_creatures(dt)
	title.update()
	camera.update()
	queue_redraw()

# Whatever you're holding down right now doesn't count until you let go of it.
func let_go() -> void:
	hands_off = true
	spit_held = true
	jump_was_held = true
	jump_buffer = 0.0
	switch_held = false
	stir = 0.0
	place_held = false

# The opening scene, at the start of a new game.
func play_intro() -> void:
	stop_intro()
	if use_map and room == Map.START_ROOM and not testing():
		message_time = 0.0
		intro = Intro.new(self)
		add_child(intro)

func stop_intro() -> void:
	if intro != null:
		pos = Vector2i(map.start().x, intro.floor_y)
		vel = Vector2.ZERO
		rem = Vector2.ZERO
		intro.queue_free()
		intro = null
		camera.cut()

func make_map():
	return Map.new(self)

func set_size(size: Vector2i) -> void:
	W = size.x
	H = size.y

# Everything back to the very beginning: every screen, door and pickup.
func restart_level() -> void:
	stop_intro()
	death = null
	unlock = null
	wounded = 0.0
	untouchable = 0.0
	piece = null
	stuck_once = false
	recalled_once = false
	wall_known = false
	knot_known = false
	wall_seen = 0
	knot_seen = 0
	traveled_once = false
	woken.clear()
	charged_once = false
	stepped_once = false
	told_gate = false
	met_boss = false
	gem_taken = false
	did_suck = false
	did_shoot = false
	did_dig = false
	ending = null
	TANK_MAX = POCKET
	rest = NOWHERE
	at_rest = false
	rings.time = -1
	rings.choosing = false
	placed = false
	bolt = NO_BOLT
	puff_time = 0
	far_busy = 0
	far_kind.clear()
	far_dir.clear()
	far_pos.clear()
	far_vel.clear()
	if use_map:
		rooms.clear()
		has_sticky = false
		can_charge = false
		can_step = false
		has_map = false
		first_catch = true
		entry = map.start()
		load_room(Map.START_ROOM)
	build_room()
	save.due = true

func build_room() -> void:
	passing = null
	ride = null
	swallowed = null
	if use_map:
		rebuild_screen()
	else:
		build_sand_room()
	send_to_start()
	caught_time = 0.0
	pour_away()
	comets.clear()
	clear_grains()
	heat.clear()
	cooling.clear()
	lit.clear()
	won = false
	in_open = 0.0
	if not away():  # a portal on another screen isn't part of this one
		out_open = 0.0
		placed = false
	bolt = NO_BOLT

func pour_away() -> void:
	tank = 0
	tank_wet = 0
	tank_water = 0
	stuff.fill(0)
	stir = 0.0
	burning = 0.0
	shoot_kind = SAND
	caught.clear()

# What a ring takes. Anything alive in there goes back to where it came from.
func empty_pocket() -> void:
	for bird: Bird in caught:
		if bird.lair != null:
			bird.go_home()
	pour_away()

# You step out of another ring. Every room is as you left it, and so is your portal.
func arrive_at_ring(at: Vector2i) -> void:
	if bolt == BOLT_OUT:
		stick_portal()
	bolt = NO_BOLT
	puff_time = 0
	for g in fly_pos.size():
		land(Vector2i(fly_pos[g]), fly_kind[g])
	clear_grains()
	settle_far()
	here.cells = cells.duplicate()
	feathers.clear()
	kicked = false
	load_room(at)
	@warning_ignore("integer_division")
	pos = map.rest(at) - Vector2i(PW / 2, PH)
	vel = Vector2.ZERO
	rem = Vector2.ZERO
	entry = pos
	climb_out()
	rest = at
	rest_time = 0
	at_rest = true
	made_whole()
	piece = null
	save.due = true
	camera.cut()

# Back at the last rest spot you lit (or the very start), with the room you were in put
# back as it was. You keep everything you've opened, broken and found.
func come_back() -> void:
	if not use_map or testing():
		build_room()
		return
	# A bird in your pocket goes home, so you can always catch it again.
	for bird: Bird in caught:
		if bird.lair != null and not is_same(bird.lair, here):
			bird.go_home()
	build_room()
	settle_far()
	here.cells = cells.duplicate()
	feathers.clear()
	var back := rest if rest != NOWHERE else Map.START_ROOM
	if back != room or not rooms.has(back):
		load_room(back)
	# Beside the fire, not in front of it.
	pos = map.rest(back) - Vector2i(18, PH) if rest != NOWHERE else map.start()
	entry = pos
	climb_out()
	camera.cut()

# Birds are scared of the fire, so you're safe close to it.
const FIRE_SAFE := 28
func by_the_fire() -> bool:
	var spot: Vector2i = map.rest(room) if use_map and rest == room and is_same(here, rooms[room]) else Vector2i.ZERO
	return spot != Vector2i.ZERO and absf(mouth().x - spot.x) < FIRE_SAFE and absf(mouth().y - spot.y + 7) < 34.0

# Walking up to a ring wakes it, and that's where you come back from now on.
func update_rest() -> void:
	rest_time += 1
	var spot: Vector2i = map.rest(room)
	var near := spot != Vector2i.ZERO and not testing() \
		and Rect2i(spot - Vector2i(6, 20), Vector2i(12, 22)).intersects(Rect2i(pos, Vector2i(PW, PH)))
	if near and not at_rest:
		if rest != room:
			rest_time = 0
			for k in 12:
				feathers.append({"at": Vector2(spot) - Vector2(0, 17), "vel": Vector2(randf_range(-30, 30), randf_range(-75, -25)),
					"time": randf_range(0.4, 0.9), "color": Color("ffd070") if k % 2 else Color("ff9a40")})
		rest = room
		woken[room] = true
		save.due = true
	if near:
		if rings.can_go() and (not traveled_once or tip_time <= 0.0):
			show_tip("S", 0.4)
		made_whole()   # a rest by the fire puts you back together
		piece = null
	at_rest = near

func clear_grains() -> void:
	fly_kind.clear()
	fly_dir.clear()
	fly_pos.clear()
	fly_vel.clear()

func build_sand_room() -> void:
	cells.fill(EMPTY)
	fill(0, 0, W, 4, STONE)
	fill(0, H - 8, W, 8, STONE)
	fill(0, 0, 4, H, STONE)
	fill(W - 4, 0, 4, H, STONE)
	fill(90, 140, 60, 6, STONE)
	# The blocked tunnel, with a chute of sand feeding it from above.
	fill(170, 100, 80, 50, STONE)
	fill(236, 4, 14, 96, STONE)
	fill(190, 100, 24, 50, EMPTY)
	fill(190, 104, 24, 46, SAND)
	fill(176, 150, 66, 22, SAND)
	# A water tank over the chute, corked with wet sand.
	fill(180, 40, 5, 33, STONE)
	fill(180, 68, 56, 5, STONE)
	fill(185, 44, 51, 24, WATER)
	fill(200, 68, 6, 5, WET)

# --- The map: one screen at a time, remembering how you left the others ---
func load_room(at: Vector2i) -> void:
	passing = null
	ride = null
	swallowed = null
	room = at
	at_rest = false
	if not rooms.has(at):
		here = map.build(at)
		rooms[at] = here
		save.due = true
	else:
		here = rooms[at]
		cells = here.cells
		set_size(here.size)
	camera.cut()
	for mend in here.get("mends", []):
		mend.whole()
	gem = here.gem
	comets.clear()
	heat.clear()
	cooling.clear()
	lit.clear()
	for bird: Bird in here.birds:
		bird.calm_down()

# R puts this screen's sand and water back. Doors you opened stay open.
func rebuild_screen() -> void:
	var made := path_made(here)
	var fresh: Dictionary = map.build(room)
	put_path(fresh.path, made)
	for k in fresh.doors.size():
		if here.doors[k].open > 0:
			var door: Rect2i = here.doors[k].door
			fill(door.position.x, door.position.y, door.size.x, door.size.y, EMPTY)
			if (here.doors[k].has("gate") or here.doors[k].has("moon")) and not here.doors[k].locked:
				here.doors[k].open = 0
				here.doors[k].running = 0
				fill(door.position.x, door.position.y, door.size.x, door.size.y, STONE)
	for k in fresh.cracks.size():
		if here.cracks[k].broken:
			var wall: Rect2i = fresh.cracks[k].wall
			fill(wall.position.x, wall.position.y, wall.size.x, wall.size.y, EMPTY)
	for k in fresh.plugs.size():
		if here.plugs[k].broken:
			var wall: Rect2i = fresh.plugs[k].wall
			fill(wall.position.x, wall.position.y, wall.size.x, wall.size.y, EMPTY)
	here.birds = fresh.birds
	here.bugs = fresh.bugs
	here.critters = fresh.critters
	if fresh.boss != null and not here.boss.beaten:
		here.boss = fresh.boss
		here.veils = fresh.veils
	elif fresh.boss != null:   # beaten: the way on stays open
		var way: Rect2i = here.boss.WAY_ON
		fill(way.position.x, way.position.y, way.size.x, way.size.y, EMPTY)

# --- Birds ---
func update_birds(dt: float) -> void:
	for bird: Bird in here.birds.duplicate():
		if bird in here.birds:  # it could have been knocked out just now
			bird.update(dt)

# A bird you launched goes straight through any other bird it touches.
func bird_strikes(shot: Bird) -> void:
	for bird: Bird in here.birds.duplicate():
		if bird == shot or bird.pos.distance_to(shot.pos) > Bird.SIZE * 2.0 + 2.0:
			continue
		knock_out(bird, shot.vel * 0.12)
	for bug in here.get("bugs", []).duplicate():
		if bug.near(shot.pos) < Bird.SIZE + 2.0:
			bug.hurt(2, shot.vel.normalized())

func knock_out(bird: Bird, speed: Vector2) -> void:
	here.birds.erase(bird)
	if here == rooms[room]:
		thump(10)
		for k in 14:
			feathers.append({"at": bird.pos, "vel": speed + Vector2.from_angle(randf() * TAU) * randf_range(10, 70),
				"time": randf_range(0.4, 1.0), "color": bird.bits[0 if k % 3 else 1]})

# Shake the screen a little, if it happened on the screen you're looking at.
func thump(length: int) -> void:
	if here == rooms[room]:
		shake = maxi(shake, length)

func move_feathers(dt: float) -> void:
	for k in range(feathers.size() - 1, -1, -1):
		var f: Dictionary = feathers[k]
		f.time -= dt
		f.vel = f.vel * 0.94 + Vector2(sin(ticks * 0.2 + k) * 3.0, 60.0 * dt)
		f.at += f.vel * dt
		if f.time <= 0.0:
			feathers.remove_at(k)

# A charging bird moved: is it flying into your open cyan portal, or into you?
# With anything in your pocket the portal pushes out, so only an empty one is open.
func bird_meets_player(bird: Bird) -> bool:
	if flies_in(bird):
		return true
	if Rect2(pos, Vector2(PW, PH)).grow(2.0).has_point(bird.pos):
		die(bird.vel)
		bird.enter(Bird.DAZED)
		return true
	return false

func flies_in(bird: Bird) -> bool:
	if here != rooms[room]:
		return false
	if catching and out_open > 0.5 and bird.vel.dot(out_dir) < 0.0:
		var away_from := bird.pos - out_at
		if absf(away_from.dot(out_dir)) < Bird.SIZE + 2.0 and absf(away_from.dot(out_dir.orthogonal())) < CATCH_RADIUS + 2.0:
			catch_bird(bird)
			return true
	return false

# --- The one hit you get away with ---
# It knocks you back, shakes some of your pocket out, and a piece of you with it (piece.gd).
# Until you've got one back, the next hit is the end of you.
const Piece := preload("res://piece.gd")
const RECOVER := 1.0         # what "wounded" is while you're hurt
const MERCY := 1.0           # nothing can touch you for this long after a hit
const SPILL := 0.35          # how much of your pocket falls out
var wounded := 0.0
var untouchable := 0.0
var piece: Piece             # the one that's out there now, or null
var pieces_lost := 0         # how many you've let go (so ears.gd can tell)

func get_hurt(way: Vector2) -> void:
	wounded = RECOVER
	untouchable = MERCY
	# Out behind the thing that hit you, more or less: you have to go and get it.
	piece = Piece.new(self, mouth(), Vector2(signf(way.x) * -0.75 if absf(way.x) > 0.1 else [-0.75, 0.75].pick_random(), -0.65))
	burning = 0.0
	shake = 10
	flash(mouth(), 70.0, IN_COLOR, 0.35)
	throw_back(Vector2(-signf(way.x), 0.0), 150.0, 150.0)
	if absf(way.x) < 0.1:   # from below: straight up and out
		vel = Vector2(vel.x, -230.0)
	# Lava and fire stay in: that would only finish you off.
	var kinds: Array[int] = []
	for kind: int in LOOSE:
		if carried(kind) > 0 and not kind in [LAVA, FIRE, MELT]:
			kinds.append(kind)
	for k in mini(int(tank * SPILL), 220):
		var kind: int = kinds.pick_random() if not kinds.is_empty() else -1
		if kind < 0:
			break
		if carried(kind) <= 0:
			kinds.erase(kind)
			continue
		pocket(kind, -1)
		fly_kind.append(kind)
		fly_dir.append(Vector2.ZERO)
		fly_pos.append(mouth())
		fly_vel.append(Vector2.from_angle(randf_range(-PI, 0.0)) * randf_range(40, 170))
	for k in 16:
		feathers.append({"at": mouth(), "vel": Vector2.from_angle(randf() * TAU) * randf_range(30, 120),
			"time": randf_range(0.3, 0.8), "color": IN_COLOR.lightened(randf() * 0.4)})

func recover(dt: float) -> void:
	untouchable = maxf(untouchable - dt, 0.0)
	if piece != null and death == null:
		var was_hurt := wounded > 0.0
		if not piece.update(dt):
			pieces_lost += int(was_hurt and wounded > 0.0)
			piece = null
	if wounded <= 0.0:
		return
	if ticks % 14 == 0:   # leaking a little
		feathers.append({"at": mouth() + Vector2(randf_range(-3, 3), 0), "vel": Vector2(randf_range(-10, 10), randf_range(-30, -10)),
			"time": 0.5, "color": IN_COLOR})

func made_whole() -> void:
	if wounded <= 0.0:
		return
	wounded = 0.0
	flash(mouth(), 60.0, IN_COLOR, 0.5)
	for k in 18:
		var way := Vector2.from_angle(k * TAU / 18.0)
		feathers.append({"at": mouth() + way * 15.0, "vel": way * -45.0, "time": 0.32, "color": IN_COLOR.lightened(0.35)})

# Knocked out of the boss: only if you need it.
func drop_piece(from: Vector2) -> void:
	if wounded > 0.0:
		piece = Piece.new(self, from, Vector2(signf(mouth().x - from.x) * 0.35, -0.7), Piece.HERS_LASTS)

# You start again from where you came in, with the room put back as it was.
func die(way: Vector2) -> void:
	if death != null or won or ending != null or untouchable > 0.0 or flying:
		return
	if wounded <= 0.0:
		get_hurt(way)   # the first one you get away with
		return
	wounded = 0.0
	piece = null
	death = Death.new(self, way)
	shake = 6
	recoil = 0.0
	vel = Vector2.ZERO
	# Let go of everything.
	in_open = 0.0
	if not placed:
		out_open = 0.0
	catching = false
	flowing = false
	firing = false
	place_held = false
	kicked = false
	pulled.clear()
	pulled_kind.clear()

# While you're dying the sand keeps falling, but nothing else moves.
func dying(dt: float) -> void:
	spit_held = true  # so a button you're still holding doesn't count as a click
	jump_was_held = true
	step_far(dt)
	step_sim()
	move_grains(dt)
	move_feathers(dt)
	shake = maxi(shake - 1, 0)
	if death.update():
		death = null
	camera.update()
	queue_redraw()

func catch_bird(bird: Bird) -> void:
	here.birds.erase(bird)
	caught.append(bird)
	puff_at = bird.pos
	puff_color = OUT_COLOR
	puff_time = 8
	if shoot_kind != BIRD:
		kind_before = shoot_kind
	shoot_kind = BIRD
	if first_catch and here.boss == null:   # no words in the fight
		first_catch = false
		show_tip("shoot", 4.0)

# Out of the cyan portal, much faster than it went in.
func release_bird(from: Vector2, dir: Vector2) -> bool:
	if away() and here == rooms[room]:
		far_busy = 300
		return over_there(release_bird.bind(from, dir))
	var bird: Bird = caught.back()
	var start := from + dir * (Bird.SIZE + 1.0)
	# Up against something? Start closer in, even from behind your hand.
	for k in 18:
		if not bird.blocked(start) or (placed and k > Bird.SIZE):
			break
		start -= dir
	if bird.blocked(start):
		return false  # no room to come out
	caught.pop_back()
	bird.launch(start, dir * Bird.LAUNCH_SPEED)
	here.birds.append(bird)
	if shoot_kind == BIRD and caught.is_empty():
		shoot_kind = kind_before
	out_glow = 1.0
	return true

# Launching a bird by hand blasts you the other way. Aim down to shoot up.
func kick_back(dir: Vector2) -> void:
	throw_back(dir, BIRD_KICK, KICK_HOP)
	shake = maxi(shake, 8)

func throw_back(dir: Vector2, speed: float, hop: float) -> void:
	kicked = true
	vel.x = -dir.x * speed
	vel.y = -dir.y * speed
	if dir.y > -0.5:
		vel.y = minf(vel.y, -hop)

# A bird hit something at full speed. Cracked walls shatter into sand.
func bird_hit(at: Vector2, way: Vector2) -> bool:
	var cracks: Array = here.cracks.filter(func(c: Dictionary) -> bool: return not c.broken)
	by_creature = true
	var soft := carve(at, 9.0, false, way) > 12
	by_creature = false
	stir_up(at)
	return soft or cracks.any(func(c: Dictionary) -> bool: return c.broken)

var by_creature := false     # what's hitting right now was alive, or thrown like it

func break_cracks(at: Vector2, way: Vector2, near: float) -> bool:
	var broke := false
	for crack: Dictionary in here.cracks:
		var wall: Rect2i = crack.wall
		if crack.has("orb"):   # anything alive that hits the inside of its hole will do
			if crack.broken or not by_creature or not crack.zone.has_point(Vector2i(at.floor())):
				continue
		elif crack.broken or not Rect2(wall).grow(near).has_point(at):
			continue
		crack.broken = true
		save.due = true
		broke = true
		fill(wall.position.x, wall.position.y, wall.size.x, wall.size.y, EMPTY)
		for y in range(wall.position.y, wall.end.y, 2):
			for x in range(wall.position.x, wall.end.x, 2):
				fly_kind.append(SAND)
				fly_dir.append(Vector2.ZERO)
				fly_pos.append(Vector2(x, y))
				fly_vel.append(way * randf_range(10.0, 90.0) + Vector2(randf_range(-25, 25), randf_range(-60, 10)))
		if here == rooms[room]:
			shake = 14
		# A portal stuck to that wall has nothing to hold on to.
		if placed and here == rooms[placed_room] and not surface_fits(placed_at, placed_dir) and not away():
			recall_portal()
	return broke

func pocket_empty() -> bool:
	return tank == 0 and caught.is_empty()

# Which edge of the screen you're walking out of, or zero.
func leaving() -> Vector2i:
	if not use_map:
		return Vector2i.ZERO
	if pos.x <= 2:
		return Vector2i.LEFT
	if pos.x >= W - PW - 2:
		return Vector2i.RIGHT
	if pos.y <= 2:
		return Vector2i.UP
	if pos.y >= H - PH - 3:
		return Vector2i.DOWN
	return Vector2i.ZERO

func change_screen(way: Vector2i) -> void:
	# Every room has its own place in the world, so walk out here, come in there.
	var home: Rect2i = map.place(room)
	var spot := home.position + (pos + Vector2i(PW, PH) / 2).clamp(Vector2i.ZERO, home.size - Vector2i.ONE)
	if way.x != 0:
		spot.x = home.position.x - 1 if way.x < 0 else home.end.x
	else:
		spot.y = home.position.y - 1 if way.y < 0 else home.end.y
	var next: Vector2i = map.room_at(spot)
	if next == NOWHERE or (flying and testing()):
		pos -= way * 3
		return
	# Leaving while the portal's still flying? It lands behind you.
	if bolt == BOLT_OUT:
		stick_portal()
	bolt = NO_BOLT
	puff_time = 0
	# Anything in the air settles first, so none of it is lost.
	for g in fly_pos.size():
		land(Vector2i(fly_pos[g]), fly_kind[g])
	clear_grains()
	settle_far()
	here.cells = cells.duplicate()
	feathers.clear()
	load_room(next)
	pos += home.position - map.place(next).position
	match way:
		Vector2i.LEFT: pos.x = W - PW - 4
		Vector2i.RIGHT: pos.x = 4
		Vector2i.UP:
			pos.y = H - PH - 5
			vel.y = minf(vel.y, -210.0)  # enough to land beside the hole
		Vector2i.DOWN: pos.y = 4
	rem = Vector2.ZERO
	entry = pos
	if piece != null:   # it comes along
		piece.at = mouth()
		piece.vel = Vector2(way) * 60.0
		piece.trail.clear()
	if way == Vector2i.UP:
		entry.y = H - 8 - PH  # start again on the ledge, not in the hole
	if way.x != 0 and not flying:
		climb_out()
	if flying and hits_stone(entry):   # you came in through a wall: start again from somewhere real
		entry = map.arrive(room)
	camera.cut()
	if away() and not recalled_once:
		show_tip("F", 3.0)

# For testing: jump straight to any area, as you last left it. Your pocket comes along.
func teleport(at: Vector2i) -> void:
	if unlock != null or rings.busy():
		return
	stop_intro()
	ending = null
	wounded = 0.0
	piece = null
	untouchable = 0.0
	death = null
	map_open = false
	if testing():
		if at in Map.TESTS:
			open_test(at)
			return
		stop_testing()
	if at in Map.TESTS:
		go_testing(at)
		return
	if bolt == BOLT_OUT:
		stick_portal()
	bolt = NO_BOLT
	puff_time = 0
	for g in fly_pos.size():
		land(Vector2i(fly_pos[g]), fly_kind[g])
	clear_grains()
	settle_far()
	here.cells = cells.duplicate()
	feathers.clear()
	map_open = false
	kicked = false
	for what: String in Map.NEEDS.get(at, []):
		set(what, true)   # you can't get here without it, or do much once you're in
	load_room(at)
	pos = map.arrive(at)
	vel = Vector2.ZERO
	rem = Vector2.ZERO
	entry = pos
	climb_out()

# Sand piled in the doorway? Come in on top of it if there's room.
func climb_out() -> void:
	while has_grains(Rect2i(pos, Vector2i(PW, PH))) and not hits_stone(pos + Vector2i.UP):
		pos.y -= 1

# --- The placed portal keeps working when you walk off to another screen ---
func away() -> bool:
	return use_map and placed and placed_room != room

# Swap in the portal's screen, do something there, then swap back.
func over_there(what: Callable) -> Variant:
	var my_pos := pos
	var my_ticks := ticks
	here.cells = cells
	here = rooms[placed_room]
	cells = here.cells
	set_size(here.size)
	pos = Vector2i(-100, -100)  # you aren't there
	swap_grains()
	var result: Variant = what.call()
	swap_grains()
	here.cells = cells
	here = rooms[room]
	cells = here.cells
	set_size(here.size)
	pos = my_pos
	ticks = my_ticks
	return result

func swap_grains() -> void:
	var kinds := fly_kind
	var dirs := fly_dir
	var spots := fly_pos
	var speeds := fly_vel
	fly_kind = far_kind
	fly_dir = far_dir
	fly_pos = far_pos
	fly_vel = far_vel
	far_kind = kinds
	far_dir = dirs
	far_pos = spots
	far_vel = speeds

# The far screen only moves for a while after you shoot into it, and at half
# speed, so two screens never cost much more than one.
func step_far(dt: float) -> void:
	if not away() or far_busy <= 0:
		return
	far_busy -= 1
	if ticks % 2 == 1:
		over_there(func() -> void:
			step_sim()
			move_grains(dt)
			update_doors()
			update_birds(dt))

# Let anything still in the air over there land, so none of it is lost.
func settle_far() -> void:
	if away():
		over_there(func() -> void:
			for g in fly_pos.size():
				land(Vector2i(fly_pos[g]), fly_kind[g])
			clear_grains())
	far_busy = 0

func update_map(dt: float) -> void:
	message_time -= dt
	var way := leaving()
	if way != Vector2i.ZERO:
		change_screen(way)
	if pickup_here() and here.pickup.intersects(Rect2i(pos, Vector2i(PW, PH))):
		find_gift(here.gift)
	for shard: Dictionary in here.shards:
		if not shard.taken and Rect2(pos, Vector2(PW, PH)).grow(3.0).has_point(shard.at):
			shard.taken = true
			save.due = true
			grow_pocket()
			flash(shard.at, 90.0, Color("ffe08a"), 0.7)
			for k in 26:
				feathers.append({"at": shard.at, "vel": Vector2.from_angle(randf() * TAU) * randf_range(20, 110),
					"time": randf_range(0.4, 1.1), "color": Color("ffe08a") if k % 3 else Color.WHITE})
	tip_time -= dt
	# The button for what you've just found, until you've tried it.
	portal_age = portal_age + 1 if placed else 0
	if has_sticky and not stuck_once:
		show_tip("Q", 0.5)
	elif has_sticky and not recalled_once and portal_age > 150:   # and how you get it back
		show_tip("F", 0.5)
	elif can_charge and not charged_once and tank > 0:
		show_tip("E", 0.5)
	elif can_step and not stepped_once and placed and not away():
		show_tip("suck", 0.5)
	if not told_ledge and tip_time <= 0.0 and on_ledge():
		told_ledge = true
		show_tip("S", 3.0)
	for sign: Dictionary in here.signs:
		if not get("did_" + sign.what) and sign.area.has_point(pos):
			show_tip(sign.what, 0.3)
	fill_hives()
	run_flows()
	if ticks % 20 == 7:
		drop_crumbs()
	for mark: Array in here.get("marks", []):   # restarting puts you back at the puzzle you're on
		if mark[0].has_point(pos):
			entry = mark[1]
	if here.has("finish") and pos.x > here.finish and on_ground():
		ending = Ending.new(self)
		vel = Vector2.ZERO
	update_doors()
	update_rest()

# A little picture of a button over your head. No words.
var tip := ""
var tip_time := 0.0
var wall_known := false      # you've got past her when she stood up like a wall...
var wall_seen := 0           # how often she has tried each on you
var knot_seen := 0
var knot_known := false      # ...and knocked her off the basin (see trial.gd)
var portal_age := 0          # ticks since you left your portal somewhere
var did_suck := false
var did_shoot := false
var did_dig := false
func show_tip(what: String, lasts: float) -> void:
	tip = what
	tip_time = lasts

# What you haven't found yet, turning in the air. (The cyan portal is drawn in portals.gd.)
func draw_gift() -> void:
	var at := (Vector2(here.pickup.get_center()) + Vector2(0, -2 + sin(ticks * 0.05) * 1.5)).round()
	if here.gift == "can_charge":   # a little storm of sand
		for k in 46:
			var out := 1.0 + 5.5 * fposmod(k * 0.618, 1.0)
			var spot := at + Vector2.from_angle(k * 2.4 + ticks * (0.26 - out * 0.018)) * out
			pen.draw_rect(Rect2(spot.floor(), Vector2.ONE), FLYING[SAND].lightened(0.35) if k % 4 == 0 else FLYING[SAND])
	elif here.gift == "has_map":
		draw_map_gift(at)
	elif here.gift == "can_step":   # two rings, and something small going from one to the other
		for side in 2:
			var middle := at + Vector2(-5 + side * 10, 0)
			for k in 22:
				var way := Vector2.from_angle(k * TAU / 22.0) * Vector2(2.6, 5.0)
				var bright := 0.5 + 0.5 * sin(k * TAU / 11.0 - ticks * 0.15)
				pen.draw_rect(Rect2((middle + way).floor(), Vector2.ONE), (IN_COLOR if side == 0 else OUT_COLOR).lightened(0.45 * bright))
		var part := fposmod(ticks / 50.0, 1.0)
		pen.draw_rect(Rect2((at + Vector2(-5 + 10 * part, -1)).floor(), Vector2(1, 2)), Color(1, 1, 1, sin(part * PI)))

# A folded sheet of old paper, with a way drawn on it that keeps being drawn again.
func draw_map_gift(at: Vector2) -> void:
	for fold in 3:
		var drop := fold % 2
		var paper := Color("e8d3a0") if drop == 0 else Color("c4a872")
		pen.draw_rect(Rect2(at + Vector2(-6 + fold * 4, -4 + drop), Vector2(4, 8)), paper)
		pen.draw_rect(Rect2(at + Vector2(-6 + fold * 4, 3 + drop), Vector2(4, 1)), paper.darkened(0.25))
	var way := [[-5, 1], [-4, 1], [-3, 0], [-2, 0], [-1, 0], [0, -1], [1, -1], [2, -1], [3, -2]]
	var drawn := int(ticks / 7.0) % 20
	for k in mini(drawn, way.size()):
		pen.draw_rect(Rect2(at + Vector2(way[k][0], way[k][1]), Vector2.ONE), Color("7a4a34"))
	if drawn >= way.size():
		pen.draw_rect(Rect2(at + Vector2(3, -3), Vector2(2, 2)), Color("c0483c"))

func draw_tip() -> void:
	var clear := clampf(tip_time * 5.0, 0.0, 1.0)
	var spot := Vector2(pos) + Vector2(4, -20 + roundf(sin(ticks * 0.08)))
	var name_of: String = controls.hint(tip)
	if controls.pad:
		if tip == "dig":   # both triggers
			draw_pad_tip(spot - Vector2(9, 0), "LT", clear)
			draw_pad_tip(spot + Vector2(9, 0), "RT", clear)
		else:
			draw_pad_tip(spot, {"suck": "LT", "shoot": "RT"}.get(tip, name_of), clear)
		return
	if tip.length() == 1:   # a key
		pen.draw_rect(Rect2(spot - Vector2(6, 6), Vector2(12, 12)), Color(Look.SHADOW, clear))
		pen.draw_rect(Rect2(spot - Vector2(5, 5 - int(ticks % 60 < 30)), Vector2(10, 9)), Color(Look.INK, clear))
		Look.key(pen, spot + Vector2(-3, -3 + int(ticks % 60 < 30)), tip, Color(Look.SHADOW, clear))
		return
	pen.draw_rect(Rect2(spot - Vector2(5, 7), Vector2(10, 14)), Color(Look.SHADOW, clear))
	pen.draw_rect(Rect2(spot + Vector2(-4, -1), Vector2(8, 7)), Color(Look.INK, clear))
	var beat := 0.55 + 0.45 * sin(ticks * 0.12)
	for side in 2:
		var on: bool = tip == "dig" or tip == ("suck" if side == 0 else "shoot")
		var hue := (IN_COLOR if side == 0 else OUT_COLOR).lightened(0.35 * beat) if on else Look.FAINT.darkened(0.3)
		pen.draw_rect(Rect2(spot + Vector2(-4 + side * 4.5, -6), Vector2(3.5, 4)), Color(hue, clear))

# The same on a controller: a round button, a wide one for LB and RB, or a stick pushed down.
func draw_pad_tip(spot: Vector2, name_of: String, clear: float) -> void:
	var press := int(ticks % 60 < 30)
	if name_of == "S":
		pen.draw_circle(spot, 6.0, Color(Look.SHADOW, clear))
		pen.draw_circle(spot, 5.0, Color(Look.FAINT.darkened(0.3), clear))
		pen.draw_circle(spot + Vector2(0, 3 * press), 3.0, Color(Look.INK, clear))
		return
	var wide := 4.0 + 6.0 * name_of.length() if name_of.length() > 1 else 10.0
	var hue := {"LT": IN_COLOR.lightened(0.45), "RT": OUT_COLOR.lightened(0.3), "B": Color("f08070"), "Y": Color("f0d070")}.get(name_of, Look.INK) as Color
	var box := Rect2(spot - Vector2(wide / 2.0, 5 - press), Vector2(wide, 9)).abs()
	pen.draw_rect(box.grow_individual(0, 1, 0, 1), Color(Look.SHADOW, clear))
	pen.draw_rect(box.grow_individual(1, 0, 1, 0), Color(Look.SHADOW, clear))
	pen.draw_rect(box.grow_individual(-1, 0, -1, 0), Color(hue, clear))
	pen.draw_rect(box.grow_individual(0, -1, 0, -1), Color(hue, clear))
	for k in name_of.length():
		Look.key(pen, box.position + Vector2(2 + k * 6 + (0.0 if name_of.length() > 1 else 1.0), 2), name_of[k], Color(Look.SHADOW, clear))

# --- Springs, and other things that never quite run dry ---
# Lava that cooled in mid-air would hang there. A bit of it that isn't holding on to
# anything breaks up instead.
const CRUMB := 30      # bigger pieces than this stay
func drop_crumbs() -> void:
	var seen := {}
	var i := cells.find(OBSIDIAN)
	var looked := 0
	while i >= 0 and looked < 4000:
		looked += 1
		if not seen.has(i) and cells[i + W] in [EMPTY, WATER, WET, SAND, STEAM]:
			var piece: Array[int] = [i]
			var own := {i: true}
			var held := false
			var k := 0
			while k < piece.size() and not held:
				for next: int in [piece[k] - 1, piece[k] + 1, piece[k] - W, piece[k] + W, piece[k] - W - 1, piece[k] - W + 1, piece[k] + W - 1, piece[k] + W + 1]:
					var mat := cells[next]
					if mat == OBSIDIAN and not own.has(next):
						own[next] = true
						piece.append(next)
					elif mat == LAVA or (mat != OBSIDIAN and is_hard(mat)):
						held = true
				held = held or piece.size() > CRUMB
				k += 1
			seen.merge(own)
			if not held:
				for bit in piece:
					cells[bit] = EMPTY
					if randf() < 0.3:
						@warning_ignore("integer_division")
						feathers.append({"at": Vector2(bit % W, bit / W), "vel": Vector2(randf_range(-25, 25), 20), "time": randf_range(0.3, 0.7), "color": COLORS[OBSIDIAN]})
		i = cells.find(OBSIDIAN, i + 1)

func run_flows() -> void:
	for flow: Dictionary in here.flows:
		if ticks % 30 == 0 or not flow.has("full"):
			var there := cells.count(flow.mat)
			flow.full = there >= flow.most
			if flow.has("home"):
				# Only what's in its own pool counts. Too much elsewhere? Then that seeps back.
				flow.crowded = flow.full
				flow.full = count_in(flow.home, flow.mat) >= flow.fills
		if flow.has("after") and here.doors[flow.after].open == 0:   # only once that door is open
			continue
		if flow.full or ticks % int(flow.every) != 0:
			continue
		var i: int = flow.at.y * W + flow.at.x + (randi() % int(flow.wide) - int(flow.wide) / 2 if flow.has("wide") else 0)
		if cells[i] == EMPTY:
			if flow.get("crowded", false):
				var top := cells.find(flow.mat)
				if top < 0 or flow.home.has_point(Vector2i(top % W, top / W)):
					continue
				cells[top] = EMPTY
			cells[i] = flow.mat

func count_in(area: Rect2i, mat: int) -> int:
	var found := 0
	for y in range(area.position.y, area.end.y):
		found += cells.slice(y * W + area.position.x, y * W + area.end.x).count(mat)
	return found

# The stone you've made across the lake, so it's still there after you die or come back.
func path_made(info: Dictionary) -> PackedByteArray:
	var made := PackedByteArray()
	var from: PackedByteArray = cells if is_same(info, here) else info.cells
	var area: Rect2i = info.path
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			made.append(int(from[y * info.size.x + x] in [ROCK, OBSIDIAN]))
	return made

# Into the room you're in.
func put_path(area: Rect2i, made: PackedByteArray) -> void:
	if made.size() != area.get_area():
		return
	for k in made.size():
		var i := (area.position.y + k / area.size.x) * W + area.position.x + k % area.size.x
		if made[k] == 1 and cells[i] in [LAVA, EMPTY]:
			cells[i] = OBSIDIAN

# --- Creatures ---
# Digging, blasts and heavy landings are felt by whatever sleeps in the sand.
func stir_up(at: Vector2) -> void:
	if use_map:
		for bug in here.bugs:
			bug.disturb(at)

func update_creatures(dt: float) -> void:
	for bug in here.bugs.duplicate():
		if bug in here.bugs and death == null:
			bug.update(dt)
	if here.get("watcher") != null and death == null:
		here.watcher.update(dt)
	for thing in here.critters.duplicate():
		if thing in here.critters:
			thing.update(dt)

# Everything that shines in this room (moths like it).
func lamps() -> Array:
	return scenery.lights if scenery != null else []

func shards_found() -> int:
	var found := 2 if gem_taken else 0   # her gem counts for two
	for at: Vector2i in rooms:
		for shard: Dictionary in rooms[at].shards:
			found += int(shard.taken)
	return found

func grow_pocket() -> void:
	TANK_MAX = POCKET + POCKET_GROWS * shards_found()

func find_gift(what: String) -> void:
	set(what, true)
	save.due = true
	unlock = Unlock.new(self, what)
	stir = 0.0
	vel = Vector2.ZERO
	recoil = 0.0
	in_open = 0.0
	out_open = 0.0
	catching = false
	flowing = false
	firing = false
	pulled.clear()
	pulled_kind.clear()

# The world holds its breath while you look at what you found.
func falling_in(dt: float) -> void:
	var clicking := controls.suck() or controls.shoot()
	var pressed := jump_pressed() or (clicking and not spit_held)
	jump_was_held = jump_held()
	spit_held = clicking
	step_sim()
	move_grains(dt)
	move_feathers(dt)
	update_creatures(dt)
	shake = maxi(shake - 1, 0)
	if intro.update(dt, pressed):
		stop_intro()
		hands_off = true   # the click that skipped it isn't a shot
		camera.update()
	queue_redraw()

# The end: you stand and look.
func watching(dt: float) -> void:
	var clicking := controls.suck() or controls.shoot()
	var pressed := jump_pressed() or (clicking and not spit_held)
	jump_was_held = jump_held()
	spit_held = clicking
	step_sim()
	move_grains(dt)
	move_feathers(dt)
	shake = maxi(shake - 1, 0)
	in_hand = in_hand.lerp(Vector2(-4.5, 3.0), 0.1)
	out_hand = out_hand.lerp(Vector2(4.5, 3.0), 0.1)
	in_open = 0.0
	out_open = 0.0
	in_glow = 0.0
	out_glow = 0.0
	if ending.update(pressed):
		# And you wake up in the sand again. You remember everything.
		ending = null
		hands_off = true
		teleport(Map.START_ROOM)
		play_intro()
	camera.update()
	queue_redraw()

func unlocking() -> void:
	var clicking := controls.suck() or controls.shoot()
	var pressed := jump_pressed() or (clicking and not spit_held)
	jump_was_held = jump_held()
	spit_held = clicking
	shake = maxi(shake - 1, 0)
	if unlock.update(pressed):
		unlock = null
	queue_redraw()

# Is there an upgrade on this screen that you don't have yet?
func pickup_here() -> bool:
	return here.pickup.has_area() and not get(here.gift)

func update_doors() -> void:
	for d: Dictionary in here.doors:
		if d.has("tide"):
			if drink(d.cup, d.kind) > 0:
				d.last = ticks
		elif d.has("moon"):
			update_moon(d)
		elif d.has("orb") and d.open == 0:
			if here.cracks[d.orb].broken:
				d.open = 1
				save.due = true
				thump(16)
		elif d.has("plate") and d.open == 0 and standing_in(d.plate):
			d.open = 1
			save.due = true
			thump(16)
		elif d.has("gate"):
			update_gate(d)
		elif d.open == 0 and d.need > 0 and in_cup(d) >= d.need and (has_sticky or not d.has("seal")):
			d.open = 1
			save.due = true
			thump(20)
			if here == rooms[room]:
				flash(Vector2(d.door.get_center()), 110.0, FLYING[d.kind], 0.9)
		elif d.open > 0 and d.open <= d.door.size.y and ticks % 2 == 0:
			# Slides up out of the way, one row at a time.
			fill(d.door.position.x, d.door.end.y - d.open, d.door.size.x, 1, EMPTY)
			d.open += 1

# Where beetles are kept there's always another, until the light they want is out.
func fill_hives() -> void:
	for hive: Dictionary in here.get("hives", []):
		var some: bool = here.cracks[hive.crack].broken or not caught.is_empty() \
			or here.birds.any(func(b: Bird) -> bool: return hive.area.grow(12.0).has_point(b.pos))
		hive.empty = 0 if some else hive.get("empty", 0) + 1
		if hive.empty > 150:
			hive.empty = 0
			var fresh: Bird = map.Beetle.new(self, hive.at, hive.area)
			here.birds.append(fresh)
			stir_up(hive.at)
			for k in 10:
				feathers.append({"at": hive.at, "vel": Vector2.from_angle(randf() * TAU) * randf_range(10, 50),
					"time": randf_range(0.3, 0.8), "color": fresh.bits[k % 2]})

# A light that only something alive can put out. Sparks drift out of it to where it can be
# reached from. Have something alive in your pocket, and they turn round and go in.
func draw_orb(on: CanvasItem, crack: Dictionary) -> void:
	crack.knock = maxf(crack.get("knock", 0.0) - 0.03, 0.0)
	crack.wake = move_toward(crack.get("wake", 0.0), 1.0 if not caught.is_empty() else crack.knock, 0.06)
	var wake: float = crack.wake
	var middle := Vector2(crack.wall.get_center())
	var beat := 0.5 + 0.5 * sin(ticks * (0.07 + 0.16 * wake))
	on.draw_circle(middle, 5.0 + 2.5 * wake * beat, Color(IN_COLOR, 0.25 + 0.15 * beat))
	on.draw_circle(middle, 3.0 + wake * beat, IN_COLOR.lightened(0.35 * wake))
	on.draw_rect(Rect2(middle + Vector2(0, -2), Vector2(1, 1)), Color.WHITE)
	var path: Array = crack.path
	var whole := 0.0
	for k in path.size() - 1:
		whole += path[k].distance_to(path[k + 1])
	var turned: float = crack.get("turned", 0.0) + lerpf(-0.0035, 0.014, wake if not caught.is_empty() else 0.0)
	crack.turned = turned
	for k in 11:
		var along := fposmod(k / 11.0 - turned, 1.0)
		var left := along * whole
		var spot := middle
		for n in path.size() - 1:
			var long: float = path[n].distance_to(path[n + 1])
			if left <= long:
				spot = path[n].lerp(path[n + 1], left / long)
				break
			left -= long
		spot += Vector2(sin(k * 2.4 + ticks * 0.05), cos(k * 1.7 + ticks * 0.04)) * 1.6
		on.draw_rect(Rect2(spot.floor(), Vector2.ONE), Color(IN_COLOR.lightened(0.4), (0.35 + 0.6 * wake) * sin(minf(along * 1.15 + 0.1, 1.0) * PI)))

# A sheet of old magic, still holding the water where they left it: a thin bright line between
# two stones, with their writing running down it. It bends round you when you step through.
func draw_force(on: CanvasItem, line: Rect2i) -> void:
	var x := float(line.position.x)
	var you := mouth()
	for end: int in [line.position.y, line.end.y - 3]:
		on.draw_rect(Rect2(x - 4, end, 9, 3), Color("4a4460"))
		on.draw_rect(Rect2(x - 4, end, 9, 1), Color("9a90b8"))
		on.draw_rect(Rect2(x - 1, end + 1, 3, 1), IN_COLOR.lightened(0.4 + 0.2 * sin(ticks * 0.06)))
	for y in range(line.position.y + 3, line.end.y - 3):
		var close := maxf(1.0 - Vector2(x, y).distance_to(you) / 20.0, 0.0)
		var bow := roundf(sin(y * 0.22 - ticks * 0.07) * 0.8 + signf(you.x - x) * -5.0 * close * close)
		var shine := 0.5 + 0.5 * sin(y * 0.45 + ticks * 0.09)
		on.draw_rect(Rect2(x + bow - 3, y, 7, 1), Color(IN_COLOR, 0.08 + 0.12 * close))
		on.draw_rect(Rect2(x + bow - 1, y, 3, 1), Color(IN_COLOR.lightened(0.2), 0.22 + 0.14 * shine))
		on.draw_rect(Rect2(x + bow, y, 1, 1), Color(IN_COLOR.lightened(0.6), 0.60 + 0.35 * shine))
	for k in 4:
		var along := fposmod(k / 4.0 + ticks * 0.0016, 1.0)
		var spot := Vector2(x + 3, line.position.y + 5 + along * (line.size.y - 12)).floor()
		var ink := Color(IN_COLOR.lightened(0.55), 0.8 * sin(along * PI))
		on.draw_rect(Rect2(spot, Vector2(1, 4)), ink)
		on.draw_rect(Rect2(spot + Vector2(1, k % 3), Vector2(2, 1)), ink)

func standing_in(area: Rect2i) -> bool:
	return here == rooms.get(room) and on_ground() and area.intersects(Rect2i(pos, Vector2i(PW, PH)))

# A slab that's only gone while water runs somewhere else, in another room. Be on it when
# that happens. Once you've been through, it stays open.
const MOON_WAIT := 45
func update_moon(d: Dictionary) -> void:
	var door: Rect2i = d.door
	var source: Dictionary = rooms.get(d.moon, {})
	d.on = false
	for other: Dictionary in source.get("doors", []):
		if other.has("tide") and ticks - other.last < MOON_WAIT:
			d.on = true
	if here == rooms[room] and not d.locked and d.open > 0 and pos.y + PH > door.end.y and pos.x + PW > door.position.x and pos.x < door.end.x:
		d.locked = true
		save.due = true
		thump(10)
	if d.locked or d.on:
		if d.open < door.size.y:
			d.open += 1
			fill(door.position.x, door.end.y - d.open, door.size.x, 1, EMPTY)
	elif d.open > 0 and ticks % 3 == 0:
		var row := Rect2i(door.position.x, door.end.y - d.open, door.size.x, 1)
		if row.intersects(Rect2i(pos, Vector2i(PW, PH))):
			return
		fill(row.position.x, row.position.y, row.size.x, 1, STONE)
		d.open -= 1

# Dots along a line in the stone, from what a door wants to the door itself. They light
# up from the far end, so you can see where it goes.
func draw_wire(points: Array, color: Color, lit: float) -> void:
	var whole := 0.0
	for k in points.size() - 1:
		whole += points[k].distance_to(points[k + 1])
	var gone := 0.0
	for k in points.size() - 1:
		var long: float = points[k].distance_to(points[k + 1])
		for n in range(0, int(long), 4):
			var at: Vector2 = points[k].lerp(points[k + 1], n / long).floor()
			var on := lit > 0.0 and (gone + n) / whole <= lit
			var beat := 0.75 + 0.25 * sin((gone + n) * 0.15 - ticks * 0.2)
			draw_rect(Rect2(at, Vector2(2, 1)), color.lightened(0.35) * Color(beat, beat, beat) if on else Color(color.darkened(0.45), 0.75))
		gone += long

func draw_secret(d: Dictionary) -> void:
	var color := Color("6fb8d8") if d.kind == WATER else IN_COLOR
	var door: Rect2i = d.door
	var lit := 1.0 if d.open > 0 else 0.0
	if d.has("tide"):
		lit = 1.0 if ticks - d.last < MOON_WAIT else 0.0
		draw_rect(Rect2(d.cup.position.x, d.cup.end.y - 1, d.cup.size.x, 1), color if lit > 0.0 else color.darkened(0.4))
	elif d.has("moon"):
		lit = 1.0 if d.on or d.locked else 0.0
	elif d.has("gate"):
		lit = 1.0 if d.running > 0 or d.locked else 0.0
	elif d.has("plate"):   # sinks in once you've stood on it
		if d.need > 0 and d.open == 0:
			lit = clampf(float(in_cup(d)) / d.need, 0.0, 1.0)
		var up := 0.0 if d.open > 0 else 1.0
		draw_rect(Rect2(d.plate.position.x + 2, d.plate.end.y - up, d.plate.size.x - 4, 1), color.lightened(0.3) if d.open > 0 else color)
	elif not d.has("orb") and d.open == 0:
		lit = clampf(float(in_cup(d)) / d.need, 0.0, 1.0)
	d.glow = move_toward(d.get("glow", 0.0), lit, 0.03)
	draw_wire(d.wire, color, d.glow)
	if door.has_area() and d.open < door.size.y:
		var left: int = door.size.y - d.open
		draw_rect(Rect2(door.position, Vector2(door.size.x, left)), Color(color.darkened(0.6), 0.5))
		draw_rect(Rect2(door.position, Vector2(door.size.x, 1)), color if lit > 0.0 else color.darkened(0.4))
		if left > 6:   # the sign of the ring
			draw_arc(Vector2(door.position) + Vector2(door.size.x, left) / 2.0, 2.5, 0, TAU, 10, color.darkened(0.1), 1.0)

# Here "open" is how many rows of the gate are up.
func update_gate(d: Dictionary) -> void:
	var door: Rect2i = d.door
	var seen: bool = here == rooms[room]
	if drink(d.cup, d.kind) > 0:
		d.running = GATE_WAIT
	else:
		d.running = maxi(d.running - 1, 0)
	if ticks % 3 == 0:   # anything else goes down too, so it can't clog
		for kind in LOOSE:
			if kind != d.kind:
				drink(d.cup, kind)
	if d.has("latch"):   # in the floor: it's open for good once you've stood under it
		if not d.locked and standing_in(d.latch):
			d.locked = true
			save.due = true
			thump(12)
	elif seen and not d.locked and d.open > 0 and (pos.x + PW <= door.position.x if d.has("back") else pos.x >= door.end.x):
		d.locked = true
		save.due = true
	if d.locked or d.running > 0:
		if d.open < door.size.y:
			d.open += 1
			fill(door.position.x, door.end.y - d.open, door.size.x, 1, EMPTY)
	elif d.open > 0 and ticks % 2 == 0:
		# Slides back down, unless you or some sand is in the way.
		var row := Rect2i(door.position.x, door.end.y - d.open, door.size.x, 1)
		if (seen and row.intersects(Rect2i(pos, Vector2i(PW, PH)))) or has_anything(row):
			return
		fill(row.position.x, row.position.y, row.size.x, 1, STONE)
		d.open -= 1
		if d.open == 0 and seen and not told_gate:
			told_gate = true

func has_anything(area: Rect2i) -> bool:
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			if cells[y * W + x] != EMPTY:
				return true
	return false

# Swallows some of the water in a drain, and says how much.
func drink(drain: Rect2i, kind: int) -> int:
	var gone := 0
	for y in range(drain.position.y, drain.end.y):
		for x in range(drain.position.x, drain.end.x):
			if gone < DRAIN_RATE and cells[y * W + x] == kind:
				cells[y * W + x] = EMPTY
				gone += 1
	return gone

# How much of what a door wants is in its cup.
func in_cup(d: Dictionary) -> int:
	var count := 0
	for y in range(d.cup.position.y, d.cup.end.y):
		for x in range(d.cup.position.x, d.cup.end.x):
			var mat := cells[y * W + x]
			count += int(is_grain(mat) if d.kind == SAND else mat == d.kind)
	return count

# Veils stop sand and water, but you can walk through.
func in_veil(x: int, y: int) -> bool:
	if use_map:
		for veil: Rect2i in here.veils:
			if veil.has_point(Vector2i(x, y)):
				return true
	return false

# Outdoors, the room still has edges, but you see sky there. Nothing sticks to it.
func in_sky(at: Vector2i, where: Dictionary) -> bool:
	for sky: Rect2i in where.get("skies", []):
		if sky.has_point(at):
			return true
	return false

func draw_map() -> void:
	for mend in here.get("mends", []):
		mend.draw(self)
	for crack: Dictionary in here.cracks:
		if crack.has("orb"):
			if not crack.broken:
				pass   # drawn over the dark: see draw_flying()
			continue
		if not crack.broken:
			var wall: Rect2i = crack.wall
			draw_rect(Rect2(wall).grow(-1), Color("d09a68", 0.14))
			for y in range(wall.position.y, wall.end.y):
				for x in range(wall.position.x, wall.end.x):
					# Two jagged cracks and a scatter of chips.
					var bend := absi((y * 5 / 3) % 8 - 4)
					if x - wall.position.x == bend + 1 or (x * 7 + y * 13) % 29 == 0:
						draw_rect(Rect2(x, y, 1, 1), Color("1c0f12"))
	for k in here.shards.size():
		if not here.shards[k].taken:
			var spot: Vector2 = here.shards[k].at + Vector2(0, roundf(sin(ticks * 0.08 + k) * 1.5))
			for y in range(-3, 4):
				var half := 3 - absi(y)
				draw_rect(Rect2(spot + Vector2(-half, y), Vector2(half * 2 + 1, 1)), Color("ffe890") if y < 0 else Color("e0a040"))
	for rope: Rect2i in here.get("ropes", []):
		for y in range(rope.position.y, rope.end.y, 3):
			draw_rect(Rect2(rope.position.x, y, 1, 2), Color("7a5236"))
	for ledge: Rect2i in here.ledges:
		if here.boss != null:  # the ones in the Nest hang on ropes
			for x: int in [ledge.position.x + 2, ledge.end.x - 3]:
				for y in range(4, ledge.position.y, 3):
					draw_rect(Rect2(x, y, 1, 2), Color("7a5236"))
		draw_rect(Rect2(ledge.position, Vector2(ledge.size.x, 1)), Color("c08a52"))
		for x in range(ledge.position.x + 1, ledge.end.x, 4):
			draw_rect(Rect2(x, ledge.position.y + 1, 2, 1), Color("6e4630"))
		if here.boss == null:   # pegs that hold it up
			for x: int in [ledge.position.x + 1, ledge.end.x - 3]:
				draw_rect(Rect2(x, ledge.position.y + 1, 2, 3), Color("5a3a2a"))
	for d: Dictionary in here.doors:
		if d.has("bars"):
			if d.open == 0:
				draw_bars(Rect2i(858, 250, 4, 72))
			continue
		# The cup and door share a color: blue wants water, gold wants sand.
		var color := COLORS[d.kind].lightened(0.2)
		var cup: Rect2i = d.cup
		if d.has("seal"):
			draw_seal(d)
			continue
		if d.has("wire"):
			draw_secret(d)
			continue
		if d.has("gate"):
			draw_gate(d, color)
			continue
		if d.open == 0:
			draw_slab(Rect2(d.door), color)
			var full := clampf(float(in_cup(d)) / d.need, 0.0, 1.0)
			draw_rect(Rect2(cup.position.x, cup.position.y - 4, cup.size.x, 2), Color(color, 0.25))
			draw_rect(Rect2(cup.position.x, cup.position.y - 4, roundf(cup.size.x * full), 2), color)
		for x in range(cup.position.x - 2, cup.end.x + 2, 2):
			draw_rect(Rect2(x, cup.end.y, 1, 1), color)
	for grate: Rect2i in here.get("grates", []):
		draw_bars(grate)
	for i: int in heat:
		var done := float(heat[i]) / (MELT_TICKS if cells[i] == SAND else DRY_TICKS)
		draw_rect(Rect2(i % W, i / W, 1, 1), Color(1.0, 0.45 + 0.4 * done, 0.2, 0.3 + 0.6 * done))
	for i: int in cooling:
		var left := float(cooling[i]) / COOL_TICKS
		draw_rect(Rect2(i % W, i / W, 1, 1), Color(1.0, 0.35 + 0.55 * left, 0.15 + 0.4 * left * left, left))

# Rods between the crossbars, so you can see it's a grate. They're thin: portals and sand go through.
func draw_bars(box: Rect2i) -> void:
	for x: int in [box.position.x, box.end.x - 1]:
		draw_rect(Rect2(x, box.position.y, 1, box.size.y), Color("a08c98") if x > box.position.x else Color("6a5a70"))
	for y in range(box.position.y + 12, box.end.y - 1, 15):
		draw_rect(Rect2(box.position.x - 1, y, box.size.x + 2, 2), Color("8a7484"))
		draw_rect(Rect2(box.position.x - 1, y, box.size.x + 2, 1), Color("c4b0b8"))

# A door: one thick slab, framed, with the color of what it wants set into the middle.
func draw_slab(box: Rect2, color: Color) -> void:
	box = box.grow(-1)
	var stone_color := Color("6a6470").lerp(color, 0.30)
	draw_rect(box, stone_color.darkened(0.45))
	draw_rect(Rect2(box.position, Vector2(box.size.x, 1)), stone_color.lightened(0.35))
	draw_rect(Rect2(box.end.x - 1, box.position.y, 1, box.size.y), stone_color.lightened(0.12))
	draw_rect(Rect2(box.position.x, box.end.y - 1, box.size.x, 1), stone_color.darkened(0.7))
	if box.size.x < 7 or box.size.y < 7:
		return
	draw_rect(box.grow(-2), stone_color.darkened(0.12))
	draw_rect(Rect2(box.position + Vector2(2, 2), Vector2(1, box.size.y - 4)), stone_color.darkened(0.55))
	draw_rect(Rect2(box.position + Vector2(2, 2), Vector2(box.size.x - 4, 1)), stone_color.darkened(0.55))
	var middle := box.get_center().floor()
	for y in range(int(box.position.y) + 8, int(box.end.y) - 4, 9):   # seams
		if absf(y - middle.y) > 5.0:
			draw_rect(Rect2(box.position.x + 3, y, box.size.x - 5, 1), stone_color.darkened(0.42))
	for y in range(-3, 4):
		var half := 3 - absi(y)
		draw_rect(Rect2(middle + Vector2(-half, y), Vector2(half * 2 + 1, 1)), color if y > -1 else color.lightened(0.3))

# A line of lamps runs from the drain to the gate, and lights up with the water.
func draw_gate(d: Dictionary, color: Color) -> void:
	var on: bool = d.running > 0 or d.locked
	var drain: Rect2i = d.cup
	var door: Rect2i = d.door
	for x in range(drain.position.x + 1, drain.end.x - 1, 3):
		draw_rect(Rect2(x, drain.end.y - 1, 2, 1), Color("1a1014"))
	draw_rect(Rect2(drain.position.x, drain.position.y, 1, 8), color)
	draw_rect(Rect2(drain.end.x - 1, drain.position.y, 1, 8), color)
	for x in range(drain.end.x + 8, door.position.x, 6):
		@warning_ignore("integer_division")
		var pulse := on and (x / 6 - ticks / 4) % 5 == 0
		if cells[171 * W + x] == EMPTY:
			draw_rect(Rect2(x, 171, 2, 1), Color.WHITE if pulse else color if on else color.darkened(0.55))
	var left: int = door.size.y - d.open
	if left > 4:
		draw_slab(Rect2(door.position.x, door.position.y, door.size.x, left), color.lightened(0.3) if on else color)

# A round lock of gold in the floor. It wakes up as its bowl fills, and lets go.
func draw_seal(d: Dictionary) -> void:
	var door: Rect2i = d.door
	var full := clampf(float(in_cup(d)) / d.need, 0.0, 1.0) if d.open == 0 else 1.0
	if not has_sticky:
		full *= 0.55   # it wants something more than magic
	d.shine = lerpf(d.get("shine", 0.0), full, 0.05)
	if d.open > door.size.y:
		return
	var hue := Color("7a6240").lerp(Color("d0b8ff"), d.shine)
	var middle := door.position.x + door.size.x / 2
	for x in range(door.position.x, door.end.x):
		var far := absi(x - middle)
		var top := door.position.y
		draw_rect(Rect2(x, top, 1, 2), hue)
		if far == 9 or far == 10 or far == 19 or far < 3:
			draw_rect(Rect2(x, top, 1, door.size.y - d.open), hue.darkened(0.2))
	# The lines from the bowl light up one bit at a time.
	for x: int in [396, 462]:
		for y in range(420, 500, 3):
			if (y - 420) / 80.0 < d.shine:
				draw_rect(Rect2(x, y, 1, 2), Color("d0b8ff"))

# --- The big map (how it looks is in atlas.gd) ---
func update_big_map() -> void:
	var pressed := controls.open_map()
	if pressed and not map_key_held and has_map:
		map_open = not map_open
		if map_open:
			atlas.open_up()
	map_key_held = pressed
	var click := controls.pick()
	if map_open and click and not map_click and map_pick() != NOWHERE:
		var there := map_pick()
		var across: float = (aim_point().x - view.x - map_box(there).position.x) * atlas.shrink(there)
		teleport(there)
		if there == Map.PUZZLE_ROOM and testing():
			start_puzzle(across)
	map_click = click
	atlas.watch()

# Click on one of the puzzles, and you start at that one.
func start_puzzle(across: float) -> void:
	for k in here.frames.size():
		var area: Rect2i = here.frames[k][0]
		if across >= area.position.x and across < area.end.x:
			entry = here.marks[k][1]
			send_to_start()
			camera.cut()

# The area under the mouse on the open map.
const NOWHERE := Vector2i(-99, -99)
func map_pick() -> Vector2i:
	if cheats:
		for at: Vector2i in map.ARRIVE:
			if map_box(at).has_point(aim_point() - Vector2(view)):
				return at
	return NOWHERE

func map_box(at: Vector2i) -> Rect2:
	return atlas.box(at)

func send_to_start() -> void:
	pos = entry if use_map else START
	# If sand has piled up here, start on top of it instead of inside it.
	while pos.y > 5 and has_grains(Rect2i(pos, Vector2i(PW, PH))):
		pos.y -= 1
	vel = Vector2.ZERO
	rem = Vector2.ZERO

func has_grains(area: Rect2i) -> bool:
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			if is_grain(cells[y * W + x]):
				return true
	return false

func fill(x0: int, y0: int, w: int, h: int, mat: int) -> void:
	for y in range(y0, y0 + h):
		for x in range(x0, x0 + w):
			cells[y * W + x] = mat

func _input(event: InputEvent) -> void:
	controls.notice(event)

func _physics_process(dt: float) -> void:
	controls.update(dt)
	if title != null:
		waiting(dt)
		return
	if death != null:
		dying(dt)
		return
	if intro != null:
		falling_in(dt)
		return
	if unlock != null:
		save.update()
		unlocking()
		return
	if ending != null:
		watching(dt)
		return
	if rings.busy():
		rings.update(dt)
		save.update()
		return
	if cheats:
		use_cheats()

	# E switches between dry sand, wet sand and water.
	# Hold it, and everything in there whirls into one ball; let go to throw the lot.
	var switching := controls.stir() and not map_open
	if switching and tank > 0 and caught.is_empty() and can_charge:
		stir += dt
		if stir > 0.15 and ticks % 2 == 0:
			var around := Vector2.from_angle(randf() * TAU)
			feathers.append({"at": mouth() + around * 15.0, "vel": around.orthogonal() * 50.0 - around * 45.0,
				"time": 0.28, "color": FLYING[shoot_kind] if shoot_kind != BIRD else IN_COLOR})
	elif switch_held and not switching:
		if stir >= STIR_TIME:
			throw_comet((aim_point() - mouth()).normalized())
		else:
			next_kind()
		stir = 0.0
	elif not switching or tank == 0:
		stir = 0.0
	switch_held = switching

	pulled.clear()
	pulled_kind.clear()
	var dir := (aim_point() - mouth()).normalized()
	# Hold Q to choose a spot for the cyan portal, let go to stick it there.
	var placing := has_sticky and controls.stick_portal()
	if place_held and not placing:
		place_portal(dir)
	place_held = placing

	# F snaps the cyan portal back to your hand from anywhere.
	if controls.recall():
		if placed:
			recall_portal()
			recalled_once = true
			save.due = true
		elif bolt == BOLT_OUT:
			bolt = BOLT_BACK
			bolt_speed = ZOOP_START

	recoil = 0.0
	# A bird fills your whole pocket: nothing else goes in until you launch it.
	var sucking := controls.suck() and caught.is_empty()
	var shooting := controls.shoot()
	hands_off = map_open or (hands_off and (sucking or shooting))
	if hands_off:
		sucking = false
		shooting = false
	flowing = sucking and shooting
	var fired := false
	if sucking:
		in_at = Vector2(gulp_target(dir))
	if flowing:
		if not placed:
			out_dir = behind(dir)
			out_at = back_exit(out_dir)
		fired = flow(dir, out_dir)
	elif sucking:
		gulp(dir, TANK_MAX)
	elif shooting:
		# On a fresh click, use the other kind if you're out of this one.
		if not spit_held and loaded() == 0 and not pocket_empty():
			next_kind()
		fired = loaded() > 0 and not bird_shot
		if fired and shoot_kind == BIRD:
			fired = false
			if not spit_held:
				if not placed:
					out_dir = dir
					out_at = exit_point(dir)
				fired = release_bird(placed_at if placed else out_at, placed_dir if placed else dir)
				bird_shot = fired
				if fired and not placed:
					kick_back(dir)
		elif not fired:
			pass
		elif placed:
			if not clogged():
				fire(mini(SPIT_RATE, loaded()), shoot_kind, placed_at, placed_dir)
		else:
			out_dir = dir
			if fired:
				out_at = exit_point(dir)
			spit(dir, dt)
	if not shooting:
		bird_shot = false
	catching = shooting and not sucking and not placed and not place_held and bolt == 0 and pocket_empty()
	if catching:
		out_dir = dir
		out_at = exit_point(dir)
	# The usual reason a bird won't go in: the portal isn't in your hand.
	if shooting and not spit_held and placed and pocket_empty() and not here.birds.is_empty():
		show_tip("F", 2.0)
	firing = fired
	if fired and away() and not spit_held:
		show_tip("F", 2.0)
	if placed:
		out_at = placed_at
		out_dir = placed_dir
	in_open = move_toward(in_open, float(sucking), 1.0 / PORTAL_TICKS)
	out_open = move_toward(out_open, float(fired or flowing or placed or catching), 1.0 / PORTAL_TICKS)
	spit_held = controls.shoot()
	mix_tank()
	step_far(dt)
	step_sim()
	if use_map:
		shine()
	move_comets(dt)
	feel_heat(dt)
	stream_push(dt)
	if sucking:
		pull(dt)
	move_grains(dt)
	if swallowed != null and swallowed.update():
		swallowed = null
	if passing != null:
		if passing.update():
			come_out()
	else:
		step_speed = maxf(vel.length(), step_speed - STEP_FORGETS * dt)
		if flying:
			fly_about(dt)
		elif ride != null:
			ride.update(dt)
		else:
			move_player(dt)
		if not flying:
			step_through(sucking)
	if use_map:
		for mend in here.get("mends", []):
			mend.update()
		update_birds(dt)
		update_creatures(dt)
		if here.boss != null:
			here.boss.update(dt)
		move_feathers(dt)
		update_map(dt)
		update_big_map()
		rings.listen()
		shake = maxi(shake - 1, 0)
	if gem.has_area() and gem.intersects(Rect2i(pos, Vector2i(PW, PH))):
		if use_map and not testing() and not gem_taken:
			gem_taken = true
			save.due = true
			grow_pocket()
			gem = Rect2i()
			here.gem = gem
			flash(mouth(), 130.0, Color("70f0c0"), 1.0)
			thump(12)
		else:
			won = true
	caught_time -= dt
	if use_map:
		did_suck = did_suck or not pulled.is_empty()
		did_shoot = did_shoot or fired
		did_dig = did_dig or flowing and not pulled.is_empty()
	move_hands(dir, sucking, shooting)
	move_bolt()
	camera.update()
	save.update()
	queue_redraw()

func use_cheats() -> void:
	for k in 6:
		if Input.is_key_pressed(KEY_1 + k):
			paint([SAND, WATER, OIL, LAVA, AETHER, FIRE][k])
	if Input.is_key_pressed(KEY_R):
		build_room()
	# C tries another way for the camera to follow you.
	var camera_key := Input.is_physical_key_pressed(KEY_C)
	if camera_key and not camera_key_held:
		message = camera.next_style()
		message_time = 4.0
	camera_key_held = camera_key

func paint(mat: int) -> void:
	var m := Vector2i(get_global_mouse_position())
	for y in range(m.y - 3, m.y + 4):
		for x in range(m.x - 3, m.x + 4):
			if x >= 0 and x < W and y >= 0 and y < H and cells[y * W + x] == EMPTY:
				cells[y * W + x] = mat

# --- Gulp ---
func aim_point() -> Vector2:
	if title != null:
		return mouth() + Vector2(40, 0)
	if intro != null:
		return mouth() + intro.look
	if ending != null:
		return Vector2(430, 120)
	return controls.aim() if controls.pad else get_global_mouse_position()

func mouth() -> Vector2:
	return Vector2(pos) + Vector2(PW, PH) * 0.5

# Is the violet portal lying on bare stone, with the cyan one stuck somewhere to come out of?
func is_doorway() -> bool:
	if not can_step or not placed or away() or in_open < 1.0 or step_taken > STEP_SAND:
		return false
	for way: Vector2 in [Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT]:
		var stone := Vector2i((in_at + way).floor())
		if is_wall(material(stone)) and not in_veil(stone.x, stone.y):
			return material(in_at) == EMPTY
	return false

func touching_portal() -> bool:
	return Rect2i(pos, Vector2i(PW, PH)).grow(1).has_point(Vector2i(in_at))

func at_doorway() -> bool:
	return step_ready and controls.suck() and touching_portal() and is_doorway() and step_out_at() != NOWHERE

func step_through(sucking: bool) -> void:
	step_taken = step_taken + pulled.size() if sucking else 0
	var open := sucking and is_doorway()
	if open and ticks % 3 == 0:   # the other side shows through
		var around := Vector2.from_angle(randf() * TAU)
		feathers.append({"at": in_at + around * 2.0, "vel": around * 26.0, "time": 0.25, "color": OUT_COLOR})
	var touching := touching_portal()
	if not sucking or not touching:
		step_ready = true
	if not open or not touching or not step_ready:
		return
	var spot := step_out_at()
	if spot == NOWHERE:
		return   # the other side is blocked
	step_ready = false
	swallowed = Swallow.new(self, in_at, mouth())
	passing = Passing.new(self, mouth(), spot, placed_dir * clampf(step_speed, STEP_SLOWEST, STEP_FASTEST))
	if ride != null:
		passing.vel = placed_dir * maxf(step_speed, Ride.SLOW)
	elif stir >= STIR_TIME and tank >= Ride.LEAST:
		# Everything in your pocket is whirling, and now so are you.
		var load := PackedInt32Array()
		load.resize(KINDS)
		for kind in LOOSE:
			load[kind] = carried(kind)
		for kind in LOOSE:
			pocket(kind, -load[kind])
		passing.ride = Ride.new(self, load)
		passing.vel = placed_dir * passing.ride.speed()
		stir = 0.0
	vel = Vector2.ZERO
	stepped += 1
	stepped_once = true
	charged_once = charged_once or passing.ride != null

# Out of the pocket again, as fast as you went in.
func come_out() -> void:
	step_speed = 0.0
	rem = Vector2.ZERO
	if hits_stone(passing.spot):   # it got blocked just now: back where you came from
		if passing.ride != null:
			for kind in LOOSE:
				var fits := mini(passing.ride.load[kind], maxi(TANK_MAX - tank, 0))
				pocket(kind, fits)
				for k in passing.ride.load[kind] - fits:   # you picked something up meanwhile: the rest spills
					throw_grain(kind, mouth(), Vector2.from_angle(randf() * TAU) * randf_range(20.0, 90.0))
		passing = null
		return
	pos = passing.spot
	vel = passing.vel
	recoil = 0.0
	kicked = true   # so you fly on, and letting go of jump doesn't stop you
	coyote = 0.0
	jump_buffer = 0.0
	climb_out()
	burst_of(passing.to, OUT_COLOR)
	if passing.ride != null:
		ride = passing.ride
		thump(int(8 + 8 * ride.power))
		throw_flash(passing.to)
	passing = null
	shake = maxi(shake, 3)

func throw_flash(at: Vector2) -> void:
	flash(at, 40.0 + 40.0 * ride.power, OUT_COLOR, 0.25)

func burst_of(at: Vector2, color: Color) -> void:
	for k in 14:
		var way := Vector2.from_angle(TAU * k / 14.0)
		feathers.append({"at": at + way * 3.0, "vel": way * randf_range(30.0, 80.0), "time": randf_range(0.2, 0.45), "color": color})

# Where you'd stand coming out of the cyan portal, shuffled along the wall if you don't fit.
func step_out_at() -> Vector2i:
	@warning_ignore("integer_division")
	var spot := Vector2i(placed_at.floor()) - Vector2i(PW / 2, PH / 2)
	if placed_dir.x != 0.0:
		spot.x = int(placed_at.x) if placed_dir.x > 0.0 else int(placed_at.x) - PW + 1
	else:
		spot.y = int(placed_at.y) if placed_dir.y > 0.0 else int(placed_at.y) - PH + 1
	var along := Vector2i(placed_dir.orthogonal().abs())
	for k in 13:
		for side in [1, -1]:
			var next: Vector2i = spot + along * k * side
			if Rect2i(1, 1, W - 2, H - 2).encloses(Rect2i(next, Vector2i(PW, PH))) and not hits_stone(next):
				return next
	return NOWHERE

# Reach outward until we touch sand; stone blocks the way.
# Underwater it goes through the water, as far as your cursor.
func gulp_target(dir: Vector2) -> Vector2i:
	var target := Vector2i(mouth())
	var submerged := is_fluid(cells[target.y * W + target.x])
	var far := mini(GULP_REACH, int(aim_point().distance_to(mouth()))) if submerged else GULP_REACH
	for k in far + 1:
		var c := Vector2i(mouth() + dir * k)
		var mat := cells[c.y * W + c.x]
		if is_hard(mat):
			break
		target = c
		if is_grain(mat) or (is_fluid(mat) and not submerged):
			break
	return target

func gulp(dir: Vector2, limit: int) -> void:
	var target := gulp_target(dir)
	if is_grain(cells[target.y * W + target.x]) and tank < limit:
		stir_up(target)
	var taken := 0
	for y in range(maxi(target.y - GULP_RADIUS, 0), mini(target.y + GULP_RADIUS + 1, H)):
		for x in range(maxi(target.x - GULP_RADIUS, 0), mini(target.x + GULP_RADIUS + 1, W)):
			if taken >= GULP_RATE or tank >= limit:
				return
			var mat := cells[y * W + x]
			if not is_grain(mat) and not is_fluid(mat):
				continue
			if Vector2i(x, y).distance_squared_to(target) > GULP_RADIUS * GULP_RADIUS:
				continue
			cells[y * W + x] = EMPTY
			pocket(mat, 1)
			taken += WET_GULP_COST if mat == WET else 1
			pulled.append(Vector2(x, y))
			pulled_kind.append(mat)

# How much you have of the kind you're about to spit.
# The purple portal is a weak black hole: dry sand and water near it lift off,
# circle round and fall in. Wet sand is too heavy, and walls block the pull.
func pull(dt: float) -> void:
	var middle := in_at + Vector2(0.5, 0.5)
	for f: Dictionary in feathers:
		var gap: Vector2 = middle - f.at
		if gap.length() < PULL_REACH:
			f.vel += gap.normalized() * PULL_POWER * dt
	if tank >= TANK_MAX and not flowing:
		return
	# Look out from the portal in a few random directions, and pick up the first
	# loose thing in the way. The closer it is, the better the chance.
	for k in PULL_RATE:
		var way := Vector2.from_angle(randf() * TAU)
		var before := middle
		for far in range(1, int(PULL_REACH)):
			var at := middle + way * far
			if at.x < 1.0 or at.y < 1.0 or at.x >= W - 1 or at.y >= H - 1:
				break
			var i := int(at.y) * W + int(at.x)
			var mat := cells[i]
			if is_hard(mat):
				break
			if mat == VINE or mat == LAVA:
				before = at
				continue
			if mat != EMPTY and far > GULP_RADIUS:
				var clear := cells[int(before.y) * W + int(before.x)] == EMPTY
				if clear and mat != WET and randf() < 1.2 - far / PULL_REACH:
					cells[i] = EMPTY
					fly_kind.append(mat)
					fly_dir.append(Vector2.ZERO)
					fly_pos.append(before)
					fly_vel.append(-way * randf_range(30.0, 55.0))
				break
			before = at
	for g in range(fly_pos.size() - 1, -1, -1):
		if fly_kind[g] == WET:
			continue
		var gap := middle - fly_pos[g]
		var far := gap.length()
		if far > PULL_REACH:
			continue
		if far <= GULP_RADIUS and fly_vel[g].length() < PULL_SPEED * 1.5:
			if tank < TANK_MAX or flowing:
				swallow(g)
			continue
		var to := gap / far
		if fly_vel[g].dot(to) < PULL_SPEED:
			var strength := PULL_POWER * (1.0 - 0.5 * far / PULL_REACH)
			fly_vel[g] += (to + to.orthogonal() * PULL_SWIRL) * strength * dt

# One flying grain goes into your pocket, or straight out of the cyan portal
# if you're holding both buttons.
func swallow(g: int) -> void:
	var kind := fly_kind[g]
	pulled.append(fly_pos[g])
	pulled_kind.append(kind)
	fly_kind.remove_at(g)
	fly_dir.remove_at(g)
	fly_pos.remove_at(g)
	fly_vel.remove_at(g)
	pocket(kind, 1)
	if flowing:
		fire(1, kind, out_at, out_dir)

func loaded() -> int:
	return carried(shoot_kind)

func carried(kind: int) -> int:
	match kind:
		WET: return tank_wet
		WATER: return tank_water
		BIRD: return caught.size()
		SAND:
			var rest_of_it := tank - tank_wet - tank_water
			for other in range(ROCK, KINDS):
				rest_of_it -= stuff[other]
			return rest_of_it
	return stuff[kind]

# Puts some of this in your pocket (or takes it out, if n is below zero).
func pocket(kind: int, n: int) -> void:
	tank += n
	if kind == WET:
		tank_wet += n
	elif kind == WATER:
		tank_water += n
	elif kind != SAND:
		stuff[kind] += n

# Everything in your pocket keeps mixing, by much the same rules as out in the world:
#   water + sand = wet sand        lava + sand = molten glass      lava + water = steam
#   fire + oil = more fire         fire + water = steam            fire + wet sand = sand
#   magic + sand = magic (sand is only magic that has died)
# Stirring makes it all go faster. There's no undo.
func mix_tank() -> void:
	for k in MIX_RATE * (4 if stir > 0.15 else 1):
		var grains := mini(GRAINS_PER_DROP, carried(SAND))
		if grains > 0 and tank_water > 0:
			tank_wet += grains
			# The last grain or two only sometimes need a whole drop.
			if randf() * GRAINS_PER_DROP < grains:
				tank_water -= 1
				tank -= 1
		react(LAVA, WATER, STEAM, STEAM)
		react(LAVA, WET, MELT, STEAM)
		if carried(SAND) >= 2 and react(LAVA, SAND, MELT, MELT):
			react(SAND, SAND, MELT, SAND)
		react(LAVA, OIL, LAVA, FIRE)
		react(FIRE, OIL, FIRE, FIRE)
		react(FIRE, WATER, STEAM, EMPTY)
		react(FIRE, WET, FIRE, SAND)
		if ticks % 3 == 0 and stuff[AETHER] > 15:
			react(AETHER, SAND, AETHER, AETHER)
		# Fire with nothing to burn dies down.
		if stuff[FIRE] > 0 and stuff[OIL] == 0 and ticks % 3 == 0:
			pocket(FIRE, -1)
	# If that used up the kind you had ready, have what it turned into ready instead.
	if loaded() == 0 and not spit_held and tank > 0:
		var most := 0
		for kind in LOOSE:
			if carried(kind) > most:
				most = carried(kind)
				shoot_kind = kind

# One of each turns into two other things (EMPTY for nothing).
func react(a: int, b: int, into_a: int, into_b: int) -> bool:
	if carried(a) <= 0 or carried(b) <= 0:
		return false
	pocket(a, -1)
	pocket(b, -1)
	if into_a != EMPTY:
		pocket(into_a, 1)
	if into_b != EMPTY:
		pocket(into_b, 1)
	return true

# Switch to the next kind you're carrying (or just the next one, if you're empty).
func next_kind() -> void:
	var order: Array[int] = []
	order.assign(LOOSE + [BIRD])
	var at := order.find(shoot_kind)
	for k in range(1, order.size() + 1):
		var kind: int = order[(at + k) % order.size()]
		if carried(kind) > 0:
			shoot_kind = kind
			return

# Where the cyan portal opens: just in front of you, or closer if there's no room.
func exit_point(dir: Vector2) -> Vector2:
	var at := mouth()
	for k in range(1, EXIT_DISTANCE + 1):
		var next := mouth() + dir * k
		if not is_open(int(next.y) * W + int(next.x)):
			break
		at = next
	return at

func spit(dir: Vector2, dt: float) -> void:
	var n := mini(SPIT_RATE, loaded())
	if n == 0:
		return
	fire(n, shoot_kind, exit_point(dir), dir)
	# Recoil: you're kicked away from where you shoot.
	var grounded := on_ground()
	var push := 1.9 if shoot_kind == STEAM else 1.0   # steam is under pressure
	recoil = -dir.x * push * (RECOIL_GROUND if grounded else RECOIL_AIR)
	if not grounded and (dir.y < 0.0 or vel.y > -90.0):
		vel.y -= SPIT_LIFT * push * dir.y * dt

func fire(n: int, kind: int, from: Vector2, dir: Vector2) -> void:
	if away() and here == rooms[room]:
		if n > 0:
			far_busy = 300
			over_there(fire.bind(n, kind, from, dir))
		return
	pocket(kind, -n)
	pouring = kind
	var spread := 0.06 if kind in [WET, MELT] else 0.2 if kind in [FIRE, STEAM] else 0.12
	var power := burst() if placed and n > 0 else 1.0
	for k in n:
		fly_kind.append(kind)
		fly_dir.append(dir if placed else Vector2.ZERO)
		var start := from
		var push := 1.0
		if is_grain(material(from)):
			start = bubble_up(from)  # buried: well up through the pile instead
			push = 0.3
		else:
			# Out of the whole middle of the portal, not one point.
			var beside := from + dir.orthogonal() * randf_range(-STREAM_HALF, STREAM_HALF)
			if material(beside) == EMPTY:
				start = beside
		fly_pos.append(start)
		fly_vel.append(dir.rotated(randf_range(-spread, spread)) * SPIT_SPEED * power * push * randf_range(0.85, 1.15))

# --- The comet: your whole pocket at once ---
# Hold E and everything you carry whirls together; let go and it leaves as one ball,
# out of your placed portal if you have one. It breaks soft rock and scatters what it's
# made of, so water puts out fires, mud sticks, and anything hot goes up in flames.
func throw_comet(dir: Vector2) -> void:
	if tank <= 0 or death != null:
		return
	var from := exit_point(dir)
	if placed and not away():
		from = placed_at
		dir = placed_dir
	var load := PackedInt32Array()
	load.resize(KINDS)
	var total := tank
	for kind in LOOSE:
		load[kind] = carried(kind)
	for kind in LOOSE:
		pocket(kind, -load[kind])
	charged_once = true
	comets.append({"at": from, "vel": dir * COMET_SPEED, "load": load, "total": total, "time": 0.0})
	var power := sqrt(minf(total / float(POCKET), 1.3))
	shake = maxi(shake, 4 + int(8 * power))
	out_glow = 1.0
	flash(from, 40.0 + 40.0 * power, OUT_COLOR, 0.25)
	if not placed:
		out_at = from
		out_dir = dir
		out_open = 1.0
		throw_back(dir, COMET_KICK * power, KICK_HOP * power)

func move_comets(dt: float) -> void:
	for c in range(comets.size() - 1, -1, -1):
		var comet: Dictionary = comets[c]
		comet.time += dt
		comet.vel.y += 90.0 * dt
		var way: Vector2 = comet.vel.normalized()
		var hit: bool = comet.time > 3.0
		for k in int(comet.vel.length() * dt):
			var next: Vector2 = comet.at + way
			var mat := material(next)
			if is_hard(mat) or is_grain(mat) or creature_at(next, 6.0):
				hit = true
				break
			comet.at = next
		if ticks % 2 == 0:
			feathers.append({"at": comet.at, "vel": Vector2.from_angle(randf() * TAU) * 25.0 - comet.vel * 0.1, "time": 0.35,
				"color": FLYING[most_of(comet.load)]})
		if hit:
			comets.remove_at(c)
			blast(comet.at, way, comet.load)

func most_of(load: PackedInt32Array) -> int:
	var best := SAND
	for kind in LOOSE:
		if load[kind] > load[best]:
			best = kind
	return best

func creature_at(at: Vector2, near: float) -> bool:
	if not use_map:
		return false
	for bird: Bird in here.birds:
		if bird.pos.distance_to(at) < near + Bird.SIZE:
			return true
	for bug in here.get("bugs", []):
		if bug.near(at) < near:
			return true
	return here.boss != null and (here.boss.near(at) < near or here.boss.rift.near(at) < near)

var ears                      # everything you hear
func blast(at: Vector2, way: Vector2, load: PackedInt32Array) -> void:
	var total := 0
	for n in load:
		total += n
	var hot := load[FIRE] + load[LAVA] + load[MELT]
	var fiery := hot > 0 and (hot + load[OIL]) * 3 > total
	var r := (6.0 + sqrt(total) * BLAST_SIZE) * (1.3 if fiery else 1.0)
	carve(at, r, fiery, way)
	# What it was made of flies everywhere, mostly back the way it came.
	for kind in LOOSE:
		for k in load[kind]:
			var out := Vector2.from_angle(randf() * TAU)
			if out.dot(way) > 0.3:
				out = -out
			var from := at - way * 3.0 + out * randf_range(0.0, 4.0)
			if is_hard(material(from)):
				from = at - way * 3.0
			if fly_pos.size() > 900 or is_hard(material(from)):
				land(Vector2i(at), kind)
			else:
				throw_grain(kind, from, out * randf_range(20.0, 190.0) + Vector2(0, -40))
	hit_creatures(at, r + 6.0, way, total)
	stir_up(at)
	ears.blast(at, r, fiery, load[WATER] * 3 > total)
	flash(at, r * 4.0, Color("ff9a40") if fiery else FLYING[most_of(load)], 0.4)
	thump(int(4 + r * 0.5))
	# Close by, it throws you too.
	var gap := mouth() - at
	if here == rooms.get(room) and gap.length() < r + 12.0:
		throw_back(-gap.normalized(), 200.0 * (1.0 - gap.length() / (r + 24.0)) + 60.0, 40.0)

# Blows a ragged hole. Soft rock comes down as sand, and loose stuff flies out.
func carve(at: Vector2, r: float, fiery := false, way := Vector2.ZERO) -> int:
	var broken := 0
	var tossed := 0
	var turn := randf() * 9.0
	for y in range(maxi(int(at.y - r), 4), mini(int(at.y + r) + 1, H - 4)):
		for x in range(maxi(int(at.x - r), 4), mini(int(at.x + r) + 1, W - 4)):
			var out := Vector2(x + 0.5, y + 0.5) - at
			var ragged := r * (0.84 + 0.10 * sin(out.angle() * 5.0 + turn) + 0.06 * sin(out.angle() * 11.0 - turn))
			var far := out.length()
			if far > ragged:
				continue
			var i := y * W + x
			var mat := cells[i]
			match mat:
				ROCK:
					cells[i] = EMPTY
					broken += 1
					if randf() < 0.45 and fly_pos.size() < 900:
						throw_grain(SAND, Vector2(x, y), out.normalized() * randf_range(10.0, 90.0) - way * randf_range(20.0, 90.0) + Vector2(0, -30))
				OBSIDIAN:   # shatters
					cells[i] = EMPTY
					broken += 1
					if randf() < 0.3:
						feathers.append({"at": Vector2(x, y), "vel": out.normalized() * randf_range(30, 110) + Vector2(0, -20), "time": randf_range(0.3, 0.8), "color": COLORS[OBSIDIAN]})
				WOOD:
					if fiery:
						cells[i] = FIRE
					elif far < ragged * 0.7:
						cells[i] = EMPTY
						if randf() < 0.2:
							feathers.append({"at": Vector2(x, y), "vel": out.normalized() * randf_range(20, 90), "time": randf_range(0.4, 1.0), "color": COLORS[WOOD]})
				VINE, GLASS when mat == VINE or not here.has("tough"):
					cells[i] = FIRE if fiery and mat == VINE else EMPTY
				OIL:
					if fiery:
						cells[i] = FIRE
				SAND, WET, WATER:
					if tossed < 220 and fly_pos.size() < 900 and randf() < 0.5:
						tossed += 1
						toss(i, out.normalized() * randf_range(40.0, 130.0) + Vector2(0, -60))
	break_cracks(at, way, r)
	if broken > 0:
		crumble_plugs()
	if placed and here == rooms.get(placed_room) and not away() and not surface_fits(placed_at, placed_dir):
		recall_portal()
	return broken

# Enough of it gone? Then the rest comes down.
const PLUG_HOLDS := 0.72     # how much of it has to be left for it to stay up
func crumble_plugs() -> void:
	for plug: Dictionary in here.get("plugs", []):
		var wall: Rect2i = plug.wall
		if plug.broken or count_in(wall, ROCK) > wall.get_area() * PLUG_HOLDS:
			continue
		plug.broken = true
		save.due = true
		thump(10)
		for y in range(wall.position.y, wall.end.y):
			for x in range(wall.position.x, wall.end.x):
				if cells[y * W + x] == ROCK:
					cells[y * W + x] = EMPTY
					if randf() < 0.25:
						feathers.append({"at": Vector2(x, y), "vel": Vector2(randf_range(-50, 50), randf_range(-60, 10)), "time": randf_range(0.3, 0.9), "color": FLYING[ROCK]})

func hit_creatures(at: Vector2, r: float, way: Vector2, total: int) -> void:
	if not use_map:
		return
	for bird: Bird in here.birds.duplicate():
		if bird.pos.distance_to(at) < r:
			knock_out(bird, (bird.pos - at).normalized() * 90.0)
	for bug in here.get("bugs", []).duplicate():
		if bug.near(at) < r * 0.8:
			bug.hurt(1 if total < 260 else 2, (bug.head - at).normalized())
	if here.boss != null and here.boss.rift.blasted(at, r * 0.4, total):
		pass
	elif here.boss != null and here.boss.near(at) < maxf(r * 0.7, 10.0):
		here.boss.blasted_by(way, at, total)
	for thing in here.get("critters", []):
		if thing.at.distance_to(at) < r * 1.3:
			thing.fling((thing.at - at).normalized() * 120.0)

func flash(at: Vector2, radius: float, color: Color, time: float) -> void:
	if here == rooms.get(room):
		flashes.append({"at": at, "radius": radius, "color": color, "time": time, "from": time})

# Fire and lava. A lick of flame only singes you; standing in it kills you.
func feel_heat(dt: float) -> void:
	recover(dt)
	for k in range(flashes.size() - 1, -1, -1):
		flashes[k].time -= dt
		if flashes[k].time <= 0.0:
			flashes.remove_at(k)
	var flames := 0
	var lava := 0
	for y in range(pos.y, pos.y + PH + 1):
		for x in range(pos.x, pos.x + PW):
			var mat := cells[y * W + x]
			flames += int(mat == FIRE)
			lava += int(mat == LAVA)
			if y < pos.y + PH and (mat == GLASS or mat == ROCK or mat == OBSIDIAN) and not in_veil(x, y):   # it set around you: break out of it
				cells[y * W + x] = EMPTY
	if lava > 3:
		die(Vector2.UP)
	burning = burning + dt if flames > 7 else maxf(burning - dt * 0.6, 0.0)
	if burning > 0.55:
		burning = 0.0
		die(Vector2.UP)

# --- Leaving the cyan portal somewhere ---
# Finds where a portal would stick if you aimed this way. Returns [spot, facing],
# or an empty array if sand is in the way or there's no flat stone to stick to.
func find_surface(dir: Vector2) -> Array:
	var at := mouth()
	for k in 2400:   # right across any room
		var next := at + dir * 0.5
		var mat := material(next)
		if is_grain(mat) or mat == GLASS or in_mend(next):   # nothing sticks to glass, or gets through living stone
			return []
		if not is_wall(mat):
			at = next
			continue
		# Which side of the stone did we hit?
		var cell := at.floor()
		var hit := next.floor()
		var facing := Vector2(cell.x - hit.x, 0)
		if facing.x == 0 or (cell.y != hit.y and is_wall(material(Vector2(cell.x, hit.y)))):
			facing = Vector2(0, cell.y - hit.y)
		# Slide along a little if we're too close to a corner.
		var side := facing.orthogonal()
		for slide: int in [0, 1, -1, 2, -2, 3, -3, 4, -4, 5, -5]:
			var spot := cell + side * slide + Vector2(0.5, 0.5)
			if surface_fits(spot, facing):
				return [spot, facing]
		return []
	return []

func in_mend(at: Vector2) -> bool:
	return use_map and here.get("mends", []).any(func(mend) -> bool: return mend.wall.has_point(Vector2i(at)))

func surface_fits(spot: Vector2, facing: Vector2) -> bool:
	if in_veil(int(spot.x - facing.x), int(spot.y - facing.y)):
		return false
	for k in range(-4, 5):
		var edge := spot + facing.orthogonal() * k
		if is_wall(material(edge)) or not is_wall(material(edge - facing)) or in_sky(Vector2i((edge - facing).floor()), here):
			return false
	return true

func place_portal(dir: Vector2) -> void:
	var found := find_surface(dir)
	if found.is_empty():
		# Nowhere to stick: it still flies, but fizzles out where it hits.
		throw_bolt(BOLT_MISS, aim_hit(dir))
		return
	# Aim at the portal you already placed to take it back.
	if placed and not away() and placed_dir == found[1] and placed_at.distance_to(found[0]) < 6.0:
		recall_portal()
		return
	settle_far()
	placed = false
	out_open = 0.0
	bolt_facing = found[1]
	throw_bolt(BOLT_OUT, found[0])

func throw_bolt(kind: int, target: Vector2) -> void:
	bolt = kind
	bolt_at = mouth() + out_hand
	bolt_to = target
	bolt_trail.clear()

# Where a straight line this way first hits stone or sand.
func aim_hit(dir: Vector2) -> Vector2:
	var at := mouth()
	for k in 1200:
		if is_hard(material(at + dir)) or is_grain(material(at + dir)) or in_mend(at + dir):
			break
		at += dir
	return at

func stick_portal() -> void:
	bolt = NO_BOLT
	if surface_fits(bolt_to, bolt_facing):  # the stone could be gone by now
		placed = true
		stuck_once = true
		placed_at = bolt_to
		placed_dir = bolt_facing
		placed_room = room

# Your hand is free to shoot straight away; the zoop is just for show.
func recall_portal() -> void:
	bolt = BOLT_BACK
	# From another screen, it comes in from that edge.
	bolt_at = portal_at().clamp(Vector2(view) + Vector2.ONE, Vector2(view + SCREEN) - Vector2(2, 2))
	bolt_speed = ZOOP_START
	bolt_trail.clear()
	settle_far()
	placed = false
	out_open = 0.0

func move_bolt() -> void:
	puff_time = maxi(puff_time - 1, 0)
	if bolt == NO_BOLT:
		return
	bolt_trail.append(bolt_at)
	if bolt_trail.size() > 6:
		bolt_trail.remove_at(0)
	if bolt == BOLT_BACK:
		bolt_to = mouth() + out_hand
		bolt_speed += ZOOP_SPEEDUP
		bolt_at = bolt_at.move_toward(bolt_to, bolt_speed)
	else:
		bolt_at = bolt_at.move_toward(bolt_to, BOLT_SPEED)
	if bolt_at != bolt_to:
		return
	puff_at = bolt_at
	puff_color = OUT_COLOR
	puff_time = 8
	if bolt == BOLT_OUT:
		stick_portal()
	elif bolt == BOLT_BACK:
		out_glow = 1.0  # caught it
	bolt = NO_BOLT

# A random spot on the surface of the pile above here.
func bubble_up(from: Vector2) -> Vector2:
	var at := from
	var side := 1.0 if randf() < 0.5 else -1.0
	for k in randi_range(0, 10):
		if is_hard(material(at + Vector2(side, 0))):
			break
		at.x += side
	while is_grain(material(at)):
		at.y -= 1
	return from if is_hard(material(at)) else at

# Is the space around the placed portal packed solid?
func clogged() -> bool:
	if away() and here == rooms[room]:
		return over_there(clogged)
	var start := int(placed_at.y) * W + int(placed_at.x)
	var i := start
	while cells[i] != EMPTY and not is_hard(cells[i]):
		i -= W
	return is_hard(cells[i]) and SandCore.nearest_gap(cells, W, start) < 0

# How much faster than normal the placed portal is shooting right now.
func burst() -> float:
	if ticks - last_shot > BURST_RECHARGE:
		burst_start = ticks
	last_shot = ticks
	var fade := clampf(float(ticks - burst_start) / BURST_TICKS, 0.0, 1.0)
	return lerpf(BURST_POWER, 1.0, fade)

# Suck from the front and shoot out the back. What you're carrying isn't touched.
func flow(dir: Vector2, back: Vector2) -> bool:
	if placed and clogged():
		return false
	var had := LOOSE.map(carried)
	var got := 0
	gulp(dir, tank + GULP_RATE)
	for k in LOOSE.size():
		var kind := LOOSE[k]
		var n: int = carried(kind) - had[k]
		fire(n, kind, out_at, back)
		got += n
	return got > 0

# The nearest spot behind you with room to shoot, even if you're deep in sand.
func back_exit(out: Vector2) -> Vector2:
	var side := signf(out.x)
	var found := Vector2.INF
	for k in range(EXIT_CLOSE, FLOW_REACH):
		var at := mouth() + Vector2(side * k, 0)
		if is_hard(material(at)):
			break
		# Buried here? Look for the surface straight up.
		while is_grain(material(at)):
			at.y -= 1
		if not is_hard(material(at)) and has_room(at, out):
			found = at
			if k >= EXIT_DISTANCE:
				break
		elif found != Vector2.INF:
			break
	return found if found != Vector2.INF else exit_point(out)

func has_room(at: Vector2, dir: Vector2) -> bool:
	for k in 8:
		var mat := material(at + dir * k)
		if is_hard(mat) or is_grain(mat):
			return false
	return true

func material(at: Vector2) -> int:
	if at.x < 0 or at.y < 0 or at.x >= W or at.y >= H:
		return STONE
	return cells[int(at.y) * W + int(at.x)]

# Away from your aim, tilted up a little so the sand clears your feet.
func behind(dir: Vector2) -> Vector2:
	var side := -1.0 if dir.x >= 0.0 else 1.0
	return Vector2(side * maxf(absf(dir.x), 0.5), -dir.y - FLOW_TILT).normalized()

# The path spat sand will take, for the aiming arc. Must match move_grains.
func spit_path(dir: Vector2, from := exit_point(dir)) -> PackedVector2Array:
	var dt := 1.0 / Engine.physics_ticks_per_second
	var at := from
	var speed := dir * SPIT_SPEED
	var path := PackedVector2Array([at])
	for t in 180:
		speed.y += GRAIN_GRAVITY * FLOATS.get(shoot_kind, 1.0) * dt
		var step := speed * dt
		var parts := ceili(maxf(absf(step.x), absf(step.y)))
		for k in parts:
			var next := at + step / parts
			var mat := material(next)
			if is_hard(mat) or is_grain(mat) or (is_fluid(mat) and is_fluid(shoot_kind) and speed.y > 0.0):
				path.append(at)
				return path
			at = next
		path.append(at)
	return path

# Sand blasting out of a placed portal carries you along with it. Grains that
# have turned round and are falling back don't count.
func stream_push(dt: float) -> void:
	var body := Rect2(pos, Vector2(PW, PH)).grow(1.0)
	var push := Vector2.ZERO
	in_stream = false
	for g in fly_pos.size():
		if fly_dir[g] != Vector2.ZERO and body.has_point(fly_pos[g]) and fly_vel[g].dot(fly_dir[g]) > 30.0:
			var along := (fly_vel[g] - vel).dot(fly_dir[g])
			push += fly_dir[g] * maxf(along, 0.0)
			in_stream = true
	vel += push * STREAM_PUSH * dt

const WOOD_CATCHES := 0.25    # how often a flame you shoot at wood sets it alight
func move_grains(dt: float) -> void:
	for g in range(fly_pos.size() - 1, -1, -1):
		var kind := fly_kind[g]
		fly_vel[g] += Vector2(0, GRAIN_GRAVITY * FLOATS.get(kind, 1.0) * dt)
		if kind == FIRE and randf() < 0.02 or kind == STEAM and randf() < 0.01:   # burns out, or clears
			drop_grain(g)
			continue
		var step := fly_vel[g] * dt
		var parts := ceili(maxf(absf(step.x), absf(step.y)))
		for k in parts:
			var next := fly_pos[g] + step / parts
			if next.x < 0.0 or next.y < 0.0 or next.x >= W or next.y >= H:   # shot on your way out of the room
				drop_grain(g)
				break
			var mat := cells[int(next.y) * W + int(next.x)]
			if kind == OIL and (mat == FIRE or mat == LAVA):   # a jet of oil through a flame
				kind = FIRE
				fly_kind[g] = FIRE
			if is_hard(mat) or is_grain(mat) or (is_fluid(mat) and is_fluid(kind) and fly_vel[g].y > 0.0) \
					or (kind == FIRE and mat in [VINE, OIL]) or (kind == LAVA and mat == VINE):
				if mat == WOOD and (kind == LAVA or kind == FIRE and randf() < WOOD_CATCHES):
					cells[int(next.y) * W + int(next.x)] = FIRE
				if kind in [SAND, WATER, OIL] and fly_pos.size() < 400 and randf() < BOUNCE and fly_vel[g].length() > 110.0:
					bounce(g, next)
					break
				land(Vector2i(fly_pos[g]), kind)
				drop_grain(g)
				break
			fly_pos[g] = next
			if fly_kind[g] == SAND and not lit.is_empty() and melts_on(Vector2i(next)):
				drop_grain(g)
				break

func drop_grain(g: int) -> void:
	fly_kind.remove_at(g)
	fly_dir.remove_at(g)
	fly_pos.remove_at(g)
	fly_vel.remove_at(g)

func throw_grain(kind: int, at: Vector2, speed: Vector2) -> void:
	fly_kind.append(kind)
	fly_dir.append(Vector2.ZERO)
	fly_pos.append(at)
	fly_vel.append(speed)

# Glances off, losing most of its speed. It can't shove you any more after that.
func bounce(g: int, into: Vector2) -> void:
	var speed := fly_vel[g]
	var from := fly_pos[g]
	if int(into.x) != int(from.x) and cells[int(from.y) * W + int(into.x)] != EMPTY:
		speed.x *= -1.0
	else:
		speed.y *= -1.0
	fly_vel[g] = speed * randf_range(0.18, 0.38) + Vector2(randf_range(-22.0, 22.0), randf_range(-30.0, 0.0))
	fly_dir[g] = Vector2.ZERO

# Turn a flying grain back into real sand, without ever losing any.
func land(c: Vector2i, grain: int) -> void:
	var i := c.y * W + c.x
	if grain == WET:
		var anchored: PackedInt32Array = sleepers().anchored
		i = SandCore.splat(cells, anchored, W, i)
		for next: int in [i - 1, i + 1, i - W, i + W]:
			if is_hard(cells[next]) and absi(next - i) == 1:
				anchored[i] = next % W
			elif cells[next] == WET and anchored[next] >= 0 and anchored[i] < 0:
				anchored[i] = anchored[next]
	# Settle on top of whatever is here; if stone is in the way, squeeze in nearby.
	var free := i
	while cells[free] != EMPTY and not is_hard(cells[free]):
		free -= W
	if is_hard(cells[free]):
		free = SandCore.nearest_gap(cells, W, i)
	if free < 0:
		pocket(grain, 1)  # packed solid, so you keep it
		return
	cells[free] = cells[i]
	cells[i] = grain

# --- Simulation ---
# One tick for every grain and drop in the room. The work is done in native/sand.c,
# because there can be tens of thousands of them.
func step_sim() -> void:
	flip = not flip
	var fresh: bool = quiet_for_room().is_empty()
	quiet = sleepers()
	var state := PackedInt32Array()
	state.resize(State.COUNT)
	state[State.WIDTH] = W
	state[State.HEIGHT] = H
	state[State.FLIP] = int(flip)
	state[State.FRESH] = int(fresh)
	state[State.NOW] = quiet.now
	state[State.TICKS] = ticks
	state[State.X] = pos.x
	state[State.Y] = pos.y
	state[State.FLYING] = fly_pos.size()
	var veils := PackedInt32Array()
	if use_map:
		for veil: Rect2i in here.veils:
			veils.append_array([veil.position.x, veil.position.y, veil.size.x, veil.size.y])
	SandCore.tick(cells, quiet.before, quiet.still, quiet.awake, quiet.busy, quiet.loud, quiet.fall,
			quiet.anchored, hops, state, veils)
	quiet.now = state[State.NOW]
	ticks = state[State.TICKS]
	pos.y = state[State.Y]   # a slipping ledge takes you down with it
	# Grains that hit the ground hard jump back into the air.
	for k in range(0, state[State.HOPS] * 5, 5):
		fly_kind.append(int(hops[k]))
		fly_dir.append(Vector2.ZERO)
		fly_pos.append(Vector2(hops[k + 1], hops[k + 2]))
		fly_vel.append(Vector2(hops[k + 3], hops[k + 4]))

func quiet_for_room() -> Dictionary:
	var known: Dictionary = here.get("quiet", {}) if use_map else quiet
	return known if not known.is_empty() and known.before.size() == cells.size() else {}

# What sand.c remembers about this room from one tick to the next, mostly which parts of
# it have stopped moving. Those are skipped until something near them changes again.
func sleepers() -> Dictionary:
	var known := quiet_for_room()
	if not known.is_empty():
		return known
	@warning_ignore("integer_division")
	var patches := (W + PATCH - 1) / PATCH
	known = {"now": 0, "patches": patches, "before": cells.duplicate()}
	known.still = PackedByteArray()      # for every row: ticks since it last changed
	known.still.resize(H)
	known.loud = PackedByteArray()       # rows with something in them to look at
	known.loud.resize(H)
	known.loud.fill(1)
	known.awake = PackedInt32Array()     # for every patch: the tick it can go to sleep
	known.awake.resize(H * patches)
	known.awake.fill(REST)
	known.busy = PackedByteArray()       # and whether it can sleep at all
	known.busy.resize(H * patches)
	known.fall = PackedByteArray()       # how far each grain has fallen so far
	known.fall.resize(W * H)
	known.anchored = PackedInt32Array()  # wet cells joined to a wall: that wall's x (or -1)
	known.anchored.resize(W * H)
	known.anchored.fill(-1)
	here.quiet = known
	return known

# Lifts one cell out of the world and sends it flying. It lands again as itself.
func toss(i: int, speed: Vector2) -> void:
	fly_kind.append(cells[i])
	fly_dir.append(Vector2.ZERO)
	@warning_ignore("integer_division")
	fly_pos.append(Vector2(i % W + 0.5, i / W - 0.5))
	fly_vel.append(speed)
	cells[i] = EMPTY

# You dropped into water, or landed hard on sand: some of it flies up around you.
func splash(kind: int, count: int, power: float) -> void:
	for k in count * 3:
		var x := pos.x + randi_range(-6, PW + 5)
		if count <= 0:
			return
		if x < 2 or x >= W - 2 or (kind == SAND and x >= pos.x and x < pos.x + PW):
			continue
		for y in range(maxi(pos.y - 2, 2), mini(pos.y + PH + 4, H - 2)):
			var i := y * W + x
			if cells[i] == EMPTY:
				continue
			if cells[i] == kind and cells[i - W] == EMPTY:
				toss(i, Vector2((x - pos.x - PW / 2.0) * 5.0 + randf_range(-12.0, 12.0), -randf_range(0.4, 1.0) * power))
				count -= 1
			break

# --- Heat: a sunbeam squeezed through a lens dries wet sand and melts dry sand ---
# Follows each ray down from the lens and off the mirror. Air, water and glass
# let it through; anything else stops it there and gets hot.
func shine() -> void:
	lit.clear()
	for i: int in cooling.keys():
		cooling[i] -= 1
		if cooling[i] <= 0:
			cooling.erase(i)
	if here.beams.is_empty():
		return
	var hot := {}
	for beam: Dictionary in here.beams:
		for ray in int(beam.wide):
			var x: int = beam.lens.x + ray
			var y: int = beam.lens.y
			var step := Vector2i.DOWN
			while x > 0 and x < W - 1 and y < H - 1:
				var i := y * W + x
				var mat := cells[i]
				if mat == SAND and step == Vector2i.LEFT and cells[i + W] == EMPTY:
					# Sand dropping through the beam melts on just like flying sand does.
					cells[i] = EMPTY
					lit[i] = true
					if melts_on(Vector2i(x, y)):
						mat = EMPTY
					else:
						cells[i] = SAND
						lit.erase(i)
				if mat != EMPTY and mat != WATER and mat != GLASS:
					if is_grain(mat):
						hot[i] = int(heat.get(i, 0)) + 1
					break
				if step == Vector2i.DOWN and y == int(beam.mirror) + ray:
					step = Vector2i.LEFT  # the mirror leans, so every ray turns on its own row
				lit[i] = step == Vector2i.LEFT
				x += step.x
				y += step.y
	heat = hot
	for i: int in hot:
		if cells[i] == WET and hot[i] >= DRY_TICKS:
			cells[i] = SAND
			heat.erase(i)
		elif cells[i] == SAND and hot[i] >= MELT_TICKS:
			heat.erase(i)
			make_glass(i)

# Dry sand flying through the beam melts onto the end of any stone or glass near by.
# Only past the mirror, or glass would pile up in the upright part and wall you off.
func melts_on(at: Vector2i) -> bool:
	var i := at.y * W + at.x
	if not lit.get(i, false):
		return false
	# Of the rows of light here, fill the one that's furthest behind, so a bridge
	# grows as thick as the beam and with a flat end.
	var spot := -1
	var furthest := 0
	for row in range(-4, 5):
		var from := i + row * W
		if not lit.get(from, false) or cells[from] != EMPTY:
			continue
		for k in range(1, GLASS_REACH + 1):
			var left := is_hard(cells[from - k])
			if left or is_hard(cells[from + k]):
				if k > furthest:
					furthest = k
					spot = from - k + 1 if left else from + k - 1
				break
	return spot >= 0 and cells[spot] == EMPTY and make_glass(spot)

func make_glass(i: int) -> bool:
	@warning_ignore("integer_division")
	var at := Vector2i(i % W, i / W)
	if Rect2i(pos, Vector2i(PW, PH)).has_point(at):
		return false  # never around you
	cells[i] = GLASS
	cooling[i] = COOL_TICKS
	if randf() < 0.25:
		feathers.append({"at": Vector2(at), "vel": Vector2(randf_range(-25, 25), randf_range(-50, -10)),
			"time": randf_range(0.2, 0.5), "color": Color("ffd070")})
	return true

func is_hard(mat: int) -> bool:
	return mat == STONE or mat == GLASS or mat == ROCK or mat == WOOD or mat == OBSIDIAN

# Something a portal can stick to.
func is_wall(mat: int) -> bool:
	return mat == STONE or mat == ROCK or mat == OBSIDIAN

# Runs, floats or drifts, and you can move through it.
func is_fluid(mat: int) -> bool:
	return mat == WATER or (mat >= OIL and mat <= STEAM) or mat == MELT

# --- The test room: a place to try things, away from the main level ---
func testing() -> bool:
	return not main_level.is_empty()

const KEPT: Array[String] = ["rooms", "room", "pos", "entry", "has_sticky", "stuck_once", "can_charge", "charged_once", "can_step", "stepped_once", "has_map", "tank", "tank_wet",
	"tank_water", "stuff", "shoot_kind", "kind_before", "placed", "placed_at", "placed_dir", "placed_room", "won"]

func go_testing(at: Vector2i) -> void:
	if death != null or unlock != null or rings.busy():
		return
	stop_intro()
	settle_far()
	for g in fly_pos.size():
		land(Vector2i(fly_pos[g]), fly_kind[g])
	clear_grains()
	here.cells = cells.duplicate()
	for what in KEPT:
		main_level[what] = get(what)
	main_level.caught = caught.duplicate()
	rooms = {}
	placed = false
	for what: String in ["has_sticky", "stuck_once", "can_charge", "charged_once", "can_step", "stepped_once", "has_map"]:
		set(what, true)
	open_test(at)

func open_test(at: Vector2i) -> void:
	if rooms.has(room):   # coming from the other one
		here.cells = cells.duplicate()
	entry = map.arrive(at)
	placed = false
	bolt = NO_BOLT
	map_open = false
	feathers.clear()
	load_room(at)
	build_room()
	message_time = 0.0
	if at == Map.TEST_ROOM:
		message = "Shoot dry sand into the sunbeam"
		message_time = 6.0

func stop_testing() -> void:
	clear_grains()
	feathers.clear()
	heat.clear()
	cooling.clear()
	lit.clear()
	bolt = NO_BOLT
	map_open = false
	for what in KEPT:
		set(what, main_level[what])
	caught.assign(main_level.caught)
	main_level = {}
	vel = Vector2.ZERO
	rem = Vector2.ZERO
	out_open = 0.0
	load_room(room)

func is_grain(mat: int) -> bool:
	return mat == SAND or mat == WET

func is_open(i: int) -> bool:
	return cells[i] == EMPTY or is_fluid(cells[i]) or cells[i] == VINE

# --- Player: moves one pixel at a time against the grid ---
func hits_stone(p: Vector2i) -> bool:
	for y in PH:
		for x in PW:
			var mat := cells[(p.y + y) * W + p.x + x]
			if (mat == STONE or mat == GLASS or mat == ROCK or mat == WOOD or mat == OBSIDIAN) and not in_veil(p.x + x, p.y + y):
				return true
	return false

func sand_in_row(y: int) -> bool:
	var count := 0
	for x in PW:
		if is_grain(cells[y * W + pos.x + x]):
			count += 1
	return count >= 3

# Deep sand is a wall; shallow sand can be walked over.
func hits_sand_wall(dx: int) -> bool:
	var x := pos.x + (PW if dx > 0 else -1)
	var count := 0
	for y in PH - STEP_HEIGHT:
		if is_grain(cells[(pos.y + y) * W + x]):
			count += 1
	return count >= 3

# Wet sand is firm enough to bump your head on.
func hits_wet_roof() -> bool:
	var count := 0
	for x in PW:
		if cells[(pos.y - 1) * W + pos.x + x] == WET:
			count += 1
	return count >= 3

func on_ground() -> bool:
	if flying:
		return false
	return hits_stone(pos + Vector2i.DOWN) or sand_in_row(pos.y + PH) or on_ledge()

# Ledges only hold you up from above, and not while you press down.
func on_ledge() -> bool:
	if not use_map or controls.down():
		return false
	for ledge: Rect2i in here.ledges:
		if pos.y + PH == ledge.position.y and pos.x < ledge.end.x and pos.x + PW > ledge.position.x:
			return true
	return false

# A small lip in the way? Go up and over it, if there's room for your head.
func step_over(dx: int) -> bool:
	var from := pos
	for up in STEP_UP:
		if pos.y <= 0 or hits_stone(pos + Vector2i.UP) or hits_wet_roof():
			break
		pos.y -= 1
		if not hits_stone(pos + Vector2i(dx, 0)) and not hits_sand_wall(dx):
			pos.x += dx
			return true
	pos = from
	return false

# Running off a small lip keeps your feet on the ground instead of dropping you.
func step_down() -> void:
	var from := pos
	for down in STEP_UP + 1:
		if on_ground():
			return
		if pos.y + PH + 1 >= H:
			break
		pos.y += 1
	pos = from

# Arrow keys or WASD.
func walk_input() -> float:
	return controls.walk()

func jump_held() -> bool:
	return controls.jump()

func jump_pressed() -> bool:
	return jump_held() and not jump_was_held

var pinned := 0.0            # how long magic has held you against a roof
const CLIMB_OUT := 178.0     # how hard you jump from the surface of water
func move_player(dt: float) -> void:
	# Rise out of sand; this also lets you walk up piles.
	if sand_in_row(pos.y + PH - 1) and not hits_stone(pos + Vector2i.UP) \
			and not hits_wet_roof():
		pos.y -= 1

	@warning_ignore("integer_division")
	var within := cells[(pos.y + PH / 2) * W + pos.x + PW / 2]
	var wet := within == WATER or within == OIL
	var lifted := within == AETHER   # it falls up, and takes you along
	if wet and not was_wet and vel.y > 60.0:
		splash(within, 14, 60.0 + vel.y * 0.45)
	was_wet = wet
	coyote = 0.1 if on_ground() or wet or lifted else coyote - dt
	jump_buffer = 0.1 if jump_pressed() else jump_buffer - dt

	var speed := 50.0 if wet else 90.0
	# Launched faster than you can run? Then you glide instead of stopping dead.
	var launched := in_stream or absf(vel.x) > speed + 5.0
	var drag := LAUNCH_DRAG if launched else 700.0
	if kicked and launched and (walk_input() * vel.x < 0.0 or (on_ground() and vel.y >= 0.0)):
		drag = KICK_BRAKE
	vel.x = move_toward(vel.x, walk_input() * speed + recoil, drag * dt)
	vel.y = minf(vel.y + (200.0 if wet else 600.0) * dt, 40.0 if wet else 240.0)
	if lifted:
		var sinking := controls.down()
		vel.y = move_toward(minf(vel.y, 90.0), 60.0 if sinking else -78.0, 900.0 * dt)
		# Stuck under something? Show how to get down.
		pinned = pinned + dt if hits_stone(pos + Vector2i.UP) else 0.0
		if use_map and pinned > 1.5:
			show_tip("S", 0.3)
	else:
		pinned = 0.0
	# While you stir your pocket, its pull holds you up for a moment.
	if stir > 0.1 and not on_ground() and hang < HANG_TIME:
		hang += dt
		vel.y = minf(vel.y, 22.0)
	elif on_ground():
		hang = 0.0
	if jump_buffer > 0.0 and coyote > 0.0:
		# With your head above water you can heave yourself out, over the rim.
		var surfaced := not is_fluid(cells[(pos.y + 1) * W + pos.x + PW / 2])
		vel.y = (-CLIMB_OUT if surfaced else -110.0) if wet else -210.0
		jump_buffer = 0.0
		coyote = 0.0
	if kicked and vel.y >= 0.0 and not launched:
		kicked = false
	# Letting go of jump early makes a jump shorter, but not a kick.
	if jump_was_held and not jump_held() and vel.y < 0.0 and not kicked:
		vel.y *= 0.5
	jump_was_held = jump_held()

	rem += vel * dt
	var steps := Vector2i(rem)
	rem -= Vector2(steps)
	var walking := vel.y >= 0.0 and on_ground()
	for k in absi(steps.x):
		var next := pos + Vector2i(signi(steps.x), 0)
		if hits_stone(next) or hits_sand_wall(signi(steps.x)):
			if walking and step_over(signi(steps.x)):
				continue
			vel.x = 0.0
			break
		pos = next
		if leaving() != Vector2i.ZERO:
			return
		if walking:
			step_down()
	for k in absi(steps.y):
		var next := pos + Vector2i(0, signi(steps.y))
		if hits_stone(next) or (steps.y > 0 and on_ground()) \
				or (steps.y < 0 and hits_wet_roof()):
			if vel.y > 170.0 and sand_in_row(pos.y + PH):
				splash(SAND, 7, vel.y * 0.28)
			vel.y = 0.0
			break
		pos = next
		if leaving() != Vector2i.ZERO:
			return

# --- Flying through walls, for testing: type  fly  in the terminal ---
const FLY_SPEED := 170.0     # pixels a second
const FLY_FAST := 480.0      # and with Shift held
func fly(on: bool) -> void:
	flying = on
	vel = Vector2.ZERO
	rem = Vector2.ZERO
	recoil = 0.0
	kicked = false
	ride = null
	passing = null
	if not on:
		pos = nearest_room(pos)

func fly_about(dt: float) -> void:
	vel = controls.fly() * (FLY_FAST if controls.hurry() else FLY_SPEED)
	rem += vel * dt
	var steps := Vector2i(rem)
	rem -= Vector2(steps)
	jump_was_held = true
	pos = (pos + steps).clamp(Vector2i(2, 2), Vector2i(W - PW - 2, H - PH - 3))   # the edges lead to the next room

# The closest spot where you're not inside a wall.
func nearest_room(from: Vector2i) -> Vector2i:
	var inside := Rect2i(4, 4, W - PW - 7, H - PH - 8)
	for far in maxi(W, H):
		for k in range(-far, far + 1):
			for spot: Vector2i in [from + Vector2i(k, -far), from + Vector2i(k, far), from + Vector2i(-far, k), from + Vector2i(far, k)]:
				if inside.has_point(spot) and not hits_stone(spot):
					return spot
	return map.arrive(room)

# --- Hands: just for looks, they never change what the portals do ---
# One hand works the sucking portal, the other the shooting one. Each takes its
# portal's color only while it's using it.
func move_hands(dir: Vector2, sucking: bool, shooting: bool) -> void:
	# At rest they hang by your sides, swing as you walk and lift as you jump.
	var swing := 0.0
	var lift := 0.0
	if not on_ground():
		lift = 3.0
	elif absf(vel.x) > 5.0:
		swing = sin(ticks * 0.35) * 2.0
	var in_goal := Vector2(-4.5 + swing, 3.0 - lift)
	var out_goal := Vector2(4.5 - swing, 3.0 - lift)
	@warning_ignore("integer_division")
	var beat := float(ticks / 3 % 2)
	if sucking:
		# Tugs back toward you while something is coming in.
		in_goal = reach(dir, HAND_REACH - (2.0 * beat if not pulled.is_empty() else 0.0))
	if shooting or place_held:
		# Points at the portal you left somewhere, unless you're picking a new spot.
		var out := dir if place_held else (portal_at() - mouth()).normalized() if placed else out_dir
		var length := HAND_REACH
		if not placed and not place_held:
			length = clampf(mouth().distance_to(out_at) - 2.0, 2.0, HAND_REACH)
		out_goal = reach(out, length - (1.5 * beat if firing else 0.0))  # shakes as it fires
		if sucking and in_goal.distance_to(out_goal) < 4.0:
			# Both pointing the same way: hold them side by side.
			in_goal -= dir.orthogonal() * 2.0
			out_goal += dir.orthogonal() * 2.0
	if bolt == BOLT_BACK and not shooting and not place_held:
		out_goal = reach((bolt_at - mouth()).normalized(), HAND_REACH)  # reaches out to catch it
	# Always bobbing a little, out of step with each other.
	in_goal.y += sin(ticks * 0.1) * 0.8
	out_goal.y += sin(ticks * 0.1 + 2.0) * 0.8
	in_glow = move_toward(in_glow, float(sucking), 1.0 / PORTAL_TICKS)
	out_glow = move_toward(out_glow, float(firing or flowing or place_held or catching), 1.0 / PORTAL_TICKS)
	in_hand = in_hand.lerp(in_goal, HAND_SPEED)
	out_hand = out_hand.lerp(out_goal, HAND_SPEED)

# Where the placed portal is from here, even if that's off the screen.
func portal_at() -> Vector2:
	return placed_at + Vector2(map.place(placed_room).position - map.place(room).position) if away() else placed_at

# Stretch a hand out this way, but not into stone.
func reach(dir: Vector2, length: float) -> Vector2:
	var k := 3.0
	while k < length and not is_hard(material(mouth() + dir * (k + 1.0))):
		k += 1.0
	return dir * minf(k, length)

# While Q is held: a flashing outline where the portal will go, or a red X.
func draw_placement(dir: Vector2) -> void:
	var found := find_surface(dir)
	if found.is_empty():
		var at := aim_hit(dir)
		for k in range(-2, 3):
			pen.draw_rect(Rect2((at + Vector2(k, k)).floor(), Vector2.ONE), Color("ff5050"))
			pen.draw_rect(Rect2((at + Vector2(k, -k)).floor(), Vector2.ONE), Color("ff5050"))
		return
	var spot: Vector2 = found[0]
	var facing: Vector2 = found[1]
	for k in range(-5, 6):
		@warning_ignore("integer_division")
		if (k + ticks / 6) % 2 == 0:
			pen.draw_rect(Rect2((spot + facing.orthogonal() * k).floor(), Vector2.ONE), Color.WHITE)
			pen.draw_rect(Rect2((spot + facing + facing.orthogonal() * k).floor(), Vector2.ONE), OUT_COLOR)

func draw_aim() -> void:
	var dir := (aim_point() - mouth()).normalized()
	if place_held:
		draw_placement(dir)
	# Dots show where a placed portal will shoot, ending in a cross. There's no
	# line while the portal is in your hand, to keep the screen clear.
	elif placed and not away():
		var path := bird_path() if shoot_kind == BIRD else spit_path(placed_dir, placed_at)
		var color := COLORS[shoot_kind].lightened(0.3)
		if pocket_empty() and not flowing:
			color = EMPTY_COLOR  # nothing to shoot
		for k in range(1, path.size() - 1, 3):
			pen.draw_rect(Rect2(path[k].floor(), Vector2.ONE), Color(color.darkened(0.15), 0.85))
		var end := path[path.size() - 1].floor()
		pen.draw_rect(Rect2(end - Vector2(2, 0), Vector2(5, 1)), color)
		pen.draw_rect(Rect2(end - Vector2(0, 2), Vector2(1, 5)), color)

# Birds fly dead straight, unlike sand.
func bird_path() -> PackedVector2Array:
	var path := PackedVector2Array([placed_at])
	var at := placed_at
	for k in 200:
		at += placed_dir * 2.0
		if is_hard(material(at)) or is_grain(material(at)):
			break
		path.append(at)
	return path

# Your mouse cursor: a tiny violet gem with a bright heart. Four sparks appear
# around it when there's something in reach that way to suck up, and snap inward
# while you're sucking. It turns cyan while you use the cyan portal.
func draw_cursor() -> void:
	var target := gulp_target((aim_point() - mouth()).normalized())
	var aimed := cells[target.y * W + target.x]
	var hit := (is_grain(aimed) or is_fluid(aimed)) and tank < TANK_MAX and caught.is_empty()
	var sucking := in_open > 0.0
	var color := OUT_COLOR if (firing or place_held or catching) and not sucking else IN_COLOR.lightened(0.2)
	var at := aim_point().floor()
	for y in range(-3, 4):
		for x in range(-3, 4):
			var d := absi(x) + absi(y)
			if d <= 3:  # dark edge, so it shows up on sand too
				# Lit from the top left, like a cut gem.
				var shade := VOID_COLOR if d == 3 else color.lightened(0.35) if x + y < 0 else color.darkened(0.25)
				pen.draw_rect(Rect2(at + Vector2(x, y), Vector2.ONE), shade)
	pen.draw_rect(Rect2(at, Vector2.ONE), Color.WHITE)
	if hit or sucking:
		@warning_ignore("integer_division")
		var out := 4 + (ticks / 4 % 2 if sucking else 1)
		for way: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			pen.draw_rect(Rect2(at + way * out, Vector2.ONE), color.lightened(0.4))

# Keeps the mouse inside the window while you play, so you can't click out of
# the game by accident. The pause menu lets it go.
func hold_mouse(on: bool) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CONFINED_HIDDEN if on else Input.MOUSE_MODE_HIDDEN if controls.pad else Input.MOUSE_MODE_VISIBLE
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and save != null and title == null:
		save.write_now()   # closing the window
	# You went to another window: wait for you.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and not cheats and pause != null and title == null and not pause.visible:
		pause.open()
	# Coming back from another window: take hold of the mouse again.
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and is_inside_tree() and not get_tree().paused and title == null:
		hold_mouse(true)

func _draw() -> void:
	# A little shake when something hits hard.
	position = Vector2(randi_range(-1, 1), randi_range(-1, 1)) if shake > 0 else Vector2.ZERO
	if use_map:
		draw_map()
	if not won and gem.has_area():
		draw_rect(gem, Color("70f0c0"))
	if use_map:
		for bug in here.bugs:
			bug.draw(self)
		for thing in here.critters:
			thing.draw(self)
		for bird: Bird in here.birds:
			bird.draw()
		for f: Dictionary in feathers:
			draw_rect(Rect2(f.at.floor(), Vector2.ONE), f.color)
	pen.queue_redraw()

# Drawn over the darkness, so you never lose sight of what's in the air.
func draw_flying(on: CanvasItem) -> void:
	if here.get("boss") != null:
		here.boss.trial.draw_echo(on)
	if use_map and not testing():
		for crack: Dictionary in here.cracks:
			if crack.has("orb") and not crack.broken:
				draw_orb(on, crack)
		for line: Rect2i in here.get("forces", []):
			draw_force(on, line)
	for g in fly_pos.size():
		draw_grain(on, g)
	for k in pulled.size():
		on.draw_rect(Rect2(pulled[k].lerp(in_at, randf()).floor(), Vector2.ONE), FLYING[pulled_kind[k]])
	for comet: Dictionary in comets:
		draw_comet(on, comet)
	if piece != null and death == null:
		piece.draw(on)

# A whirling ball of everything that was in your pocket.
func draw_comet(on: CanvasItem, comet: Dictionary) -> void:
	var size := 2.5 + sqrt(comet.total) * 0.16
	for y in range(-int(size) - 1, int(size) + 2):
		for x in range(-int(size) - 1, int(size) + 2):
			var far := Vector2(x, y).length()
			if far > size + 0.3:
				continue
			var turn: float = fposmod(Vector2(x, y).angle() / TAU + far * 0.09 - comet.time * 3.0, 1.0) * comet.total
			var kind := SAND
			for k in LOOSE:
				turn -= comet.load[k]
				kind = k
				if turn <= 0.0:
					break
			var color: Color = FLYING[kind].lightened(0.35 if far < size * 0.4 else 0.0)
			if far > size - 1.0:
				color = OUT_COLOR.lerp(color, 0.35)
			on.draw_rect(Rect2((comet.at + Vector2(x, y)).floor(), Vector2.ONE), color)

# Bright in the air, with a short tail, so you can follow it in the dark.
func draw_grain(on: CanvasItem, g: int) -> void:
	var hue: Color = FLYING[fly_kind[g]]
	on.draw_rect(Rect2((fly_pos[g] - fly_vel[g].limit_length(150.0) / 75.0).floor(), Vector2.ONE), Color(hue.darkened(0.25), 0.7))
	on.draw_rect(Rect2(fly_pos[g].floor(), Vector2.ONE), hue.lightened(0.45) if g % 4 == 0 else hue)

func draw_hud() -> void:
	if title != null:
		return
	if intro != null:
		pen.draw_rect(Rect2(Vector2(-4, -4), Vector2(SCREEN) + Vector2(8, 8)), Color(0.02, 0.01, 0.02, intro.dark()))
		return
	in_world(true)
	if use_map and pickup_here():
		draw_gift()
	if not won and death == null and unlock == null and ending == null and not rings.going():
		draw_aim()
		if tip_time > 0.0:
			draw_tip()
	if ending != null:
		ending.draw()
	if ride != null and passing == null:
		ride.draw(pen)
	if swallowed != null:
		swallowed.draw()
	if passing != null:
		passing.draw()
	if death != null:
		death.draw()
	in_world(false)
	if use_map:
		if message_time > 0.0 and not get_tree().paused and not map_open and not won and unlock == null and ending == null:
			var clear := minf(message_time, 1.0)
			Look.write(pen, Vector2(0, 21), message, SCREEN.x, 11, Color(Look.INK, clear))
			Look.flourish(pen, Vector2(SCREEN.x / 2.0, 28), 46, clear)
	if unlock != null:
		in_world(true)
		unlock.draw()
		in_world(false)
	if rings.going():
		in_world(true)
		rings.draw_going()
		in_world(false)
	if map_open:
		atlas.draw(pen)
	if caught_time > 0.0:
		Look.write(pen, Vector2(0, 40), "Caught!", SCREEN.x, 16)
	if won:
		Look.write(pen, Vector2(0, 44), "You got through!", SCREEN.x, 16)
	if not get_tree().paused and death == null and unlock == null and ending == null and not rings.going():
		in_world(true)
		draw_cursor()
		in_world(false)

# Text and meters stay put on the screen. This is for drawing at a spot in the room.
func in_world(on: bool) -> void:
	pen.draw_set_transform(-Vector2(view) if on else Vector2.ZERO)

