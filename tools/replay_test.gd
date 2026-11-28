## Plays the bot session in tests/replay_script.gd through the real World twice and checks: (D) both runs match step
## for step, (E1) the world told the view about every kill and every hit on the swordsman, and (G2) the run matches
## tests/golden/replay.json. Marks are hashes of the world state once per second.
extends RefCounted

const World := preload("res://src/sim/world.gd")
const Bot := preload("res://src/bot.gd")
const Config := preload("res://src/sim/config.gd")
const ReplayScript := preload("res://tests/replay_script.gd")
const GOLDEN := "res://tests/golden/replay.json"


static func digest(w) -> String:
	var p = w.player
	var nums := PackedFloat64Array([w.time, w.steps, w.freeze, w.came, w.kills, w.plan.size(), w.enemies.size(),
		p.pos.x, p.pos.y, p.vel.x, p.vel.y, p.face.x, p.face.y, p.aim.x, p.aim.y, p.hp, p.act_t, p.invuln,
		p.dash_cool, p.roll_cool, p.walked])
	for e in w.enemies:
		nums.append_array([e.pos.x, e.pos.y, e.hp, e.t, e.cool, e.stagger, e.face.x, e.face.y])
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(nums.to_byte_array())
	var states := ",".join(w.enemies.map(func(e): return e.state))
	ctx.update(("%s|%s|%s|%s" % [w.rng.state(), w.phase, p.action, states]).to_utf8_buffer())
	return ctx.finish().hex_encode().substr(0, 16)


static func play(seed_value: int = ReplayScript.SEED, steps: int = ReplayScript.STEPS) -> Dictionary:
	var w = World.new(seed_value)
	var bot = Bot.new()
	var marks := []
	var told := {} # how many events of each kind the world reported
	for s in steps:
		w.step(bot.frame(w))
		for ev in w.events:
			told[ev.kind] = told.get(ev.kind, 0) + 1
		if (s + 1) % 60 == 0:
			marks.append(digest(w))
	var p = w.player
	return { "seed": seed_value, "steps": steps, "summary": { "phase": w.phase, "time": snappedf(w.time, 0.01),
		"hp": p.hp, "kills": w.kills, "came": w.came }, "events": told, "marks": marks }


## E1: what is wrong with the events of a run, or "" when they are complete: every kill and every hit on the
## swordsman must be told, or an effect (and later a sound) goes missing.
static func untold(run: Dictionary) -> String:
	var kills: int = run.events.get("kill", 0)
	var hurts: int = run.events.get("hurt", 0)
	var lost: int = Config.PLAYER.hp - run.summary.hp
	if kills == run.summary.kills and hurts == lost:
		return ""
	return "events: world.events told of %d kills and %d hits on him, but %d dokkaebi fell and he lost %d hp. Fix: tell() wherever a kill or a hit on him happens (E1)." % [kills, hurts, run.summary.kills, lost]


## Returns [ok: bool, message: String].
static func run(update: bool) -> Array:
	var a := play()
	var b := play()
	for i in a.marks.size():
		if a.marks[i] != b.marks[i]:
			return [false, "replay: NOT deterministic, runs differ at second %d. Something read the clock, an unseeded random, or engine state (D1-D3, S1)." % (i + 1)]
	if untold(a) != "":
		return [false, untold(a)]
	var summary := _say(a.summary)
	if update:
		var f := FileAccess.open(GOLDEN, FileAccess.WRITE)
		f.store_string(JSON.stringify(a, "  ") + "\n")
		return [true, "replay: golden re-recorded (%s). Add a docs/DECISIONS.md entry saying what changed and why." % summary]
	if not FileAccess.file_exists(GOLDEN):
		return [false, "replay: no golden yet. Record it on purpose: ./verify --update-golden"]
	var g = JSON.parse_string(FileAccess.get_file_as_string(GOLDEN))
	if g.marks.size() != a.marks.size():
		return [false, "replay: the run is %d seconds but the golden is %d. If that changed on purpose: ./verify --update-golden and a DECISIONS entry." % [a.marks.size(), g.marks.size()]]
	for i in a.marks.size():
		if a.marks[i] != g.marks[i]:
			return [false, "replay: deterministic, but differs from the golden at second %d (now: %s; golden: %s). If gameplay changed on purpose: ./verify --update-golden and a DECISIONS entry. Never edit the golden by hand." % [i + 1, summary, _say(g.summary)]]
	return [true, "replay: deterministic and matches golden (%s)" % summary]


static func _say(m: Dictionary) -> String:
	return "%s at %.1fs, hp %d, %d of %d dokkaebi down" % [m.phase, m.time, m.hp, m.kills, m.came]
