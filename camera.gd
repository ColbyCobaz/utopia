# How the screen moves through rooms bigger than itself. Press C in the game to
# try the styles. A room that fits on one screen never scrolls.
extends RefCounted

enum { FOLLOW, STEADY, SCREENS, AIM }
const NAMES := {
	FOLLOW: "Camera 1: looks ahead of you",
	STEADY: "Camera 2: you stay in the middle",
	SCREENS: "Camera 3: one screen at a time",
	AIM: "Camera 4: leans toward your aim"}

# Try changing these!
const EASE := 0.09          # how quickly it catches up (1 = instantly)
const RIDE_EASE := 0.22     # same, while you're the ball
const PASS_EASE := 0.30     # same, while you're on your way through a portal
const STEADY_EASE := 0.22   # same, for the steady one
const LOOK_AHEAD := 40.0    # how far ahead of you it looks, in pixels
const LOOK_EASE := 0.035    # how gently it swings round when you turn
const FALL_LOOK := 34.0     # how far down it looks when you're falling fast
const JUMP_ROOM := 40.0     # you can go this far above the ground before it follows you up
const BOSS_PULL := 0.35     # in a boss fight: how far it moves toward her, to keep you both in view
const BOSS_HIGH := 44.0     # in a boss fight: how far above you it looks, so you see the ceiling
const GAZE_AFTER := 70      # stand still this long (in ticks) somewhere grand, and it looks up
const AIM_LEAN := 0.28      # how much your aim pulls it (0 = not at all)

var world
var style := FOLLOW
var at := Vector2.ZERO      # the corner of the screen, before rounding
var ahead := 0.0
var falling := 0.0
var side := 1.0
var ground := 0.0           # the height you last stood at
var was := Vector2.ZERO
var cutting := true
var still := 0              # how long you've been standing about

func _init(the_world) -> void:
	world = the_world

# Jump straight to you next time, instead of gliding there.
func cut() -> void:
	cutting = true

func next_style() -> String:
	style = (style + 1) % NAMES.size()
	return NAMES[style]

func update() -> void:
	var you: Vector2 = Vector2(world.pos) + Vector2(world.PW, world.PH) / 2.0 if world.passing == null else world.passing.middle()
	if you.distance_to(was) > 40.0:
		cutting = true
	was = you
	if absf(world.vel.x) > 20.0:
		side = signf(world.vel.x)
	# Hops don't move it up and down: it follows the ground you stand on, until
	# you get well above that or drop below it.
	if cutting or world.on_ground():
		ground = you.y
	ground = clampf(ground, you.y - 8.0, you.y + JUMP_ROOM)
	ahead = lerpf(ahead, side * LOOK_AHEAD, 1.0 if cutting else LOOK_EASE)
	falling = lerpf(falling, FALL_LOOK if world.vel.y > 160.0 else 0.0, 0.06)

	var screen := Vector2(world.SCREEN)
	var room := Vector2(world.W, world.H)
	var middle := you
	var ease := EASE
	match style:
		FOLLOW:
			middle = Vector2(you.x + ahead, ground - 12.0 + falling)
		STEADY:
			ease = STEADY_EASE
		SCREENS:
			# Splits the room into whole screens; they overlap if it doesn't divide evenly.
			var count := (room / screen).ceil()
			var number := (you / room * count).floor().clamp(Vector2.ZERO, count - Vector2.ONE)
			middle = number * (room - screen) / (count - Vector2.ONE).max(Vector2.ONE) + screen / 2.0
			ease = 1.0
		AIM:
			var pull: Vector2 = world.aim_point() - Vector2(world.view) - screen / 2.0
			middle = Vector2(you.x, ground - 12.0 + falling) + pull.clamp(-screen / 2.0, screen / 2.0) * AIM_LEAN
	if style == FOLLOW and world.use_map:
		for frame: Array in world.here.get("frames", []):
			if frame[0].has_point(Vector2i(you)):
				middle = middle.clamp(frame[1].position, frame[1].end)
	var boss = world.here.get("boss") if world.use_map else null
	if boss != null and boss.awake():
		middle = Vector2(lerpf(you.x, boss.goal, BOSS_PULL), ground - 12.0)
		if boss.state != boss.DEN and you.y < boss.top_of(you.x) + 4.0:
			middle.y = ground - BOSS_HIGH   # but not while you're digging for her
		ease = 0.07
		# When she stands up or winds herself round the basin, the answer is somewhere else in
		# the room: show that too.
		if boss.state == boss.SWEEP and not boss.trial.behind_her(you):
			middle.x = clampf(lerpf(you.x, boss.trial.past_her().x, 0.5), you.x - 125.0, you.x + 125.0)
		elif boss.state == boss.COIL:
			middle.x = clampf(160.0 if you.x < boss.MIDDLE else 360.0, you.x - 135.0, you.x + 135.0)
	# Stand still where there's something to see, and it slowly shows you.
	var calm: bool = world.on_ground() and absf(world.vel.x) < 5.0 and world.in_open + world.out_open < 0.1
	still = still + 1 if calm else 0
	if still > GAZE_AFTER and world.use_map:
		for sight: Array in world.here.get("sights", []):
			if sight[0].has_point(world.pos):
				middle = sight[1]
				# You stay in the picture, at the very bottom of it.
				middle.x = clampf(middle.x, you.x - screen.x * 0.33, you.x + screen.x * 0.33)
				middle.y = clampf(middle.y, you.y - screen.y * 0.40, you.y + screen.y * 0.40)
				ease = 0.018
	if world.passing != null:
		ease = PASS_EASE
	if world.ride != null:
		ease = RIDE_EASE
	if world.title != null:
		middle = world.title.view_of()
		ease = 1.0
	if world.ending != null:
		middle = Vector2(430, 170)   # there it is
		ease = 0.012
	var goal := (middle - screen / 2.0).clamp(Vector2.ZERO, room - screen)
	at = goal if cutting else at.lerp(goal, ease)
	if at.distance_to(goal) < 0.3:
		at = goal
	cutting = false
	show_at(at.clamp(Vector2.ZERO, room - screen))

# Puts the corner of the screen here.
func show_at(corner: Vector2) -> void:
	at = corner
	world.view = Vector2i(at.round())
	if world.is_inside_tree():
		world.get_viewport().canvas_transform = Transform2D(0.0, -Vector2(world.view))
	if world.pen != world:
		world.pen.position = world.view
