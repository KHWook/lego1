## How the 12 cells (character × form, both slots) compare, to find a cell that outclasses the rest and one nobody
## would pick (docs/CONCEPT.md: 숫자는 첫 값이다. --variety로 압도적인 칸과 아무도 쓰지 않는 칸을 찾아 맞춘다).
## For each cell (and the bare character, "-"): damage a second on one still target, a tight crowd of seven, a line of
## five, three spread round him and one hard target (the bulgasari), each with him standing where his skill reaches;
## and the bot playing
## the segment with that gear in that slot. A cell's score is the geometric mean of its damages, each over the
## same character's with nothing in the slot (the forms are balanced within a character: docs/CONCEPT.md, 장비 형태:
## 공통 규칙); above DOMINANT it is flagged 압도적, below UNUSED 안 쓰임. A tuning aid: ./verify --variety.
extends RefCounted

const World := preload("res://src/sim/world.gd")
const Enemy := preload("res://src/sim/enemy.gd")
const InputFrame := preload("res://src/sim/input_frame.gd")
const Config := preload("res://src/sim/config.gd")
const Skill := preload("res://src/sim/skill.gd")
const Build := preload("res://src/sim/build.gd")
const Bot := preload("res://src/bot.gd")
const Balance := preload("res://tools/balance.gd")

const MAIN_SECONDS := 10
const SKILL_SECONDS := 24
const BOT_SEEDS := 3
static var held_last := 0.0 # enemy-seconds held a second in the last crowd measured (World.held)
const DOMINANT := 1.3 # the target is 0.8-1.2 and 0.7-1.3 is accepted (자는 동안 정한 것): flagged only outside that
const UNUSED := 0.7
const SCENARIOS := ["single", "crowd", "spread", "line", "hard"]
const NEAR := 30.0 # where a melee skill's user stands from its target
const CROWD_RING := 26.0
const SPREAD := deg_to_rad(15.0) # the spread three stand this far apart round him
const LINE_GAP := 24.0


## The targets of a scenario, as offsets from him (he faces right), and their kind.
static func targets(scenario: String, d: float) -> Array:
	match scenario:
		"crowd":
			var out := [Vector2(d, 0)]
			for i in 6:
				out.append(Vector2(d, 0) + Vector2.from_angle(TAU * i / 6.0) * CROWD_RING)
			return out
		"spread":
			return [Vector2(d, 0), Vector2(d, 0).rotated(SPREAD), Vector2(d, 0).rotated(-SPREAD)]
		"line":
			var out2 := []
			for i in 5:
				out2.append(Vector2(d - LINE_GAP * 2.0 + LINE_GAP * i, 0))
			return out2
	return [Vector2(d, 0)]


## Where he stands from his target for a skill: in reach, as a player would.
static func stand(s: Dictionary) -> float:
	match s.kind:
		"melee":
			return NEAR
		"rush":
			return Skill.reach_of(s) * 0.7
		"shot":
			return minf(120.0, s.range * 0.6)
	return minf(120.0, s.reach * 0.6)


## Damage a second that slot's skill does in a scenario, him standing still and using it whenever he can.
static func dps(build: Dictionary, slot: int, scenario: String, options: Dictionary = {}) -> float:
	var w := World.new(1, build, true, options)
	w.plan = [{ "at": INF, "pos": Vector2.ZERO, "kind": "dokkaebi" }]
	var s: Dictionary = w.player.skills[slot]
	var at: Vector2 = w.player.pos
	for i in targets(scenario, stand(s)).size():
		var e := Enemy.new(at + targets(scenario, stand(s))[i], i + 1, "bulgasari" if scenario == "hard" else "dokkaebi")
		e.dummy = true
		w.enemies.append(e)
	w.player.face = Vector2.RIGHT
	var seconds := MAIN_SECONDS if slot == 0 else SKILL_SECONDS
	for i in seconds * 60:
		var f := InputFrame.new()
		if slot == 0:
			f.held["attack"] = true
		else:
			f.pressed["skill"] = true
		if w.player.action == "": # a rush carries him off: each use starts from his place
			w.player.pos = at
			w.player.face = Vector2.RIGHT
		w.step(f)
	if scenario == "crowd":
		held_last = w.held / seconds
	return w.dealt / seconds


static func _cell_build(character: String, slot: int, gear: String) -> Dictionary:
	var b := Build.basic(character)
	b.slots[slot].gear = gear
	return b


static func run() -> String:
	var lines := []
	for slot in [0, 1]:
		lines.append("variety: %s slot. Damage a second: one target / crowd of 7 / spread 3 / line of 5 / hard; held: crowd-enemy-seconds held a second; bot: the segment it reaches without cards (6 = won), mean of %d seeds; score: against the same character with nothing in the slot (기본 = 1.00), target 0.8-1.2, flagged outside 0.7-1.3" % ["main attack" if slot == 0 else "skill", BOT_SEEDS])
		var flagged := []
		for c in Config.CHARACTERS:
			var base := {}
			for gear in [""] + Config.GEAR.keys():
				var b := _cell_build(c, slot, gear)
				var row := {}
				for sc in SCENARIOS:
					row[sc] = dps(b, slot, sc)
					if sc == "crowd":
						row["held"] = held_last
				if gear == "":
					base = row
				var reached := 0.0
				for seed_value in range(1, BOT_SEEDS + 1):
					var r := Balance.play(seed_value, b, false)
					reached += (r.segment + (1 if r.phase == "won" else 0)) / float(BOT_SEEDS)
				var score := 1.0
				var best := ""
				var best_ratio := 0.0
				for sc in SCENARIOS:
					var floor_dps: float = maxf(0.05, base[sc] * 0.05)
					var ratio: float = maxf(row[sc], floor_dps) / maxf(base[sc], floor_dps)
					score *= ratio
					if ratio > best_ratio:
						best_ratio = ratio
						best = sc
				score = pow(score, 1.0 / SCENARIOS.size())
				var gear_name: String = Config.GEAR[gear].name if gear != "" else "-"
				var form: String = Config.FORMS[Config.GEAR[gear].form].name if gear != "" else "기본"
				var flag := ""
				if gear != "" and score >= DOMINANT:
					flag = "  <- 압도적"
					flagged.append("%s %s" % [Config.CHARACTERS[c].name, form])
				elif gear != "" and score <= UNUSED:
					flag = "  <- 안 쓰임"
					flagged.append("%s %s" % [Config.CHARACTERS[c].name, form])
				var vals := " / ".join(SCENARIOS.map(func(sc): return "%5.2f" % row[sc]))
				lines.append("  %s %-6s %-5s %s  held %4.2f  bot %.1f  score %.2f%s%s" % [Config.CHARACTERS[c].name, gear_name,
					form, vals, row.held, reached, score,
					("  best at %s x%.2f" % [best, best_ratio]) if gear != "" else "", flag])
		lines.append("variety: %s slot: %s" % ["main" if slot == 0 else "skill",
			("flagged " + ", ".join(flagged)) if not flagged.is_empty() else "no cell outclasses its character's others or falls far behind"])
	lines.append(_spirits())
	lines.append(_resonances())
	return "\n".join(lines)


## The four spirits at level 1 and 2 on each character's main attack with 방울 (fast stacks effects best), on the crowd
## (the metal chain needs a neighbour).
static func _spirits() -> String:
	var out := ["variety: spirits on the main attack with 방울, damage a second on the crowd of 7, level 1 / level 2 (held: crowd-enemy-seconds held a second)"]
	for c in Config.CHARACTERS:
		var none := dps(_cell_build(c, 0, "bell"), 0, "crowd")
		var none_held: float = held_last
		var cells := []
		for sp in Config.SPIRITS:
			var vals := []
			for lv in [1, 2]:
				var b := _cell_build(c, 0, "bell")
				b.slots[0].spirit = sp
				b.slots[0].level = lv
				vals.append(dps(b, 0, "crowd"))
				vals.append(held_last)
			cells.append("%s %.2f/%.2f (held %.2f/%.2f)" % [Config.SPIRITS[sp].name, vals[0], vals[2], vals[1], vals[3]])
		out.append("  %s: none %.2f (held %.2f); %s" % [Config.CHARACTERS[c].name, none, none_held, "; ".join(cells)])
	return "\n".join(out)


## Each resonance (Config.RESONANCES) against the same character, gear and spirit with resonances off: the geometric
## mean over the scenarios of its slot's damage. The rule (docs/sessions/5-content.md): a resonance may go a little
## over 1.3, but one over RESONANCE_MOST is tuned down.
const RESONANCE_MOST := 1.6


static func _resonances() -> String:
	var out := ["variety: resonances, damage a second with / without the resonance (same parts), %s; score: geometric mean, may pass 1.3 a little, tuned above %.1f" % [" / ".join(SCENARIOS), RESONANCE_MOST]]
	var flagged := []
	for key in Config.RESONANCES:
		var r: Dictionary = Config.RESONANCES[key]
		var parts: PackedStringArray = key.split("/")
		var slot := 1 if r.get("slot", "main") == "skill" else 0
		var b := Build.basic(parts[0])
		b.slots[slot].gear = parts[1]
		b.slots[slot].spirit = parts[2]
		var score := 1.0
		var vals := []
		for sc in SCENARIOS:
			var on := dps(b, slot, sc)
			var off := dps(b, slot, sc, { "no_resonance": true })
			var floor_dps: float = maxf(0.05, off * 0.05)
			score *= maxf(on, floor_dps) / maxf(off, floor_dps)
			vals.append("%4.2f/%4.2f" % [on, off])
		score = pow(score, 1.0 / SCENARIOS.size())
		var flag := ""
		if score > RESONANCE_MOST:
			flag = "  <- 너무 셈"
			flagged.append(r.name)
		elif score > DOMINANT:
			flag = "  (1.3 조금 넘음: 허용)"
		out.append("  %-6s %s  score %.2f%s" % [r.name, "  ".join(vals), score, flag])
	out.append("variety: resonances: %s" % (("tune " + ", ".join(flagged)) if not flagged.is_empty() else "none above %.1f" % RESONANCE_MOST))
	return "\n".join(out)
