## Plays the walk in tests/replay_script.gd through the real World twice and checks: (D) both runs match step for
## step, and (G2) the run matches tests/golden/replay.json. Marks are hashes of the world state once per second.
## (E1, the events adding up to the score, comes back when the world tells of something: stage 1.)
extends RefCounted

const World := preload("res://src/sim/world.gd")
const InputFrame := preload("res://src/sim/input_frame.gd")
const ReplayScript := preload("res://tests/replay_script.gd")
const GOLDEN := "res://tests/golden/replay.json"


static func digest(w) -> String:
	var p = w.player
	var nums := PackedFloat64Array([w.time, w.steps, w.schedule.size(), p.pos.x, p.pos.y, p.vel.x, p.vel.y,
		p.face.x, p.face.y, p.walked])
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(nums.to_byte_array())
	ctx.update(("%s|%d" % [w.rng.state(), w.events.size()]).to_utf8_buffer())
	return ctx.finish().hex_encode().substr(0, 16)


## The InputFrames of the walk, one per step.
static func frames() -> Array:
	var out := []
	for part in ReplayScript.PARTS:
		for i in part[0]:
			var f := InputFrame.new()
			for a in part[1]:
				f.held[a] = true
			f.stick = part[2]
			if i == 0:
				for a in part[3]:
					f.pressed[a] = true
			out.append(f)
	return out


static func play(seed_value: int = ReplayScript.SEED) -> Dictionary:
	var w = World.new(seed_value)
	var marks := []
	var s := 0
	for f in frames():
		w.step(f)
		s += 1
		if s % 60 == 0:
			marks.append(digest(w))
	var p = w.player
	return { "seed": seed_value, "steps": s, "summary": { "time": snappedf(w.time, 0.01), "x": snappedf(p.pos.x, 0.01),
		"y": snappedf(p.pos.y, 0.01), "walked": snappedf(p.walked, 0.01) }, "marks": marks }


## Returns [ok: bool, message: String].
static func run(update: bool) -> Array:
	var a := play()
	var b := play()
	for i in a.marks.size():
		if a.marks[i] != b.marks[i]:
			return [false, "replay: NOT deterministic, runs differ at second %d. Something read the clock, an unseeded random, or engine state (D1-D3, S1)." % (i + 1)]
	var summary := _say(a.summary)
	if update:
		var f := FileAccess.open(GOLDEN, FileAccess.WRITE)
		f.store_string(JSON.stringify(a, "  ") + "\n")
		return [true, "replay: golden re-recorded (%s). Add a docs/DECISIONS.md entry saying what changed and why." % summary]
	if not FileAccess.file_exists(GOLDEN):
		return [false, "replay: no golden yet. Record it on purpose: ./verify --update-golden"]
	var g = JSON.parse_string(FileAccess.get_file_as_string(GOLDEN))
	if g.marks.size() != a.marks.size():
		return [false, "replay: the walk is %d seconds but the golden is %d. If the walk changed on purpose: ./verify --update-golden and a DECISIONS entry." % [a.marks.size(), g.marks.size()]]
	for i in a.marks.size():
		if a.marks[i] != g.marks[i]:
			return [false, "replay: deterministic, but differs from the golden at second %d (now: %s; golden: %s). If gameplay changed on purpose: ./verify --update-golden and a DECISIONS entry. Never edit the golden by hand." % [i + 1, summary, _say(g.summary)]]
	return [true, "replay: deterministic and matches golden (%s)" % summary]


static func _say(m: Dictionary) -> String:
	return "at %.1fs the swordsman stands at (%.1f, %.1f) after walking %.1f px" % [m.time, m.x, m.y, m.walked]
