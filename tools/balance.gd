## How the bot (src/bot.gd) fares in the segment over many seeds: whether it clears the wave or falls, when, with how
## much hp, after how many kills. A tuning aid: ./verify --balance.
extends RefCounted

const World := preload("res://src/sim/world.gd")
const Bot := preload("res://src/bot.gd")
const Config := preload("res://src/sim/config.gd")
const Build := preload("res://src/sim/build.gd")

const SEEDS := 20
const MOST := 60 * 240 # steps before a run that has not ended is called (it should never come to this)


## One run: { seed, phase, time, hp, kills, came }.
static func play(seed_value: int, build: Dictionary = {}) -> Dictionary:
	var w = World.new(seed_value, build)
	var bot = Bot.new()
	for s in MOST:
		w.step(bot.frame(w))
		if w.phase != "fight":
			break
	return { "seed": seed_value, "phase": w.phase, "time": w.time, "hp": w.player.hp, "kills": w.kills,
		"came": w.came + w.plan.size() }


static func run(build: Dictionary = {}, seeds := SEEDS) -> String:
	var b: Dictionary = build if not build.is_empty() else Build.basic()
	var lines := ["balance: the bot as %s in one segment (%.0f s wave), seeds 1-%d" % [Build.say(b), Config.WAVE.length, seeds]]
	var cleared := 0
	var hp_left := 0
	var fell_at := []
	for s in range(1, seeds + 1):
		var r := play(s, b)
		lines.append("  seed %2d: %-5s at %5.1fs, hp %d/%d, %d of %d dokkaebi down" % [s, r.phase, r.time, r.hp,
			Config.PLAYER.hp, r.kills, r.came])
		if r.phase == "clear":
			cleared += 1
			hp_left += r.hp
		elif r.phase == "dead":
			fell_at.append(r.time)
	var mean_fell := 0.0
	for t in fell_at:
		mean_fell += t / fell_at.size()
	lines.append("balance: cleared %d of %d (hp left on average %.1f); fell in %d%s" % [cleared, seeds,
		float(hp_left) / maxi(1, cleared), fell_at.size(), (", on average at %.1fs" % mean_fell) if not fell_at.is_empty() else ""])
	return "\n".join(lines)
