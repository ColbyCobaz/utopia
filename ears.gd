# Everything you hear. It mostly just watches the game, and plays something when
# something changes. The sounds are the .wav files in sounds/ (see make_sounds.py there).
# To swap one, put your own .wav with the same name in that folder.
extends Node2D

# How loud each one plays, in decibels: -6 is half as loud. Anything not listed is -8.
const LOUD := {
	"step_sand": -22, "step_stone": -23, "step_wet": -19, "jump": -23, "land": -15, "land_sand": -15, "splash": -11,
	"hurt": -3, "recover": -13, "tear": -5, "snap": -4, "pour_back": -8,
	"throw": -12, "stick": -10, "recall": -13, "caught": -14, "switch": -14, "empty": -18, "gulp": -6, "launch": -4, "ready": -13,
	"blast": -2, "blast_fire": -1, "rubble": -4, "grind": -7, "seal": -3, "shatter": -8, "sizzle": -17,
	"shard": -8, "gem": -5, "found": -4, "rest": -9, "lit": -13,
	"caw": -8, "dive": -7, "bonk": -10, "flutter": -10, "buzz": -14, "hop": -27, "asleep": -13, "hiss": -6, "erupt": -6, "squeal": -6, "whisper": -10,
	"scream": -2, "roar": -5, "wounded": -3, "last_breath": -2, "slam": -4, "spit": -7, "creak": -10, "jelly": -10, "mend": -9,
	"drip": -24, "settle": -27, "open_map": -15, "close_map": -16, "move": -20, "pick": -16, "hush": -3, "wake": -3, "title": -5,
	# These go on and on, as loud as what's happening at the time; this is the most they get.
	"suck": -17, "grains_in": -19, "whirl": -12, "sand": -16, "water": -12, "mud": -12, "fire": -12, "lava": -9, "steam": -15, "magic": -15,
	"hum": -25, "burning": -13, "bubbling": -11, "campfire": -17, "burrow": -9, "legs": -10,
	"wind": -21, "deep": -19, "roots": -21}
const LOOPS := ["suck", "grains_in", "whirl", "sand", "water", "mud", "fire", "lava", "steam", "magic", "hum", "burrow", "legs", "wind", "deep", "roots"]
const EXTRA := {"burning": "fire", "bubbling": "lava", "campfire": "fire"}   # loops that share a file
const LOUDER := 7.0          # added to every one of those
const MOST := 26             # how many short sounds can play at once
const REACH := 420.0         # how far away you can still hear something, in pixels
const ECHO := {
	Vector2i(8, 2): 0.34,
	Vector2i(8, 3): 0.22,
	Vector2i(8, 4): 0.26,
	Vector2i(6, 2): 0.24,
	Vector2i(7, 2): 0.36,
	Vector2i(6, 1): 0.28,
	Vector2i(7, 1): 0.22,
	Vector2i(6, 3): 0.32,
	Vector2i(7, 3): 0.30,
	Vector2i(6, 4): 0.32,
	Vector2i(7, 4): 0.36,
	Vector2i(1, 1): 0.04, Vector2i(1, 2): 0.30, Vector2i(2, 2): 0.22, Vector2i(3, 2): 0.30,
	Vector2i(5, 2): 0.26, Vector2i(5, 3): 0.32, Vector2i(1, 3): 0.20, Vector2i(3, 1): 0.22, Vector2i(4, 1): 0.05}
const AIR := {Vector2i(1, 1): "wind", Vector2i(4, 1): "wind", Vector2i(1, 3): "roots"}   # everywhere else: "deep"
const SETTINGS := "user://settings.cfg"

var world
var files := {}              # name -> all its versions
var last_one := {}           # name -> which version played last
var last_time := {}          # name -> when
var voices: Array[AudioStreamPlayer2D] = []
var flat: Array[AudioStreamPlayer] = []   # for sounds that aren't anywhere
var going := {}              # loops: name -> player
var level := {}              # loops: name -> how loud it is now, 0 to 1
var volume := 0.8
var ticks := 0

# What things were like a moment ago.
var room := Vector2i(-9, -9)
var was := {}
const YOURS := ["death", "map", "bolt", "safe", "wounded", "pieces_lost", "kind", "caught", "spit", "tight", "unlock", "gem", "travel"]   # kept between rooms
var creatures := {}          # each creature -> what it was doing
var stride := 0.0
var fall := 0.0
var fires := 0.0
var lavas := 0.0
var fire_at := Vector2.ZERO
var lava_at := Vector2.ZERO

func _init(the_world) -> void:
	world = the_world

func _ready() -> void:
	make_buses()
	for file in DirAccess.get_files_at("res://sounds"):
		var name_of := file.trim_suffix(".import")
		if name_of.ends_with(".wav") and not files.has(name_of):
			files[name_of] = null
	var sorted := files.keys()
	files = {}
	for file: String in sorted:
		var stream := read(file)
		if stream == null:
			continue
		var sound_name := file.trim_suffix(".wav")
		if not sound_name in LOOPS:
			sound_name = sound_name.rstrip("0123456789")
		else:
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_begin = 0
			stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
		if not files.has(sound_name):
			files[sound_name] = []
		files[sound_name].append(stream)
	for k in MOST:
		var one := AudioStreamPlayer2D.new()
		one.bus = "World"
		one.max_distance = REACH
		one.attenuation = 1.6
		one.panning_strength = 1.3
		add_child(one)
		voices.append(one)
	for k in 6:
		var one := AudioStreamPlayer.new()
		one.process_mode = Node.PROCESS_MODE_ALWAYS   # menus make a sound while the game is paused
		add_child(one)
		flat.append(one)
	for loop_name: String in LOOPS + EXTRA.keys():
		var source: String = EXTRA.get(loop_name, loop_name)
		if not files.has(source):
			continue
		var one := AudioStreamPlayer2D.new()
		one.stream = files[source][0]
		one.bus = "World"
		one.max_distance = REACH if loop_name not in ["wind", "deep", "roots"] else 99999.0
		one.attenuation = 1.6
		add_child(one)
		going[loop_name] = one
		level[loop_name] = 0.0
	var saved := ConfigFile.new()
	if world.save.file != "" and saved.load(SETTINGS) == OK:
		volume = clampf(float(saved.get_value("sound", "volume", volume)), 0.0, 1.0)
	set_volume(volume)

func read(file: String) -> AudioStreamWAV:
	var path := "res://sounds/" + file
	if ResourceLoader.exists(path):   # once the Godot editor has been over it
		return load(path) as AudioStreamWAV
	return AudioStreamWAV.load_from_file(path)

# World sounds go through an echo, and go dull under water.
func make_buses() -> void:
	if AudioServer.get_bus_index("World") >= 0:
		return
	AudioServer.add_bus()
	var at := AudioServer.bus_count - 1
	AudioServer.set_bus_name(at, "World")
	AudioServer.set_bus_send(at, "Master")
	var dull := AudioEffectLowPassFilter.new()
	dull.cutoff_hz = 20000.0
	AudioServer.add_bus_effect(at, dull)
	var echo := AudioEffectReverb.new()
	echo.room_size = 0.75
	echo.damping = 0.6
	echo.hipass = 0.2
	echo.wet = 0.1
	echo.dry = 1.0
	AudioServer.add_bus_effect(at, echo)
	var roof := AudioEffectHardLimiter.new()   # however much happens at once, it never crackles
	roof.ceiling_db = -1.0
	AudioServer.add_bus_effect(0, roof)

func set_volume(to: float) -> void:
	volume = to
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume * volume, 0.0001)))
	AudioServer.set_bus_mute(0, volume <= 0.0)

# The pause menu calls this: a bit quieter each time, then off, then back to full.
func next_volume() -> void:
	set_volume(1.0 if volume <= 0.01 else maxf(snappedf(volume - 0.2, 0.2), 0.0))
	if world.save.file != "":
		var saved := ConfigFile.new()
		saved.load(SETTINGS)
		saved.set_value("sound", "volume", volume)
		saved.save(SETTINGS)
	play("pick")

# --- Playing something ---
# With a place, it comes from there. Without one, it's just there, menus included.
func play(sound_name: String, at: Variant = null, louder := 0.0, pitch := 1.0) -> void:
	if not files.has(sound_name) or ticks - last_time.get(sound_name, -99) < (0 if at == null else 3):
		return
	last_time[sound_name] = ticks
	var all: Array = files[sound_name]
	var pick := randi() % all.size()
	if pick == last_one.get(sound_name, -1):   # never the same one twice running
		pick = (pick + 1) % all.size()
	last_one[sound_name] = pick
	var one: Node = free_voice(voices if at != null else flat)
	one.stream = all[pick]
	one.volume_db = LOUD.get(sound_name, -8) + LOUDER + louder
	one.pitch_scale = pitch * (randf_range(0.95, 1.06) if at != null else 1.0)
	if at != null:
		one.position = at
	one.play()

# One that's done, or else the one that's been going longest.
func free_voice(from: Array) -> Node:
	var oldest: Node = from[0]
	for one: Node in from:
		if not one.playing:
			return one
		if one.get_playback_position() > oldest.get_playback_position():
			oldest = one
	return oldest

# A loop swells or fades toward this loudness.
func keep(loop_name: String, much: float, at: Variant = null, ease_by := 0.16, pitch := 1.0) -> void:
	if not going.has(loop_name):
		return
	var one: AudioStreamPlayer2D = going[loop_name]
	level[loop_name] = lerpf(level[loop_name], clampf(much, 0.0, 1.0), ease_by)
	if level[loop_name] < 0.012:
		level[loop_name] = 0.0 if much <= 0.0 else level[loop_name]
		if level[loop_name] == 0.0:
			if one.playing:
				one.stop()
			return
	one.volume_db = LOUD.get(loop_name, -12) + LOUDER + linear_to_db(level[loop_name])
	one.pitch_scale = lerpf(one.pitch_scale, pitch, 0.2)
	one.position = at if at != null else middle()
	if not one.playing:
		one.play(randf() * one.stream.get_length() * 0.9)

func middle() -> Vector2:
	return Vector2(world.view) + Vector2(world.SCREEN) / 2.0

# --- Listening ---
func _physics_process(_dt: float) -> void:
	ticks += 1
	var here: Dictionary = world.here if world.use_map else {}
	var moved: bool = room != world.room or not is_same(was.get("here"), here)
	if moved:
		room = world.room
		creatures.clear()
		for what: String in was.keys():
			if not what in YOURS:
				was.erase(what)
		was["here"] = here
		fires = 0.0
		lavas = 0.0
	the_air()
	scenes()
	you()
	portals()
	if not here.is_empty():
		things(here)
		animals(here)
		if here.boss != null:
			mother(here.boss)
	hot_things()

# Has this changed since last time? (The first look never counts.)
func changed(what: String, now: Variant) -> bool:
	var before: Variant = was.get(what)
	was[what] = now
	return before != null and before != now

func rose(what: String, now: float) -> bool:
	var before: float = was.get(what, now)
	was[what] = now
	return now > before

func fell(what: String, now: float) -> bool:
	var before: float = was.get(what, now)
	was[what] = now
	return now < before

func the_air() -> void:
	var air: String = AIR.get(room, "deep")
	for one: String in ["wind", "deep", "roots"]:
		keep(one, 1.0 if one == air else 0.0, null, 0.02)
	var at := AudioServer.get_bus_index("World")
	var under: bool = world.material(world.mouth()) in [world.WATER, world.OIL]
	var dull: AudioEffectLowPassFilter = AudioServer.get_bus_effect(at, 0)
	dull.cutoff_hz = lerpf(dull.cutoff_hz, 650.0 if under else 20000.0, 0.25)
	var echo: AudioEffectReverb = AudioServer.get_bus_effect(at, 1)
	echo.wet = lerpf(echo.wet, ECHO.get(room, 0.15), 0.05)
	if air == "wind":
		return
	var somewhere := middle() + Vector2(randf_range(-150, 150), randf_range(-80, 80))
	if randf() < 0.004:
		play("drip", somewhere, randf_range(-6, 3), randf_range(0.8, 1.25))
	if randf() < 0.0008:
		play("settle", somewhere)

func scenes() -> void:
	var death = world.death
	var t: int = death.time if death != null else -1
	if t == 1 or (t > 1 and was.get("death", -1) < 0):
		play("hurt", null, 0.0, 0.8)
		play("tear")
	elif t >= death_part("SNAP") and was.get("death", -1) < death_part("SNAP"):
		play("snap")
	elif t >= death_part("DOOR") and was.get("death", -1) < death_part("DOOR"):
		play("pour_back")
	was["death"] = t
	if world.unlock != null and rose("unlock", world.unlock.time) and world.unlock.time == 2:
		play("found")
	if rose("travel", world.rings.time):
		match world.rings.time:
			world.rings.DRINK: play("pour_back")
			world.rings.GO_IN: play("gulp", null, 0.0, 0.8)
			world.rings.COME_OUT: play("throw", null, 4.0, 0.8)
	if world.ending != null:
		if world.ending.time == world.ending.HUSH:
			play("hush")
		elif world.ending.time == world.ending.WAKE:
			play("wake")
		elif world.ending.time == world.ending.TITLE:
			play("title")
	if world.intro != null:
		var intro = world.intro
		if intro.part == intro.STIRRING and intro.time in [12, 48] or intro.part == intro.RISING and intro.time in [4, 20]:
			play("land_sand", world.mouth(), 5.0, 0.8)
		elif intro.part == intro.SHAKING and intro.time % 10 == 1:
			play("step_sand", world.mouth(), 8.0, 1.2)
	if changed("map", world.map_open):
		play("open_map" if world.map_open else "close_map")

func death_part(part: String) -> int:
	return world.Death.get_script_constant_map()[part]

func you() -> void:
	var at: Vector2 = world.mouth() + Vector2(0, 7)
	var busy: bool = world.death != null or world.intro != null or world.unlock != null or world.rings.busy() or world.ending != null or world.title != null
	if rose("safe", world.untouchable):
		play("hurt")
	if fell("wounded", world.wounded) and world.wounded <= 0.0 and world.death == null:
		play("recover")
	if rose("pieces_lost", world.pieces_lost):
		play("empty", null, 8.0, 0.6)
	var ground: bool = world.on_ground()
	var under: int = world.material(Vector2(world.pos) + Vector2(world.PW / 2.0, world.PH + 1))
	var wet: bool = world.was_wet
	if changed("wet", wet) and wet and fall > 50.0:
		play("splash", at, clampf((fall - 140.0) / 14.0, -9.0, 3.0))
	elif changed("ground", ground) and not busy:
		if ground and fall > 70.0 and not wet:
			var hard := clampf((fall - 200.0) / 14.0, -9.0, 4.0)
			play("land_sand" if world.is_grain(under) else "land", at, hard)
		elif not ground and world.vel.y < -150.0:
			play("jump", at)
	fall = maxf(world.vel.y, 0.0)
	if ground and not busy and absf(world.vel.x) > 20.0 and not wet:
		stride += absf(world.vel.x) / 60.0
		if stride > 21.0:
			stride = 0.0
			play("step_wet" if under == world.WET else "step_sand" if world.is_grain(under) else "step_stone", at)
	elif not ground:
		stride = 14.0
	elif wet and absf(world.vel.x) > 20.0 and ticks % 26 == 0:
		play("step_wet", at)

func portals() -> void:
	var live: bool = world.death == null and world.unlock == null and not world.rings.busy() and world.intro == null and world.ending == null and world.title == null
	var here_too: bool = world.placed and not world.away()
	# Sucking: the pull itself, and what's going in.
	keep("suck", world.in_open if live else 0.0, world.in_at, 0.2, 1.0 if world.pulled.is_empty() else 0.86)
	keep("grains_in", minf(world.pulled.size() / 7.0, 1.0) if live and world.in_open > 0.0 else 0.0, world.in_at, 0.25)
	# Shooting: each kind of stuff has its own rush.
	var kind := ""
	if live and (world.firing or world.flowing and not world.pulled.is_empty()) and (here_too or not world.placed):
		kind = {world.SAND: "sand", world.WET: "mud", world.WATER: "water", world.OIL: "mud", world.FIRE: "fire", world.LAVA: "lava",
			world.MELT: "lava", world.STEAM: "steam", world.AETHER: "magic"}.get(world.pouring, "")
	for one: String in ["sand", "mud", "water", "fire", "lava", "steam", "magic"]:
		keep(one, 1.0 if one == kind else 0.0, world.out_at, 0.3 if one == kind else 0.14, 1.12 if here_too else 1.0)
	keep("hum", 1.0 if here_too else 0.0, world.placed_at, 0.1)
	var whirl: float = clampf(world.stir / world.STIR_TIME, 0.0, 1.0) if live else 0.0
	keep("whirl", whirl if world.stir > 0.12 else 0.0, world.mouth(), 0.3, 0.7 + 0.9 * whirl)
	if changed("tight", whirl >= 1.0) and whirl >= 1.0:
		play("ready", world.mouth())
	if rose("comets", world.comets.size()):
		play("launch", world.comets[-1].at)
	if changed("kind", world.shoot_kind) and world.switch_held == false and world.stir == 0.0 and live and not world.firing:
		play("switch", world.mouth())
	if world.death == null and rose("caught", world.caught.size()):
		play("gulp", world.mouth())
	if changed("spit", world.spit_held) and world.spit_held and live and not world.firing and not world.flowing and not world.map_open:
		play("empty", world.mouth())
	# The sticky one.
	var bolt: int = world.bolt
	var before: int = was.get("bolt", world.NO_BOLT)
	was["bolt"] = bolt
	if bolt != before:
		if bolt == world.BOLT_OUT:
			play("throw", world.mouth())
		elif bolt == world.BOLT_BACK:
			play("recall", world.mouth())
		elif before == world.BOLT_OUT and world.placed:
			play("stick", world.placed_at)
		elif before == world.BOLT_BACK:
			play("caught", world.mouth())
	if rose("riding", 1.0 if world.ride != null else 0.0):
		play("launch", world.mouth())
	if rose("stepped", world.stepped):
		play("tear", world.mouth(), 0.0, 1.5)

func things(here: Dictionary) -> void:
	for k in here.doors.size():
		var d: Dictionary = here.doors[k]
		var at := Vector2(d.door.get_center()) if d.door.has_area() else Vector2(d.cup.get_center())
		var before: int = was.get("door%d" % k, d.open)
		was["door%d" % k] = d.open
		if before == 0 and d.open > 0:
			play("seal" if d.has("seal") else "grind", at)
		elif d.open < before and ticks % 60 == 0:
			play("grind", at, -5.0)
		if d.has("wire") and changed("lit%d" % k, d.get("glow", 0.0) > 0.02) and d.get("glow", 0.0) > 0.02:
			play("lit", at)
	if rose("cracks", here.cracks.filter(func(c: Dictionary) -> bool: return c.broken).size()):
		play("rubble", nearest_crack(here))
	if here.boss != null and rose("coat", here.boss.trial.mended):
		play("mend", here.boss.body[0])
	for k in here.mends.size() if here.has("mends") else 0:
		if rose("mend%d" % k, here.mends[k].healed):
			play("mend", Vector2(here.mends[k].wall.get_center()))
	if rose("shards", here.shards.filter(func(s: Dictionary) -> bool: return s.taken).size()):
		play("shard")
	if changed("gem", world.gem_taken) and world.gem_taken:
		play("gem")
	var fire: Vector2i = world.map.rest(room)
	var burning: bool = fire != Vector2i.ZERO and world.rest == room and not world.testing()
	if world.rest_time == 0 and burning:
		play("rest", Vector2(fire))
	keep("campfire", 1.0 if burning else 0.0, Vector2(fire) - Vector2(0, 5))
	# The face in the dark leaves without a sound, almost.
	var face = here.get("watcher")
	if face != null and changed("face", face.leaving and face.now >= 0) and face.leaving and face.now >= 0:
		play("whisper", face.at())

func nearest_crack(here: Dictionary) -> Vector2:
	var best: Vector2 = world.mouth()
	var far := INF
	for crack: Dictionary in here.cracks:
		var away: float = Vector2(crack.wall.get_center()).distance_to(world.mouth())
		if crack.broken and away < far:
			far = away
			best = Vector2(crack.wall.get_center())
	return best

# Something the world tells us about directly: a comet landing.
func blast(at: Vector2, size: float, fiery: bool, wet: bool) -> void:
	play("blast_fire" if fiery else "blast", at, clampf((size - 22.0) * 0.4, -9.0, 2.0), clampf(26.0 / maxf(size, 8.0), 0.8, 1.5))
	if wet:
		play("splash", at, 2.0)

func animals(here: Dictionary) -> void:
	var seen := {}
	for bird in here.birds:
		seen[bird] = true
		var before: Dictionary = creatures.get(bird, {})
		var kind := kind_of(bird)
		if before.is_empty():
			if was.has("birds"):   # it wasn't here a moment ago
				if bird.state == bird.SHOT:
					play("launch", bird.pos)
				elif kind == "ember":
					play("spit", bird.pos)
				elif kind == "spike":
					play("creak", bird.pos)
		elif before.state != bird.state:
			match bird.state:
				bird.STARE:
					play("buzz" if kind == "beetle" else "caw", bird.pos)
				bird.CHARGE:
					play({"beetle": "buzz", "ember": "throw", "spike": "creak"}.get(kind, "dive"), bird.pos, 5.0 if kind == "beetle" else 0.0, 1.3 if kind == "beetle" else 1.0)
				bird.DAZED, bird.STUNNED:
					play("bonk", bird.pos)
					play("buzz" if kind == "beetle" else "flutter", bird.pos)
				bird.SHOT:
					play("launch", bird.pos)
		elif bird.state == bird.SHOT and bird.bounces < before.bounces:
			play("bonk", bird.pos, 3.0)
		elif kind == "beetle" and bird.state == bird.HOVER and randf() < 0.004:
			play("buzz", bird.pos, -9.0)
		elif kind == "bird" and bird.state == bird.HOVER and randf() < 0.0012:
			play("caw", bird.pos, -9.0)
		creatures[bird] = {"state": bird.state, "bounces": bird.bounces, "kind": kind}
	was["birds"] = true
	var deepest := 0.0
	var under_at := Vector2.ZERO
	for bug in here.bugs:
		seen[bug] = true
		var before: Dictionary = creatures.get(bug, {})
		var away: float = bug.head.distance_to(world.mouth())
		if not bug.baby:
			if not before.is_empty() and before.state != bug.state:
				if bug.state == bug.WOKEN:
					play("hiss", bug.head)
				elif bug.state == bug.LEAP or before.state == bug.LEAP:
					play("erupt", bug.head)
			if before.has("flash") and bug.flash > before.flash:
				play("squeal", bug.head)
			# Asleep, you can hear it breathe if you listen.
			if bug.state == bug.SLEEP and away < 150.0 and int(bug.life * 60.0) % 170 == 0:
				play("asleep", bug.head)
			if bug.state in [bug.HUNT, bug.HOME, bug.WOKEN]:
				var much := clampf(bug.vel.length() / 90.0, 0.25, 1.0)
				if much / (away + 40.0) > deepest:
					deepest = much / (away + 40.0)
					under_at = bug.head
		creatures[bug] = {"state": bug.state, "flash": bug.flash, "kind": "bug", "baby": bug.baby, "at": bug.head}
	for k in here.critters.size():
		var thing = here.critters[k]
		if thing.kind == thing.JELLY and rose("jelly%d" % k, thing.squash):   # you landed on it
			play("jelly", thing.at)
	if here.boss == null:
		keep("burrow", 0.85 if deepest > 0.0 else 0.0, under_at, 0.12, 1.1)
	for one: Variant in creatures.keys():
		if seen.has(one):
			continue
		var gone: Dictionary = creatures[one]
		creatures.erase(one)
		if gone.kind == "bug":
			play("squeal", gone.at, 0.0, 1.5 if gone.baby else 0.7)
		elif gone.kind in ["ember", "spike"] and one.broken and not one in world.caught:
			play("shatter" if gone.kind == "spike" else "sizzle", one.pos, 0.0 if gone.kind == "spike" else 5.0)

func kind_of(bird) -> String:
	return {"res://beetle.gd": "beetle", "res://ember.gd": "ember", "res://spike.gd": "spike"}.get(bird.get_script().resource_path, "bird")

func mother(boss) -> void:
	var at: Vector2 = boss.body[0]
	var before: int = was.get("boss", boss.state)
	was["boss"] = boss.state
	var hurt := fell("hits", boss.hits)
	if hurt and boss.hits > 0:
		play("wounded", at)
		play("shatter", at, 3.0, 0.75)
	if rose("tears", boss.rift.tears):
		play("tear", boss.rift.holes[-1].at if not boss.rift.holes.is_empty() else at, 5.0, 0.75)
	if rose("lunges", boss.rift.lunges):
		play("roar", at, 0.0, 1.15)
	if rose("chokes", boss.rift.chokes):
		play("snap", at, 6.0, 0.7)
		play("scream", at, -2.0, 1.2)
	if changed("broken", boss.broken) and boss.broken:
		play("shatter", at, 9.0, 0.6)
		play("scream", at, 3.0, 0.8)
	if rose("clangs", boss.clangs):
		play("bonk", at, 6.0, 1.5)
		play("stick", at, 3.0, 1.4)
	if before != boss.state:
		match boss.state:
			boss.INTRO:
				play("grind", Vector2(boss.DOOR.get_center()), 3.0)
			boss.WARN:
				play("hiss", at, 1.0, 0.7)
			boss.LEAP:
				play("erupt", at, 3.0, 0.75)
				if not hurt:
					play("scream" if before == boss.INTRO else "roar", at)
			boss.REST:
				play("erupt", at, 0.0, 0.8)
				play("hiss", at, 3.0, 0.8)
			boss.PROWL:
				play("roar", at, -4.0, 1.25)
			boss.PIT:
				play("roar", at, 0.0, 0.7)
			boss.FLOP:
				play("erupt", at, 5.0, 0.65)
				play("scream", at, -3.0, 1.25)
			boss.BREAK:
				play("hiss", at, 2.0, 0.6)
			boss.SWEEP:
				play("roar", at, 2.0, 0.8)
			boss.COIL:
				play("roar", at, 0.0, 1.25)
			boss.STUN:
				play("slam", at)
			boss.DYING:
				play("last_breath")
			boss.GONE:
				play("slam", at, 2.0, 0.8)
	var down: bool = boss.landed
	if changed("landed", down) and down:
		play("slam", at)
	# Down there, moving. And up on the ceiling, all those feet.
	var under: float = {boss.UNDER: 0.75, boss.WARN: 1.0, boss.INTRO: 0.8, boss.PIT: 1.0, boss.DEN: 0.6}.get(boss.state, 0.0)
	keep("burrow", under, at, 0.1, 0.72 if boss.state != boss.WARN else 0.95)
	keep("legs", 1.0 if boss.state in [boss.PROWL, boss.SWEEP] else 0.6 if boss.state == boss.COIL else 0.35 if boss.state == boss.REST else 0.0, at, 0.15, 0.9)

# How much fire and lava there is on the screen, and where.
func hot_things() -> void:
	if ticks % 12 == 0 and world.use_map:
		var flames := 0
		var lava := 0
		var mist := 0
		var flames_at := Vector2.ZERO
		var lava_mid := Vector2.ZERO
		var left := clampi(world.view.x, 0, maxi(world.W - world.SCREEN.x, 0))
		for y in range(clampi(world.view.y, 0, world.H - 1), clampi(world.view.y + world.SCREEN.y, 0, world.H), 3):
			var row: PackedByteArray = world.cells.slice(y * world.W + left, y * world.W + left + mini(world.SCREEN.x, world.W))
			var n := row.count(world.FIRE)
			if n > 0:
				flames += n
				flames_at += Vector2(left + (row.find(world.FIRE) + row.rfind(world.FIRE)) / 2.0, y) * n
			mist += row.count(world.STEAM)
			n = row.count(world.LAVA)
			if n > 0:
				lava += n
				lava_mid += Vector2(left + (row.find(world.LAVA) + row.rfind(world.LAVA)) / 2.0, y) * n
		if mist > int(was.get("mist", mist)) + 5 and world.pouring != world.STEAM:   # water met something hot
			play("sizzle", lava_mid / lava if lava > 0 else flames_at / flames if flames > 0 else middle())
		was["mist"] = mist
		fires = minf(flames / 45.0, 1.0)
		lavas = minf(lava / 160.0, 1.0)
		if flames > 0:
			fire_at = flames_at / flames
		if lava > 0:
			lava_at = lava_mid / lava
	keep("burning", sqrt(fires), fire_at, 0.05)
	keep("bubbling", sqrt(lavas), lava_at, 0.05)
