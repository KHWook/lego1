## Each part of a skill tested on its own (docs/CONCEPT.md: 테스트도 부품마다 한다), then a few combinations as scenes:
## the basic skills, the 12 form cells against the common rules (장비 형태: 공통 규칙), the four spirits and their
## levels, the 12 traits, the 8 gear options, hardness and pierce, reading builds, and the slot resonances will use.
extends RefCounted

const World := preload("res://src/sim/world.gd")
const Enemy := preload("res://src/sim/enemy.gd")
const InputFrame := preload("res://src/sim/input_frame.gd")
const Config := preload("res://src/sim/config.gd")
const Skill := preload("res://src/sim/skill.gd")
const Build := preload("res://src/sim/build.gd")

const EPS := 0.0001


## Every part's test, in the order they run.
static func parts() -> Array:
	return [_basic, _forms, _fire, _water, _wood, _metal, _levels, _traits, _options, _hardness, _builds, _resonance,
		_fan_arrows, _band_seal, _rain_lands, _multi_rush, _charm_burst]


static func run() -> Array:
	var out := []
	for part in parts():
		out.append_array(part.call())
	return out


static func _slot(gear := "", spirit := "", level := 1, trait_id := "", option := "", grade := 0.5) -> Dictionary:
	return { "gear": gear, "option": option, "grade": grade, "spirit": spirit, "level": level, "trait": trait_id }


static func _frame(held: Array = [], stick := -1, pressed: Array = []) -> InputFrame:
	var f := InputFrame.new()
	for a in held:
		f.held[a] = true
	for a in pressed:
		f.pressed[a] = true
	f.stick = stick
	return f


## A world with this build, him at the middle facing right, enemies (dummies unless walking) at these offsets.
static func _scene(build: Dictionary, at: Array, dummies := true, kind := "dokkaebi") -> World:
	var w := World.new(1, build)
	w.plan = [{ "at": INF, "pos": Vector2.ZERO, "kind": "dokkaebi" }] # one never due: the segment does not end
	w.player.face = Vector2.RIGHT
	for i in at.size():
		var e := Enemy.new(w.player.pos + at[i], i + 1, kind)
		e.dummy = dummies
		w.enemies.append(e)
	return w


static func _b(character: String, main: Dictionary = {}, skill: Dictionary = {}) -> Dictionary:
	var b := Build.basic(character)
	if not main.is_empty():
		b.slots[0] = main
	if not skill.is_empty():
		b.slots[1] = skill
	return b


static func _run(w: World, steps: int, f: InputFrame = null) -> void:
	for i in steps:
		w.step(f if f != null else _frame())


## A skill with nothing in its slot is its character's basic skill (장비가 없는 칸은 기본형).
static func _basic() -> Array:
	var out := []
	for c in Config.CHARACTERS:
		for which in ["main", "skill"]:
			var s := Skill.assemble(c, which, Skill.empty_slot())
			var base: Dictionary = Config.CHARACTERS[c][which]
			for k in base:
				if k != "steps" and str(s[k]) != str(base[k]):
					out.append("basic: %s's %s has %s = %s, not its basic %s" % [c, which, k, s[k], base[k]])
	return out


## How much ground a skill covers, to hold the forms to their common rules.
static func area(s: Dictionary) -> float:
	match s.kind:
		"melee":
			var a := 0.0
			for sw in s.sweeps:
				a += sw.half_arc * sw.reach * sw.reach
			return a
		"rush":
			return s.radius * Skill.reach_of(s) + PI * s.burst * s.burst
		"shot":
			return s.count * PI * maxf(maxf(s.burst, s.end_burst), s.radius) ** 2
		"rain":
			return s.count * PI * s.radius * s.radius
	return s.count * (s.length * s.width if s.shape == "band" else PI * s.radius * s.radius)


## How many parts a skill comes in.
static func pieces(s: Dictionary) -> int:
	match s.kind:
		"melee":
			return s.sweeps.size()
		"rush":
			return s.dashes
	return s.count


## How often a skill can go, per second.
static func rate(s: Dictionary) -> float:
	if s.which == "main":
		return 60.0 / s.ready
	if s.kind == "seal":
		return 60.0 / s.tick
	return 60.0 / s.cooldown


## The 12 cells, both slots, held to the common rules: wide covers ~1.6x the ground; multi comes in 3 parts at
## 45-60% each; pierce goes through and ignores hardness; fast goes ~1.6x as often (or twice) for less a blow.
static func _forms() -> Array:
	var out := []
	for c in Config.CHARACTERS:
		for which in ["main", "skill"]:
			var base := Skill.assemble(c, which, Skill.empty_slot())
			var cell := "%s %s" % [c, which]
			var wide := Skill.assemble(c, which, _slot("fan"))
			if area(wide) < area(base) * 1.4:
				out.append("forms: %s wide covers %.2fx the ground, not ~1.6x" % [cell, area(wide) / area(base)])
			if which == "main" and wide.ready < base.ready and wide.burst == base.burst:
				out.append("forms: %s wide got faster" % cell)
			var multi := Skill.assemble(c, which, _slot("norigae"))
			if pieces(multi) != 3:
				out.append("forms: %s multi comes in %d parts, not 3" % [cell, pieces(multi)])
			var share: float = (multi.sweeps[0].share if multi.kind == "melee" else multi.damage / base.damage)
			if multi.kind == "shot" and base.burst > 0.0:
				share = multi.burst_damage / base.burst_damage
			if share < 0.45 or share > 0.6:
				out.append("forms: %s multi does %.0f%% a part, not 45-60%%" % [cell, share * 100.0])
			var pierce := Skill.assemble(c, which, _slot("knife"))
			if not pierce.pierce:
				out.append("forms: %s pierce does not ignore hardness" % cell)
			var fast := Skill.assemble(c, which, _slot("bell"))
			if rate(fast) < rate(base) * 1.5:
				out.append("forms: %s fast goes %.2fx as often, not ~1.6x" % [cell, rate(fast) / rate(base)])
	return out


## Fire: each blow adds a burn stack, at most 5; the burn does dps a second a stack.
static func _fire() -> Array:
	var out := []
	var w := _scene(_b("swordsman", _slot("", "fire")), [Vector2(30, 0)])
	var e = w.enemies[0]
	for i in 7:
		w.strike(e, 0.0, w.player.skills[0], w.player.pos, 0.0, "test", false)
	if e.burn_stacks != Config.SPIRITS.fire.stacks:
		out.append("fire: 7 blows left %d burn stacks, not the most, %d" % [e.burn_stacks, Config.SPIRITS.fire.stacks])
	var before: float = w.dealt
	_run(w, 60)
	var want: float = Config.SPIRITS.fire.dps * Config.SPIRITS.fire.stacks
	if absf(w.dealt - before - want) > 0.05:
		out.append("fire: a second of 5 stacks burned %.2f, not %.2f" % [w.dealt - before, want])
	return out


## Water: a blow slows; the third blow while slowed freezes it still.
static func _water() -> Array:
	var out := []
	var w := _scene(_b("swordsman", _slot("", "water")), [Vector2(30, 0)])
	var e = w.enemies[0]
	var s: Dictionary = w.player.skills[0]
	w.strike(e, 0.0, s, w.player.pos, 0.0, "test", false)
	if not is_equal_approx(e.slow, Config.SPIRITS.water.slow):
		out.append("water: one blow slowed by %.2f, not %.2f" % [e.slow, Config.SPIRITS.water.slow])
	w.strike(e, 0.0, s, w.player.pos, 0.0, "test", false)
	if e.frozen > 0:
		out.append("water: two blows froze it")
	w.strike(e, 0.0, s, w.player.pos, 0.0, "test", false)
	if e.frozen != Config.SPIRITS.water.freeze:
		out.append("water: the third blow did not freeze it for %d steps (%d)" % [Config.SPIRITS.water.freeze, e.frozen])
	return out


## Wood: blows push harder and quicken him.
static func _wood() -> Array:
	var out := []
	var w := _scene(_b("swordsman", _slot("", "wood")), [Vector2(30, 0)], false)
	var plain := _scene(_b("swordsman"), [Vector2(30, 0)], false)
	w.strike(w.enemies[0], 0.0, w.player.skills[0], w.player.pos, 100.0, "test")
	plain.strike(plain.enemies[0], 0.0, plain.player.skills[0], plain.player.pos, 100.0, "test")
	if w.enemies[0].knock.length() <= plain.enemies[0].knock.length():
		out.append("wood: a blow did not push harder")
	if w.player.haste_left == 0 or not is_equal_approx(w.player.haste, Config.SPIRITS.wood.haste):
		out.append("wood: a blow did not quicken him")
	return out


## Metal: share of a blow chains to the nearest other enemy within range; one farther is not reached.
static func _metal() -> Array:
	var out := []
	var r: float = Config.SPIRITS.metal.range
	var w := _scene(_b("swordsman", _slot("", "metal")), [Vector2(30, 0), Vector2(30, r - 20.0), Vector2(30, -r - 30.0)])
	w.strike(w.enemies[0], 1.0, w.player.skills[0], w.player.pos, 0.0, "test", false)
	var chained: float = w.dealt - 1.0
	if absf(chained - Config.SPIRITS.metal.share) > EPS:
		out.append("metal: the chain did %.2f, not %.2f of the blow" % [chained, Config.SPIRITS.metal.share])
	if w.events.filter(func(ev): return ev.kind == "chain").size() != 1:
		out.append("metal: the chain did not jump exactly once")
	return out


## Levels 1/2/3: effect x1, x1.5, x2; base damage +0, 10, 20%.
static func _levels() -> Array:
	var out := []
	for lv in [1, 2, 3]:
		var s := Skill.assemble("swordsman", "main", _slot("", "fire", lv))
		var want: Dictionary = Config.LEVELS[lv]
		if not is_equal_approx(s.strength, want.strength) or not is_equal_approx(s.damage, 1.0 * want.damage):
			out.append("levels: level %d has strength %.2f and damage %.2f, not %.2f and %.2f" % [lv, s.strength, s.damage, want.strength, want.damage])
	return out


## The 12 traits, each changing what it says.
static func _traits() -> Array:
	var out := []
	# 끈질김: effects last 1.5x.
	var w := _scene(_b("swordsman", _slot("", "water", 1, "lasting")), [Vector2(30, 0)])
	w.strike(w.enemies[0], 0.0, w.player.skills[0], w.player.pos, 0.0, "test", false)
	if w.enemies[0].slow_left != roundi(Config.SPIRITS.water.time * 1.5):
		out.append("traits: 끈질김 did not make the slow last 1.5x")
	# 번짐: a burning enemy that dies passes its burn on.
	w = _scene(_b("swordsman", _slot("", "fire", 1, "spread")), [Vector2(30, 0), Vector2(30, 40)])
	var a = w.enemies[0]
	a.dummy = false
	w.strike(a, 0.0, w.player.skills[0], w.player.pos, 0.0, "test", false)
	w.strike(a, 10.0, w.player.skills[0], w.player.pos, 0.0, "test", false)
	if w.enemies[1].burn_stacks == 0:
		out.append("traits: 번짐 did not pass the burn on when it died")
	# 상극사냥: fire does 25% more to the metal bulgasari.
	var hunt := _scene(_b("swordsman", _slot("knife", "fire", 1, "hunter")), [Vector2(30, 0)], true, "bulgasari")
	var plain := _scene(_b("swordsman", _slot("knife", "fire")), [Vector2(30, 0)], true, "bulgasari")
	hunt.strike(hunt.enemies[0], 1.0, hunt.player.skills[0], hunt.player.pos, 0.0, "test", false)
	plain.strike(plain.enemies[0], 1.0, plain.player.skills[0], plain.player.pos, 0.0, "test", false)
	if not is_equal_approx(hunt.dealt, plain.dealt * Config.TRAITS.hunter.damage):
		out.append("traits: 상극사냥 did %.2f to the metal bulgasari, not 1.25x %.2f" % [hunt.dealt, plain.dealt])
	# 뒷받침: stronger in the skill slot, not in the main one.
	var sup := Skill.assemble("swordsman", "skill", _slot("", "fire", 1, "support"))
	var sup_main := Skill.assemble("swordsman", "main", _slot("", "fire", 1, "support"))
	if not is_equal_approx(sup.strength, Config.TRAITS.support.strength) or not is_equal_approx(sup_main.strength, 1.0):
		out.append("traits: 뒷받침 is %.2f in the skill slot and %.2f in the main one, not 1.4 and 1" % [sup.strength, sup_main.strength])
	# 불씨터짐: a burning enemy bursts when it dies.
	w = _scene(_b("swordsman", _slot("", "fire", 1, "ember")), [Vector2(30, 0), Vector2(30, 20)])
	a = w.enemies[0]
	a.dummy = false
	w.strike(a, 0.0, w.player.skills[0], w.player.pos, 0.0, "test", false)
	w.strike(a, 10.0, w.player.skills[0], w.player.pos, 0.0, "test", false)
	if w.events.filter(func(ev): return ev.kind == "burst").is_empty():
		out.append("traits: 불씨터짐 did not burst when the burning enemy died")
	# 숯불: burn stacks 2 higher.
	w = _scene(_b("swordsman", _slot("", "fire", 1, "charcoal")), [Vector2(30, 0)])
	for i in 9:
		w.strike(w.enemies[0], 0.0, w.player.skills[0], w.player.pos, 0.0, "test", false)
	if w.enemies[0].burn_stacks != Config.SPIRITS.fire.stacks + 2:
		out.append("traits: 숯불 stacked %d, not %d" % [w.enemies[0].burn_stacks, Config.SPIRITS.fire.stacks + 2])
	# 서리깨짐: a thawing enemy slows those round it.
	w = _scene(_b("swordsman", _slot("", "water", 1, "frostbreak")), [Vector2(30, 0), Vector2(30, 30)])
	for i in 3:
		w.strike(w.enemies[0], 0.0, w.player.skills[0], w.player.pos, 0.0, "test", false)
	w.enemies[1].slow_left = 0
	_run(w, Config.SPIRITS.water.freeze + 2)
	if w.enemies[1].slow_left == 0:
		out.append("traits: 서리깨짐 did not slow the enemy beside it when it thawed")
	# 깊은물: slows 1.5x harder.
	var deep := Skill.assemble("swordsman", "main", _slot("", "water", 1, "deep"))
	w = _scene(_b("swordsman", _slot("", "water", 1, "deep")), [Vector2(30, 0)])
	w.strike(w.enemies[0], 0.0, deep, w.player.pos, 0.0, "test", false)
	if not is_equal_approx(w.enemies[0].slow, Config.SPIRITS.water.slow * 1.5):
		out.append("traits: 깊은물 slowed %.2f, not 1.5x" % w.enemies[0].slow)
	# 뿌리: holds it in place instead of pushing.
	w = _scene(_b("swordsman", _slot("", "wood", 1, "root")), [Vector2(60, 0)], false)
	w.strike(w.enemies[0], 0.0, w.player.skills[0], w.player.pos, 0.0, "test", false)
	var at: Vector2 = w.enemies[0].pos
	_run(w, 20)
	if w.enemies[0].pos.distance_to(at) > 2.0:
		out.append("traits: 뿌리 did not hold the enemy still")
	# 숲기운: every 4 kills heal 1.
	w = _scene(_b("swordsman", _slot("", "wood", 1, "forest")), [Vector2(30, 0), Vector2(30, 10), Vector2(30, 20), Vector2(30, 30)])
	w.player.hp = 2
	for e in w.enemies.duplicate():
		e.dummy = false
		w.strike(e, 10.0, w.player.skills[0], w.player.pos, 0.0, "test", false)
	if w.player.hp != 3:
		out.append("traits: 숲기운: 4 kills left him at %d hp, not 3" % w.player.hp)
	# 자석: a chain pulls its target in.
	w = _scene(_b("swordsman", _slot("", "metal", 1, "magnet")), [Vector2(30, 0), Vector2(30, 50)])
	w.strike(w.enemies[0], 1.0, w.player.skills[0], w.player.pos, 0.0, "test", false)
	if w.enemies[1].pos.distance_to(w.enemies[0].pos) >= 50.0 - Config.TRAITS.magnet.pull + 0.5:
		out.append("traits: 자석 did not pull the chained enemy in")
	# 쇳소리: a chain jumps once more.
	w = _scene(_b("swordsman", _slot("", "metal", 1, "clang")), [Vector2(30, 0), Vector2(30, 40), Vector2(30, 80)])
	w.strike(w.enemies[0], 1.0, w.player.skills[0], w.player.pos, 0.0, "test", false)
	if w.events.filter(func(ev): return ev.kind == "chain").size() != 2:
		out.append("traits: 쇳소리 did not make the chain jump twice")
	return out


## The 8 gear options, each on the number it names (하 to 상).
static func _options() -> Array:
	var out := []
	var base := Skill.assemble("swordsman", "main", Skill.empty_slot())
	var bsk := Skill.assemble("swordsman", "skill", Skill.empty_slot())
	var lo := Skill.assemble("swordsman", "main", _slot("", "", 1, "", "sharp", 0.0))
	var hi := Skill.assemble("swordsman", "main", _slot("", "", 1, "", "sharp", 1.0))
	if not is_equal_approx(lo.sharp, 0.10) or not is_equal_approx(hi.sharp, 0.20):
		out.append("options: 날카로움 하/상 give %.2f/%.2f, not 0.10/0.20" % [lo.sharp, hi.sharp])
	var light := Skill.assemble("swordsman", "main", _slot("", "", 1, "", "light", 1.0))
	if light.ready >= base.ready:
		out.append("options: 가벼움 did not quicken the attack")
	var long := Skill.assemble("swordsman", "main", _slot("", "", 1, "", "long", 1.0))
	if not is_equal_approx(long.sweeps[0].reach, base.sweeps[0].reach * 1.2):
		out.append("options: 긴손 상 reaches %.1f, not 1.2x" % long.sweeps[0].reach)
	var breath := Skill.assemble("swordsman", "skill", _slot("", "", 1, "", "breath", 1.0))
	if breath.cooldown != roundi(bsk.cooldown * 0.8):
		out.append("options: 짧은숨 상 left the cooldown at %d, not %d" % [breath.cooldown, roundi(bsk.cooldown * 0.8)])
	var w := _scene(_b("swordsman", _slot("", "", 1, "", "vital", 1.0)), [Vector2(30, 0)])
	var crits := 0
	for i in 400:
		var was: float = w.dealt
		w.strike(w.enemies[0], 1.0, w.player.skills[0], w.player.pos, 0.0, "test", false)
		if w.dealt - was > 1.2:
			crits += 1
	if crits < 40 or crits > 80: # 15% of 400 is 60
		out.append("options: 급소 상 critted %d of 400 blows, not about 60" % crits)
	w = _scene(_b("swordsman", _slot("", "", 1, "", "finish", 1.0)), [Vector2(30, 0)], false)
	var e = w.enemies[0]
	e.hp = 1.0
	var was2: float = w.dealt
	w.strike(e, 0.5, w.player.skills[0], w.player.pos, 0.0, "test", false)
	if not is_equal_approx(w.dealt - was2, 0.5 * 1.3):
		out.append("options: 마무리 상 did %.2f to an enemy below half, not 1.3x" % (w.dealt - was2))
	w = _scene(_b("swordsman", _slot("", "", 1, "", "step", 1.0)), [])
	var from: Vector2 = w.player.pos
	w.step(_frame(["right"]))
	if not is_equal_approx(w.player.pos.x - from.x, Config.PLAYER.speed * 1.1 * Config.STEP):
		out.append("options: 발걸음 상 did not make him 10% quicker")
	for g in [[0.0, 8], [0.5, 6], [1.0, 4]]: # 하 8, 중 6, 상 4 kills a heal (자는 동안 정한 것)
		w = _scene(_b("swordsman", _slot("", "", 1, "", "vigor", g[0])), [], false)
		w.player.hp = 2
		var at: Array = []
		for k in g[1]:
			var foe := Enemy.new(w.player.pos + Vector2(30, 0), k + 1)
			w.enemies.append(foe)
			w.strike(foe, 10.0, w.player.skills[0], w.player.pos, 0.0, "test", false)
			at.append(w.player.hp)
		if at[g[1] - 2] != 2 or at[g[1] - 1] != 3:
			out.append("options: 생기 (grade %.1f) healed after %s kills, not after every %d" % [g[0], at, g[1]])
	return out


## Hardness: the bulgasari takes half; pierce (은장도) takes it whole.
static func _hardness() -> Array:
	var out := []
	var plain := _scene(_b("swordsman"), [Vector2(30, 0)], true, "bulgasari")
	var knife := _scene(_b("swordsman", _slot("knife")), [Vector2(30, 0)], true, "bulgasari")
	plain.strike(plain.enemies[0], 1.0, plain.player.skills[0], plain.player.pos, 0.0, "test", false)
	knife.strike(knife.enemies[0], 1.0, knife.player.skills[0], knife.player.pos, 0.0, "test", false)
	if not is_equal_approx(plain.dealt, Config.ENEMIES.bulgasari.hard) or not is_equal_approx(knife.dealt, 1.0):
		out.append("hardness: the bulgasari took %.2f from a plain blow and %.2f from a piercing one, not %.2f and 1" % [plain.dealt, knife.dealt, Config.ENEMIES.bulgasari.hard])
	return out


## Builds read from the command line, Korean or ids; wrong ones say what was wrong.
static func _builds() -> Array:
	var out := []
	var r := Build.parse("검객,큰부채,화2,방울,목1")
	var b: Dictionary = r.build
	if r.error != "" or b.character != "swordsman" or b.slots[0].gear != "fan" or b.slots[0].spirit != "fire" or b.slots[0].level != 2 or b.slots[1].gear != "bell" or b.slots[1].spirit != "wood":
		out.append("builds: the example build did not read (%s, %s)" % [r.error, Build.say(b)])
	r = Build.parse("archer,knife:sharp:high,water3:deep,-,metal1:clang")
	b = r.build
	if r.error != "" or b.slots[0].option != "sharp" or b.slots[0].grade != 1.0 or b.slots[0].trait != "deep" or b.slots[1].gear != "" or b.slots[1].trait != "clang":
		out.append("builds: the id build did not read (%s, %s)" % [r.error, Build.say(b)])
	r = Build.parse("도사,방울:날카로움상")
	if r.error != "" or r.build.slots[0].option != "sharp" or r.build.slots[0].grade != 1.0:
		out.append("builds: 방울:날카로움상 did not read")
	for bad in ["무당", "검객,부채", "검객,-,화4", "검객,-,화1:깊은물", "검객,-,-,-,-,-"]:
		if Build.parse(bad).error == "":
			out.append("builds: \"%s\" read without an error" % bad)
	return out


## Resonances: one set for a character + gear + spirit is laid over the basic reading (and only for that combo).
static func _resonance() -> Array:
	var out := []
	var fake := { Skill.resonance_key("swordsman", "fan", "fire"): { "set": { "damage": 9.0 } } }
	var on := Skill.assemble("swordsman", "main", _slot("fan", "fire"), fake)
	var off := Skill.assemble("swordsman", "main", _slot("fan", "water"), fake)
	if not is_equal_approx(on.damage, 9.0) or on.resonance == "" or is_equal_approx(off.damage, 9.0):
		out.append("resonance: a resonance did not lay over its own combo only")
	return out


## Combinations as scenes. Archer + 삼작노리개: three arrows fan out and hit three spread enemies.
static func _fan_arrows() -> Array:
	var w := _scene(_b("archer", _slot("norigae")), [Vector2(150, 0), Vector2(150, 40), Vector2(150, -40)])
	w.step(_frame([], -1, ["attack"]))
	var hits := 0
	for i in 90:
		w.step(_frame())
		hits += w.events.filter(func(ev): return ev.kind == "hit").size()
	var each: float = Config.CHARACTERS.archer.main.damage * Config.FORMS.multi.archer.main.mul.damage
	if hits != 3 or not is_equal_approx(w.dealt, 3.0 * each):
		return ["scene: the archer's three fanned arrows hit %d times for %.2f, not once on each of three enemies (%.2f)" % [hits, w.dealt, 3.0 * each]]
	return []


## Dosa + 은장도 in the skill slot: a band seal along the aim cuts a line of enemies, the hard one at full.
static func _band_seal() -> Array:
	var w := _scene(_b("dosa", {}, _slot("knife")), [Vector2(40, 0), Vector2(90, 0), Vector2(140, 0)], true)
	w.enemies[2] = Enemy.new(w.player.pos + Vector2(140, 0), 3, "bulgasari")
	w.enemies[2].dummy = true
	w.step(_frame([], -1, ["skill"]))
	_run(w, Config.CHARACTERS.dosa.skill.fire + 2)
	if w.zones.size() != 1 or w.zones[0].shape != "band":
		return ["scene: the dosa's 은장도 skill did not lay one band seal"]
	var d: float = w.dealt
	if not is_equal_approx(d, 3.0 * Config.CHARACTERS.dosa.skill.damage):
		return ["scene: the band seal's first tick did %.2f to the line of three, not %.2f (the hard one whole)" % [d, 3.0 * Config.CHARACTERS.dosa.skill.damage]]
	return []


## Archer's rain: lands where it marked, delay steps later, on the nearest enemy.
static func _rain_lands() -> Array:
	var w := _scene(_b("archer"), [Vector2(160, 30)])
	w.step(_frame([], -1, ["skill"]))
	_run(w, Config.CHARACTERS.archer.skill.fire - 1)
	if w.rains.size() != 1 or w.rains[0].pos != w.enemies[0].pos:
		return ["scene: the rain did not mark the nearest enemy"]
	var d0: float = w.dealt
	_run(w, Config.CHARACTERS.archer.skill.delay - 1)
	if w.dealt != d0:
		return ["scene: the rain landed before its delay"]
	_run(w, 2)
	if not is_equal_approx(w.dealt - d0, Config.CHARACTERS.archer.skill.damage):
		return ["scene: the rain did %.2f when it landed, not %.2f" % [w.dealt - d0, Config.CHARACTERS.archer.skill.damage]]
	return []


## Swordsman + 삼작노리개 in the skill slot: three short dashes, turning between them.
static func _multi_rush() -> Array:
	var w := _scene(_b("swordsman", {}, _slot("norigae")), [])
	var dashes := 0
	w.step(_frame([], -1, ["skill"]))
	for i in 80:
		w.step(_frame([], 16)) # steering down
		dashes += w.events.filter(func(ev): return ev.kind == "dash").size()
	if dashes != 3:
		return ["scene: the multi rush dashed %d times, not 3" % dashes]
	if w.player.pos.y <= Config.PLAYER.start.y + 1.0:
		return ["scene: steering down between dashes did not turn the rush"]
	return []


## Dosa's charm: it flies, and bursts on the first enemy it meets, cutting the one beside it too.
static func _charm_burst() -> Array:
	var w := _scene(_b("dosa"), [Vector2(100, 0), Vector2(110, 18)])
	w.step(_frame([], -1, ["attack"]))
	_run(w, 80)
	var want: float = Config.CHARACTERS.dosa.main.damage + Config.CHARACTERS.dosa.main.burst_damage
	if not is_equal_approx(w.dealt, want):
		return ["scene: the charm did %.2f to the pair, not %.2f (the hit and the burst)" % [w.dealt, want]]
	return []
