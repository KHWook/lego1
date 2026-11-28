## A build: the character and what sits in its two slots (main attack, skill), each a gear (with its option) and a
## spirit (with its level and trait). Chosen on the command line until the preparation screen comes (stage 4):
##   --build=검객,큰부채,화2,방울,목1
##   --build=character,main gear,main spirit,skill gear,skill spirit
## Korean names or ids (swordsman,fan,fire2,bell,wood1). "-" (or nothing) leaves a part empty. A gear may carry its
## option and grade after ":" (방울:날카로움상, bell:sharp:high; no grade is 중), a spirit its trait (화2:숯불).
extends RefCounted

const Config := preload("res://src/sim/config.gd")
const Skill := preload("res://src/sim/skill.gd")


## The plain build: the swordsman with nothing in either slot.
static func basic(character := "swordsman") -> Dictionary:
	return { "character": character, "slots": [Skill.empty_slot(), Skill.empty_slot()] }


## Reads a build. Returns { build, error }: error is "" when it read, else what was wrong (and build is basic()).
static func parse(text: String) -> Dictionary:
	var parts := text.split(",")
	var character := _find(Config.CHARACTERS, parts[0].strip_edges())
	if character == "":
		return _bad("no character called \"%s\" (%s)" % [parts[0], _names(Config.CHARACTERS)])
	var b := basic(character)
	for i in 2:
		var gear_at := 1 + i * 2
		if parts.size() > gear_at:
			var e := _gear(b.slots[i], parts[gear_at].strip_edges())
			if e != "":
				return _bad(e)
		if parts.size() > gear_at + 1:
			var e := _spirit(b.slots[i], parts[gear_at + 1].strip_edges())
			if e != "":
				return _bad(e)
	if parts.size() > 5:
		return _bad("a build has at most 5 parts: character, main gear, main spirit, skill gear, skill spirit")
	return { "build": b, "error": "" }


static func _bad(why: String) -> Dictionary:
	return { "build": basic(), "error": why }


static func _gear(slot: Dictionary, text: String) -> String:
	if text == "" or text == "-":
		return ""
	var bits := text.split(":")
	slot.gear = _find(Config.GEAR, bits[0])
	if slot.gear == "":
		return "no gear called \"%s\" (%s)" % [bits[0], _names(Config.GEAR)]
	if bits.size() < 2:
		return ""
	var opt := bits[1]
	var grade := "중"
	if bits.size() > 2:
		grade = bits[2]
	else:
		for g in ["하", "중", "상"]:
			if opt.ends_with(g):
				opt = opt.trim_suffix(g)
				grade = g
	slot.option = _find(Config.OPTIONS, opt)
	if slot.option == "":
		return "no gear option called \"%s\" (%s)" % [opt, _names(Config.OPTIONS)]
	if not Config.GRADES.has(grade):
		return "no grade called \"%s\" (하, 중, 상)" % grade
	slot.grade = Config.GRADES[grade]
	return ""


static func _spirit(slot: Dictionary, text: String) -> String:
	if text == "" or text == "-":
		return ""
	var bits := text.split(":")
	var head := bits[0]
	var level := 1
	if head.length() > 1 and head.right(1).is_valid_int():
		level = int(head.right(1))
		head = head.left(-1)
	slot.spirit = _find(Config.SPIRITS, head)
	if slot.spirit == "":
		return "no spirit called \"%s\" (%s)" % [head, _names(Config.SPIRITS)]
	if not Config.LEVELS.has(level):
		return "a spirit's level is 1 to 3, not %d" % level
	slot.level = level
	if bits.size() > 1:
		slot.trait = _find(Config.TRAITS, bits[1])
		if slot.trait == "":
			return "no trait called \"%s\" (%s)" % [bits[1], _names(Config.TRAITS)]
		var own: String = Config.TRAITS[slot.trait].spirit
		if own != "" and own != slot.spirit:
			return "%s belongs to %s, not %s" % [Config.TRAITS[slot.trait].name, Config.SPIRITS[own].name, Config.SPIRITS[slot.spirit].name]
	return ""


## The id in table whose id or name is text, or "".
static func _find(table: Dictionary, text: String) -> String:
	for id in table:
		if id == text or table[id].name == text:
			return id
	return ""


static func _names(table: Dictionary) -> String:
	return ", ".join(table.keys().map(func(id): return table[id].name))


## The build written back the way parse reads it (with ids), for messages and the variety table.
static func say(b: Dictionary) -> String:
	var out := [Config.CHARACTERS[b.character].name]
	for s in b.slots:
		var g: String = Config.GEAR[s.gear].name if s.gear != "" else "-"
		if s.option != "":
			g += ":" + Config.OPTIONS[s.option].name
		var sp: String = "%s%d" % [Config.SPIRITS[s.spirit].name, s.level] if s.spirit != "" else "-"
		if s.trait != "":
			sp += ":" + Config.TRAITS[s.trait].name
		out.append_array([g, sp])
	return ",".join(out)
