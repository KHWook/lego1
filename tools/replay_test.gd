## Plays the bot session in tests/replay_script.gd through the real World twice and checks: (D) both runs match step
## for step, (E1) the world told the view about every kill and every hit on the swordsman, and (G2) the run matches
## tests/golden/replay.json. Marks are hashes of the world state once per second.
extends RefCounted

const World := preload("res://src/sim/world.gd")
const Bot := preload("res://src/bot.gd")
const Config := preload("res://src/sim/config.gd")
const ReplayScript := preload("res://tests/replay_script.gd")
const Build := preload("res://src/sim/build.gd")
const GOLDEN := "res://tests/golden/replay.json"


static func digest(w) -> String:
	var p = w.player
	var nums := PackedFloat64Array([w.time, w.steps, w.freeze, w.came, w.kills, w.plan.size(), w.enemies.size(),
		p.pos.x, p.pos.y, p.vel.x, p.vel.y, p.face.x, p.face.y, p.aim.x, p.aim.y, p.hp, p.act_t, p.invuln,
		p.skill_cool, p.roll_cool, p.walked, w.dealt, w.shots.size(), w.rains.size(), w.zones.size(), w.loot.size(), w.hazards.size(), w.scraps.size(), w.ally_down])
	if w.ally != null:
		nums.append_array([w.ally.pos.x, w.ally.pos.y, w.ally.hp, w.ally.act_t])
	for e in w.enemies:
		nums.append_array([e.pos.x, e.pos.y, e.hp, e.t, e.cool, e.stagger, e.face.x, e.face.y, e.burn_stacks, e.slow, e.frozen, e.layers, e.layer_hp, e.stage, int(e.hidden), e.hardened])
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(nums.to_byte_array())
	var states := ",".join(w.enemies.map(func(e): return e.state))
	ctx.update(("%s|%s|%s|%s|%s" % [w.rng.state(), w.phase, p.action, states, JSON.stringify(w.loot)]).to_utf8_buffer())
	return ctx.finish().hex_encode().substr(0, 16)


static func play(session: Dictionary, steps: int = ReplayScript.STEPS) -> Dictionary:
	var seed_value: int = session.seed
	var w = World.new(seed_value, Build.parse(session.build).build, true, session.get("options", {}))
	var bot = Bot.new()
	var marks := []
	var told := {} # how many events of each kind the world reported
	var lost := 0 # hp lost to hits (heals do not count back)
	var done := 0
	for s in steps:
		var hp_was: int = w.player.hp
		w.step(bot.frame(w))
		lost += maxi(0, hp_was - w.player.hp)
		for ev in w.events:
			told[ev.kind] = told.get(ev.kind, 0) + 1
			if ev.kind == "hurt": # a blow can take more than one (저승차사's name, a grown 어둑시니)
				told["hurt_hp"] = told.get("hurt_hp", 0) + ev.get("amount", 1)
		if (s + 1) % 60 == 0:
			marks.append(digest(w))
		done = s + 1
		if w.phase == "won" or w.phase == "dead":
			marks.append(digest(w))
			break
	var p = w.player
	return { "seed": seed_value, "build": session.build, "steps": done, "summary": { "phase": w.phase, "time": snappedf(w.time, 0.01),
		"hp": p.hp, "kills": w.kills, "came": w.came, "segment": w.segment + 1, "lost": lost, "cards": w.taken }, "events": told, "marks": marks }


## E1: what is wrong with the events of a run, or "" when they are complete: every kill and every hit on the
## swordsman must be told, or an effect (and later a sound) goes missing.
static func untold(run: Dictionary) -> String:
	var kills: int = run.events.get("kill", 0)
	var hurts: int = run.events.get("hurt_hp", 0)
	var lost: int = run.summary.lost
	if kills == run.summary.kills and hurts == lost:
		return ""
	return "events: world.events told of %d kills and %d hp of hits on him, but %d dokkaebi fell and he lost %d hp. Fix: tell() wherever a kill or a hit on him happens (E1)." % [kills, hurts, run.summary.kills, lost]


## Returns [ok: bool, message: String].
static func run(update: bool) -> Array:
	var runs := []
	for session in ReplayScript.SESSIONS:
		var a := play(session)
		var b := play(session)
		for i in a.marks.size():
			if a.marks[i] != b.marks[i]:
				return [false, "replay: NOT deterministic (%s), runs differ at second %d. Something read the clock, an unseeded random, or engine state (D1-D3, S1)." % [session.build, i + 1]]
		if untold(a) != "":
			return [false, untold(a)]
		runs.append(a)
	var summary := "; ".join(runs.map(func(r): return _say(r)))
	if update:
		var f := FileAccess.open(GOLDEN, FileAccess.WRITE)
		f.store_string(JSON.stringify({ "runs": runs }, "  ") + "\n")
		return [true, "replay: golden re-recorded (%s). Add a docs/DECISIONS.md entry saying what changed and why." % summary]
	if not FileAccess.file_exists(GOLDEN):
		return [false, "replay: no golden yet. Record it on purpose: ./verify --update-golden"]
	var g = JSON.parse_string(FileAccess.get_file_as_string(GOLDEN))
	if not g.has("runs") or g.runs.size() != runs.size():
		return [false, "replay: the golden holds other sessions than tests/replay_script.gd. If they changed on purpose: ./verify --update-golden and a DECISIONS entry."]
	for k in runs.size():
		var a: Dictionary = runs[k]
		var gr: Dictionary = g.runs[k]
		for i in a.marks.size():
			if i >= gr.marks.size() or a.marks[i] != gr.marks[i]:
				return [false, "replay: deterministic, but %s differs from the golden at second %d (now: %s; golden: %s). If gameplay changed on purpose: ./verify --update-golden and a DECISIONS entry. Never edit the golden by hand." % [a.build, i + 1, _say(a), _say(gr)]]
	return [true, "replay: deterministic and matches golden (%s)" % summary]


static func _say(r: Dictionary) -> String:
	var m: Dictionary = r.summary
	return "%s: %s in segment %d at %.1fs, hp %d, %d down, %d cards" % [r.build, m.phase, m.get("segment", 1), m.time, m.hp, m.kills, m.get("cards", []).size()]
