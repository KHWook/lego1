## Puts a skill together from its parts (docs/CONCEPT.md, 스킬 = 캐릭터 × 장비 × 정령): the character's basic skill
## (Config.CHARACTERS: what it does), laid over by the form its gear gives (Config.FORMS: the shape), by a resonance
## when one is set for that character + gear + spirit (Config.RESONANCES, stage 5), then the gear's option
## (Config.OPTIONS) and the spirit's level and trait (Config.SPIRITS, LEVELS, TRAITS). The result is one Dictionary
## of numbers the world runs (World, Player): no combination has code of its own.
## A slot is { gear, option, grade, spirit, level, trait }: "" (or 0) where empty.
extends RefCounted

const Config := preload("res://src/sim/config.gd")

## The damage numbers a spirit's level raises.
const DAMAGE_KEYS := ["damage", "burst_damage", "end_damage", "thorn_damage"]
## What "long" (긴손) lengthens, and what a form's mul "reach" means, for each kind.
const LONG_KEYS := {
	"melee": ["sweep_reach"], "rush": ["radius", "burst"], "shot": ["range", "burst", "end_burst"],
	"rain": ["radius", "reach"], "seal": ["radius", "length", "reach"],
}


static func empty_slot() -> Dictionary:
	return { "gear": "", "option": "", "grade": 0.0, "spirit": "", "level": 1, "trait": "" }


## The skill of one slot ("main" or "skill") of a character wearing slot. resonances is for tests to hand one in.
static func assemble(character: String, which: String, slot: Dictionary, resonances: Dictionary = Config.RESONANCES) -> Dictionary:
	var s: Dictionary = Config.CHARACTERS[character][which].duplicate(true)
	s["character"] = character
	s["which"] = which
	s["pierce"] = s.get("pierce", false)
	s["form"] = Config.GEAR[slot.gear].form if slot.gear != "" else ""
	if s.form != "":
		lay(s, Config.FORMS[s.form][character][which])
	var key := resonance_key(character, slot.gear, slot.spirit)
	s["resonance"] = ""
	if resonances.has(key):
		lay(s, resonances[key])
		s.resonance = key
	_option(s, slot.option, slot.grade)
	_spirit(s, slot)
	if s.kind == "rush":
		s.steps = rush_steps(s)
	return s


## The key a resonance is found by: one character, one gear, one spirit.
static func resonance_key(character: String, gear: String, spirit: String) -> String:
	return "%s/%s/%s" % [character, gear, spirit]


## Lays a cell ({ time, mul, set }) over a skill: time stretches its timed steps, mul multiplies, set replaces.
static func lay(s: Dictionary, cell: Dictionary) -> void:
	if cell.has("time"):
		retime(s, cell.time)
	for k in cell.get("mul", {}):
		if k == "reach":
			_lengthen(s, ["sweep_reach"] if s.kind == "melee" else ["reach"], cell.mul[k])
		else:
			s[k] = s[k] * cell.mul[k]
	for k in cell.get("set", {}):
		var v = cell.set[k]
		s[k] = v.duplicate(true) if v is Array or v is Dictionary else v


## Stretches (factor > 1) or squeezes a skill's timing: its timed steps and its sweeps' windows, in whole steps.
static func retime(s: Dictionary, factor: float) -> void:
	for k in Config.TIMED:
		if s.has(k):
			s[k] = maxi(1, roundi(s[k] * factor))
	for sw in s.get("sweeps", []):
		sw.from = roundi(sw.from * factor)
		sw.until = maxi(sw.from + 1, roundi(sw.until * factor))


static func _lengthen(s: Dictionary, keys: Array, factor: float) -> void:
	for k in keys:
		if k == "sweep_reach":
			for sw in s.sweeps:
				sw.reach *= factor
		elif s.has(k):
			s[k] *= factor


## The gear's option: numbers only (docs/CONCEPT.md, 장비 무작위 옵션). Those that act on him (step, vigor) or on
## each blow (sharp, vital, finish) are kept on the skill for Player and World to read.
static func _option(s: Dictionary, id: String, grade: float) -> void:
	s["sharp"] = 0.0
	s["crit"] = 0.0
	s["finish"] = 0.0
	s["step"] = 0.0
	s["vigor"] = 0
	if id == "":
		return
	var o: Dictionary = Config.OPTIONS[id]
	var v: float = lerpf(o.low, o.high, grade)
	match id:
		"sharp":
			s.sharp = v
		"light":
			retime(s, 1.0 / (1.0 + v))
		"long":
			_lengthen(s, LONG_KEYS[s.kind], 1.0 + v)
		"breath":
			if s.has("cooldown"):
				s.cooldown = maxi(1, roundi(s.cooldown * (1.0 - v)))
		"vital":
			s.crit = v
		"finish":
			s.finish = v
		"step":
			s.step = v
		"vigor":
			s.vigor = roundi(v)


static func _spirit(s: Dictionary, slot: Dictionary) -> void:
	s["spirit"] = slot.spirit
	s["level"] = slot.level if slot.spirit != "" else 0
	s["trait"] = slot.trait if slot.spirit != "" else ""
	s["strength"] = 0.0
	if slot.spirit == "":
		return
	var lv: Dictionary = Config.LEVELS[slot.level]
	s.strength = lv.strength
	if s.trait == "support" and s.which == "skill":
		s.strength *= Config.TRAITS.support.strength
	for k in DAMAGE_KEYS:
		if s.has(k):
			s[k] *= lv.damage


## How long a rush lasts in steps: the crouch, each dash and the gaps between, the rise.
static func rush_steps(s: Dictionary) -> int:
	return s.windup + s.dashes * s.move + (s.dashes - 1) * s.gap + s.recover


## Where in a rush act_t is: ["windup" | "move" | "gap" | "recover", which dash (from 0)].
static func rush_phase(s: Dictionary, act_t: int) -> Array:
	var t: int = act_t - s.windup
	if t <= 0:
		return ["windup", 0]
	for i in s.dashes:
		if t <= s.move:
			return ["move", i]
		t -= s.move
		if i < s.dashes - 1:
			if t <= s.gap:
				return ["gap", i]
			t -= s.gap
	return ["recover", s.dashes - 1]


## How far a skill reaches from him, for the bot and the variety tool: the edge of what it hits.
static func reach_of(s: Dictionary) -> float:
	match s.kind:
		"melee":
			var most := 0.0
			for sw in s.sweeps:
				most = maxf(most, sw.reach)
			return most
		"rush":
			return s.speed * Config.STEP * s.move * s.dashes
		"shot":
			return s.range
	return s.reach
