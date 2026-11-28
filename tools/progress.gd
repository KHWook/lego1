## How a profile grows over many expeditions (docs/CONCEPT.md, 구조에 미치는 영향: 봇의 --progress): the bot plays
## expedition after expedition on one profile, brings each home (Profile.return_from), and at the inn merges, melts,
## buys every unlock it can and puts its best things on (Bot.spend). It shows, run by run, how it went, what it
## earned, how the bag fills and what opened; then, over several profiles, the run by which everything was open.
## The target (docs/sessions/4-loop.md): every MVP unlock open between runs 10 and 20. A tuning aid: ./verify --progress.
extends RefCounted

const World := preload("res://src/sim/world.gd")
const Bot := preload("res://src/bot.gd")
const Config := preload("res://src/sim/config.gd")
const Profile := preload("res://src/sim/profile.gd")

const RUNS := 20
const PROFILES := 5
const MOST := 60 * 60 * 20


## One expedition on profile p: played by the bot, brought home, then the inn. Returns the line about it.
static func expedition(p, seed_value: int) -> Dictionary:
	var w = World.new(seed_value, p.build(), true, p.world_options())
	var bot = Bot.new()
	for s in MOST:
		w.step(bot.frame(w))
		if w.phase == "won" or w.phase == "dead":
			break
	var ret: Dictionary = p.return_from(w)
	var bought: Array = Bot.spend(p)
	return { "won": ret.won, "segment": w.segment + 1, "earned": ret.inyeon, "parts": ret.parts, "kept": ret.kept.size(),
		"bought": bought }


## Runs one profile for runs expeditions; returns { lines, opened: unlock id -> run, all_at }.
static func grow(profile_seed: int, runs: int, detail: bool) -> Dictionary:
	var p = Profile.new(profile_seed)
	var lines := []
	var opened := {}
	var all_at := 0
	for r in range(1, runs + 1):
		var e := expedition(p, profile_seed * 1000 + r)
		for id in e.bought:
			opened[id] = r
		if all_at == 0 and opened.size() == Config.UNLOCKS.size():
			all_at = r
		if detail:
			var spirits: Array = p.bag.filter(func(it): return it.type == "spirit")
			var top := 0
			for s in spirits:
				top = maxi(top, s.level)
			lines.append("  run %2d: %-4s %s  +%3d (segments %d, boss %d, codex %d)  인연 %3d  bag %d spirits (best Lv%d), %d gear  %s" % [
				r, "won" if e.won else "fell", ("" if e.won else "in %d" % e.segment).rpad(5), e.earned, e.parts.segment,
				e.parts.boss, e.parts.codex, p.inyeon, spirits.size(), top, p.bag.size() - spirits.size(),
				("opened " + ", ".join(e.bought.map(func(id): return Config.UNLOCKS[id].name))) if not e.bought.is_empty() else ""])
	return { "lines": lines, "opened": opened, "all_at": all_at, "profile": p }


static func run(runs := RUNS) -> String:
	var lines := ["progress: the bot on one profile (seed 1) for %d expeditions" % runs]
	var first := grow(1, runs, true)
	lines.append_array(first.lines)
	var order: Array = Config.UNLOCKS.keys()
	order.sort_custom(func(a, b): return first.opened.get(a, 999) < first.opened.get(b, 999))
	lines.append("progress: opened on runs: " + ", ".join(order.map(func(id): return "%s %s" % [Config.UNLOCKS[id].name, str(first.opened.get(id, "-"))])))
	var alls := [first.all_at]
	for s in range(2, PROFILES + 1):
		alls.append(grow(s, runs, false).all_at)
	lines.append("progress: everything open by run %s over %d profiles (0: not within %d runs); target 10-20" % [", ".join(alls.map(func(n): return str(n))), PROFILES, runs])
	return "\n".join(lines)
