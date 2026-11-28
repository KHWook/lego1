## The profile on disk (src/sim/profile.gd), in one file (user://profile.json) with one writer (write), the way
## era-game's records.gd keeps its file. It reads files, so it lives outside src/sim/ (S1).
## Nothing a file holds is dropped for not being understood: a file that cannot be read (broken, or of a version this
## one does not know) is set aside under another name before the first save, and where it cannot be, nothing is saved
## and a warning says so; every key this version does not know is written back as it was read.
## A save never leaves half a file: it is written whole beside the file (PART) and then renamed over it; where the
## rename is not one step (Godot on Windows), a game stopped between the two leaves the whole new file under its other
## name, and read() reads that.
extends RefCounted

const Profile := preload("res://src/sim/profile.gd")

## Bump when the file's shape changes. 1: the first draft's shape (인연 as "points", unlocks as "open", bag items
## without ids); no build wrote it, it is kept so the path from an older file is exercised. 2: Profile.to_dict.
const VERSION := 3
const READS := [1, 2, 3]
const FILE := "user://profile.json"
const PART := "%s.part"
const ASIDE := "%s.unread%s.%s" # where a file that could not be read goes: its name, a number from the second on, its extension
const ASIDE_MOST := 99

var path: String
var saves := true # false for runs that must not write (the bot, a run without a screen, the tools)
var _raw := {} # the file as it was read, so that what this version does not know is written back
var _unread := false # the file is there but could not be read: it is set aside before the first save


func _init(file: String = FILE) -> void:
	path = file


## Reads the profile: the file's, or a new one (seeded by fresh) when there is none or it could not be read.
func read(fresh: int = 1):
	var from: String = path if FileAccess.file_exists(path) else PART % path
	if not FileAccess.file_exists(from):
		return Profile.new(fresh)
	var text := FileAccess.get_file_as_string(from)
	var json := JSON.new()
	var data = json.data if json.parse(text) == OK else null
	if typeof(data) != TYPE_DICTIONARY or typeof(data.get("version")) != TYPE_FLOAT or not READS.has(int(data.version)) \
			or float(int(data.version)) != data.version:
		_unread = from == path and text.strip_edges() != ""
		return Profile.new(fresh)
	_raw = data
	return Profile.from_dict(migrate(data))


## A file of an older version brought to this one's shape (Profile.to_dict's keys).
static func migrate(data: Dictionary) -> Dictionary:
	var d := data.duplicate(true)
	if int(d.version) == 1:
		d["inyeon"] = d.get("points", 0)
		d["unlocked"] = d.get("open", [])
		var next := 1
		var bag := []
		for it in d.get("bag", []):
			if typeof(it) == TYPE_DICTIONARY:
				var copy: Dictionary = it.duplicate()
				copy["id"] = next
				next += 1
				bag.append(copy)
		d["bag"] = bag
		d["next_id"] = next
		d.erase("points")
		d.erase("open")
		d.version = 2
	if int(d.version) == 2: # stage 6 added 저승 어귀, the secrets and the talks read: none yet
		d.version = 3
	return d


## Writes the profile. Returns what went wrong, or "".
func write(p) -> String:
	if not saves:
		return ""
	if _unread:
		var trouble := _set_aside()
		if trouble != "":
			return trouble
		_unread = false
	var data: Dictionary = _raw.duplicate(true)
	for old in ["points", "open"]: # the version 1 names, now written under their new ones
		data.erase(old)
	data.merge(p.to_dict(), true)
	data["version"] = VERSION
	var part := PART % path
	var f := FileAccess.open(part, FileAccess.WRITE)
	if f == null:
		return "save: %s cannot be written (error %d): nothing is saved, and %s is as it was" % [part, FileAccess.get_open_error(), path]
	var whole := f.store_string(JSON.stringify(data, "\t"))
	f.close()
	if not whole:
		return "save: %s was not written whole: nothing is saved, and %s is as it was" % [part, path]
	var moved := DirAccess.rename_absolute(part, path)
	return "" if moved == OK else "save: %s could not be renamed to %s (error %d): the save is in the first, and is read from there while the second is missing" % [part, path, moved]


## Writes, and warns when it could not.
func save(p) -> void:
	var trouble := write(p)
	if trouble != "":
		push_warning(trouble)


func _set_aside() -> String:
	for i in range(1, ASIDE_MOST + 1):
		var aside := ASIDE % [path.get_basename(), "" if i == 1 else str(i), path.get_extension()]
		if not FileAccess.file_exists(aside):
			var moved := DirAccess.rename_absolute(path, aside)
			return "" if moved == OK else "save: %s cannot be read and could not be set aside as %s (error %d): nothing is saved, so that it is not written over" % [path, aside, moved]
	return "save: %s cannot be read and every name to set it aside under is taken (%d of them): nothing is saved" % [path, ASIDE_MOST]
