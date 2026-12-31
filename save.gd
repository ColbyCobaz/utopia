# Saving. What you've done for good (your portal, opened doors, broken walls,
# shards, the boss) is written down the moment it happens. A rest spot is where you come
# back, after dying or after closing the game. Loose sand and water aren't saved.
extends RefCounted

const FILE := "user://save.dat"
const VERSION := 3
const FACTS: Array[String] = ["has_sticky", "stuck_once", "can_charge", "charged_once", "can_step", "stepped_once", "has_map", "told_gate", "told_ledge", "first_catch",
	"met_boss", "gem_taken", "did_suck", "did_shoot", "did_dig", "recalled_once", "traveled_once"]   # yes-or-no things about you

var world
var file := ""        # nowhere, unless this is the real game (so tests can't touch your save)
var due := false      # something changed that's worth writing down

func _init(the_world) -> void:
	world = the_world
	if world.scene_file_path != "":
		file = FILE

# --- Writing ---
# Called once a tick, so ten changes at once are still only one save.
func update() -> void:
	if due and not world.testing():
		due = false
		write()

# Before you leave, in case something is still waiting to be written down.
func write_now() -> void:
	if due and not world.testing():
		due = false
		write()

func write() -> void:
	if file == "":
		return
	# Write a new file first and then swap it in, so a crash can't leave half a save.
	var out := FileAccess.open(file + ".new", FileAccess.WRITE)
	if out == null:
		failed()
		return
	var stored := out.store_var(pack())
	out.close()
	if not stored or DirAccess.rename_absolute(file + ".new", file) != OK:
		failed()

func failed() -> void:
	world.message = "Couldn't save the game"
	world.message_time = 4.0

func pack() -> Dictionary:
	var data := {"version": VERSION, "rest": world.rest, "woken": world.woken.keys(), "rooms": {}}
	for fact in FACTS:
		data[fact] = world.get(fact)
	for at: Vector2i in world.rooms:
		var info: Dictionary = world.rooms[at]
		data.rooms[at] = {
			# A gate only counts once it has locked open.
			"doors": info.doors.map(func(d: Dictionary) -> bool: return d.locked if d.has("gate") or d.has("moon") else d.open > 0),
			"cracks": info.cracks.map(func(c: Dictionary) -> bool: return c.broken),
			"plugs": info.plugs.map(func(p: Dictionary) -> bool: return p.broken),
			"shards": info.shards.map(func(s: Dictionary) -> bool: return s.taken),
			"path": world.path_made(info),
			"beaten": info.boss != null and info.boss.beaten}
	return data

# --- Reading ---
# What's in the save, or nothing if there isn't one that makes sense.
func read() -> Dictionary:
	if file == "" or not FileAccess.file_exists(file):
		return {}
	var from := FileAccess.open(file, FileAccess.READ)
	if from == null:
		return {}
	var data: Variant = from.get_var() if from.get_length() > 8 else null
	from.close()
	if data is Dictionary and data.get("version") == VERSION and data.get("rooms") is Dictionary and data.get("rest") is Vector2i:
		return data
	# Keep it, in case it can be rescued, but start fresh.
	DirAccess.rename_absolute(file, file + ".bad")
	return {}

# Puts a saved game back. Returns false if there's nothing to put back.
func restore() -> bool:
	var data := read()
	if data.is_empty():
		return false
	for fact in FACTS:
		if data.get(fact) is bool:
			world.set(fact, data[fact])
	if not data.has("has_map"):   # from before the map was something you find
		world.has_map = true
	world.rest = data.rest if world.map.rest(data.rest) != Vector2i.ZERO else world.NOWHERE
	world.woken.clear()
	if world.rest != world.NOWHERE:
		world.woken[world.rest] = true
	if data.get("woken") is Array:
		for at: Variant in data.woken:
			if at is Vector2i and world.map.rest(at) != Vector2i.ZERO and data.rooms.has(at):
				world.woken[at] = true
	world.rooms.clear()
	for at: Variant in data.rooms:
		if at is Vector2i and world.map.NAMES.has(at) and not at in world.Map.TESTS and data.rooms[at] is Dictionary:
			world.load_room(at)
			redo(world.here, data.rooms[at])
			world.here.cells = world.cells.duplicate()
	if world.rooms.is_empty():
		world.load_room(world.Map.START_ROOM)
	world.entry = world.map.arrive(world.room)   # somewhere sensible, until you're put at your rest spot
	return true

# Opens, breaks and takes everything in a fresh room that you had already.
# (Rooms may have changed since the save was made, so it only trusts what fits.)
func redo(info: Dictionary, was: Dictionary) -> void:
	for k in info.doors.size():
		if ticked(was, "doors", k):
			var d: Dictionary = info.doors[k]
			world.fill(d.door.position.x, d.door.position.y, d.door.size.x, d.door.size.y, world.EMPTY)
			d.open = d.door.size.y if d.has("gate") or d.has("moon") else d.door.size.y + 1
			if d.has("gate") or d.has("moon"):
				d.locked = true
	for k in info.cracks.size():
		if ticked(was, "cracks", k):
			var wall: Rect2i = info.cracks[k].wall
			world.fill(wall.position.x, wall.position.y, wall.size.x, wall.size.y, world.EMPTY)
			info.cracks[k].broken = true
	for k in info.plugs.size():
		if ticked(was, "plugs", k):
			var wall: Rect2i = info.plugs[k].wall
			world.fill(wall.position.x, wall.position.y, wall.size.x, wall.size.y, world.EMPTY)
			info.plugs[k].broken = true
	for k in info.shards.size():
		info.shards[k].taken = ticked(was, "shards", k)
	if was.get("path") is PackedByteArray:
		world.put_path(info.path, was.path)
	if info.boss != null and was.get("beaten") == true:
		info.boss.stay_beaten()
		info.gem = Rect2i() if world.gem_taken else info.boss.LEFT_GEM

func ticked(was: Dictionary, what: String, k: int) -> bool:
	var list: Variant = was.get(what)
	return list is Array and k < list.size() and list[k] == true
