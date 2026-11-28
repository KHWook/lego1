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
const WIDER_TIME := 0.9 # 더 넓게: a wide form's x1.25 slowness halved (1.125 / 1.25)
const FORK_GAP := 6 # steps between the last sweep and the one 갈래 +1 adds
## What "long" (긴손) lengthens, and what a form's mul "reach" means, for each kind.
const LONG_KEYS := {
	"melee": ["sweep_reach"], "rush": ["radius", "burst"], "shot": ["range", "burst", "end_burst"],
	"rain": ["radius", "reach"], "seal": ["radius", "length", "reach"],
}


static func empty_slot() -> Dictionary:
	return { "gear": "", "option": "", "grade": 0.0, "option2": "", "grade2": 0.0, "spirit": "", "level": 1, "trait": "" }


## The skill of one slot ("main" or "skill") of a character wearing slot. resonances is for tests to hand one in.
static func assemble(character: String, which: String, slot: Dictionary, resonances: Dictionary = Config.RESONANCES, cards: Dictionary = {}, filled: Dictionary = {}) -> Dictionary:
	var s: Dictionary = Config.CHARACTERS[character][which].duplicate(true)
	s["character"] = character
	s["which"] = which
	s["pierce"] = s.get("pierce", false)
	s["form"] = Config.GEAR[slot.gear].form if slot.gear != "" else ""
	if s.form != "":
		lay(s, Config.FORMS[s.form][character][which])
	var key := resonance_key(character, slot.gear, slot.spirit)
	s["resonance"] = ""
	if resonances.has(key) and resonances[key].get("slot", which) == which:
		lay(s, resonances[key])
		s.resonance = key
	_option(s, slot.option, slot.grade, true)
	_option(s, slot.get("option2", ""), slot.get("grade2", 0.0)) # gear from 저승 어귀 has a second (DEEP_LOOT)
	_spirit(s, slot)
	_cards(s, cards, filled)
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


## The gear's option (first: the first of its one or two, which clears the last skill's): numbers only (docs/CONCEPT.md, 장비 무작위 옵션). Those that act on him (step, vigor) or on
## each blow (sharp, vital, finish) are kept on the skill for Player and World to read.
static func _option(s: Dictionary, id: String, grade: float, first := false) -> void:
	if first:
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
			s.sharp += v
		"light":
			retime(s, 1.0 / (1.0 + v))
		"long":
			_lengthen(s, LONG_KEYS[s.kind], 1.0 + v)
		"breath":
			if s.has("cooldown"):
				s.cooldown = maxi(1, roundi(s.cooldown * (1.0 - v)))
		"vital":
			s.crit += v
		"finish":
			s.finish += v
		"step":
			s.step += v
		"vigor":
			s.vigor = roundi(v) if s.vigor == 0 else mini(s.vigor, roundi(v)) # kills per heal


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


## The cards he holds (Config.CARDS, id -> level) and the fillers he took, on this skill: 날 세우기 and 숫돌 (main
## damage), 숨 고르기 (skill cooldown), 빠른 손 (main speed), 넓은 품 (reach), 더 넓게 (a wide form: half its slowness
## back, wider still), 갈래 +1 (a multi form: one more part).
static func _cards(s: Dictionary, cards: Dictionary, filled: Dictionary) -> void:
	var main: bool = s.which == "main"
	if main:
		var more: float = _card(cards, "edge") + Config.FILLERS.whetstone.damage * filled.get("whetstone", 0)
		for k in DAMAGE_KEYS:
			if s.has(k):
				s[k] *= 1.0 + more
		if cards.has("quick_hand"):
			retime(s, 1.0 / (1.0 + _card(cards, "quick_hand")))
		if cards.get("cornered", 0) > 0: # 궁지 on (Player.refit adds it while he is low)
			retime(s, 1.0 / (1.0 + Config.CARDS.cornered.values[0]))
	elif cards.has("breath") and s.has("cooldown"):
		s.cooldown = maxi(1, roundi(s.cooldown * (1.0 - _card(cards, "breath"))))
	if not main and s.has("cooldown"): # the 성황당 돌탑's 맑은 숨 (Config.BLESSINGS: cooldown), taken into filled
		for id in Config.BLESSINGS:
			if Config.BLESSINGS[id].has("cooldown") and filled.get(id, 0) > 0:
				s.cooldown = maxi(1, roundi(s.cooldown * (1.0 - Config.BLESSINGS[id].cooldown * filled[id])))
	if cards.has("wide"):
		_lengthen(s, LONG_KEYS[s.kind], 1.0 + _card(cards, "wide"))
	if cards.has("wider") and s.form == "wide":
		if main:
			retime(s, WIDER_TIME)
		elif s.has("cooldown"):
			s.cooldown = roundi(s.cooldown * WIDER_TIME)
		_lengthen(s, LONG_KEYS[s.kind], 1.0 + _card(cards, "wider"))
	if cards.has("fork") and s.form == "multi":
		_fork(s)
	if s.kind == "rush":
		s.steps = rush_steps(s)


## The card 갈래 +1: one more sweep (a mirror of the first, after the last), dash, shot, rain or seal.
static func _fork(s: Dictionary) -> void:
	match s.kind:
		"melee":
			var first: Dictionary = s.sweeps[0].duplicate()
			var last: Dictionary = s.sweeps.back()
			first.angle = -first.angle
			first.from = last.until + FORK_GAP
			first.until = first.from + (s.sweeps[0].until - s.sweeps[0].from)
			s.sweeps.append(first)
			for k in ["steps", "lock", "ready"]:
				s[k] += first.until - last.until
		"rush":
			s.dashes += 1
		_:
			s.count += 1


static func _card(cards: Dictionary, id: String) -> float:
	var lv: int = cards.get(id, 0)
	return Config.CARDS[id].values[lv - 1] if lv > 0 else 0.0
