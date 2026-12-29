# The opening: wind over the dunes, and a bit of red cloth sticking out of the sand.
# Then the sand moves. You dig yourself out, shake it off, and look round.
# Jump or click skips it.
extends Node2D

const Biome := preload("res://biome.gd")

# Try changing these! (60 ticks = one second)
const STILL := 150          # nothing but wind
const STIRS := 70           # something moves down there
const RISE := 46            # climbing out
const SHAKE_OFF := 30
const LOOK_ROUND := 80
const FADE_IN := 90
const DEEP := 13.0          # how far down you lie
enum { BURIED, STIRRING, RISING, SHAKING, LOOKING }

var world
var part := BURIED
var time := 0        # ticks since this part began
var age := 0
var floor_y := 0
var spin := 0.0      # kept for hero.gd: how far you're turned over
var lift := DEEP     # how far below your real place you're drawn
var look := Vector2(40, 8)

func _init(the_world) -> void:
	world = the_world

func _ready() -> void:
	world.pos = world.map.start()
	while not world.on_ground() and world.pos.y < world.H - 30:
		world.pos.y += 1
	while world.sand_in_row(world.pos.y + world.PH - 1):
		world.pos.y -= 1
	floor_y = world.pos.y
	world.camera.cut()

func dust(count: int, power: float, up: float) -> void:
	for k in count:
		world.feathers.append({"at": Vector2(world.pos) + Vector2(4 + randf_range(-7, 7), 13),
			"vel": Vector2(randf_range(-power, power), randf_range(-up, 0.0)),
			"time": randf_range(0.3, 0.9), "color": Biome.SAND[randi() % 4]})

# Returns true once you're back in control.
func update(_dt: float, skip: bool) -> bool:
	time += 1
	age += 1
	if skip and age > 10:
		return true
	world.vel = Vector2.ZERO
	world.in_hand = Vector2(-4.5, 3.0)
	world.out_hand = Vector2(4.5, 3.0)
	match part:
		BURIED:
			if time > STILL:
				next(STIRRING)
		STIRRING:
			# Two heaves.
			var heave := maxf(sin(time / float(STIRS) * TAU * 2.0 - 1.0), 0.0)
			lift = DEEP - 3.0 * heave
			if heave > 0.5 and time % 3 == 0:
				dust(3, 22.0, 34.0)
			if time > STIRS:
				next(RISING)
		RISING:
			var up := smoothstep(0.0, 1.0, time / float(RISE))
			lift = roundf(DEEP * (1.0 - up))
			world.in_hand = Vector2(-7.0, 1.0 - 6.0 * sin(up * PI))
			world.out_hand = Vector2(7.0, 1.0 - 6.0 * sin(up * PI + 0.5))
			if time % 2 == 0:
				dust(4, 50.0, 70.0)
			if time == 4 or time == 20:
				world.splash(world.SAND, 9, 70.0)
			if time > RISE:
				next(SHAKING)
		SHAKING:
			# Side to side, like a wet dog.
			look = Vector2(40 if time / 5 % 2 == 0 else -40, 0)
			world.in_hand.x += 1.5 if time / 5 % 2 == 0 else -1.5
			if time % 4 == 0:
				dust(6, 70.0, 60.0)
			if time > SHAKE_OFF:
				next(LOOKING)
		LOOKING:
			if time == 46:
				world.camera.side = 1.0
			look = Vector2(-40, -6) if time < 26 else Vector2(40, 0) if time < 46 else Vector2(40, -34)
			if time > LOOK_ROUND:
				return true
	world.camera.update()
	return false

func next(what: int) -> void:
	part = what
	time = 0

func behind_sand() -> bool:
	return part <= RISING

func falling() -> bool:
	return false

func eyes_shut() -> bool:
	return part < RISING or part == RISING and time < 26

# How black the screen still is.
func dark() -> float:
	return clampf(1.0 - float(age - 20) / FADE_IN, 0.0, 1.0)
