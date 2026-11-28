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
const TRIAL_SEEDS := 10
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
	return { "won": ret.won, "deep": w.deep, "chasa": w.bosses >= 2, "segment": w.segment + 1, "earned": ret.inyeon, "parts": ret.parts, "kept": ret.kept.size(),
		"bought": bought }


## Runs one profile for runs expeditions; returns { lines, opened: unlock id -> run, all_at }.
static func grow(profile_seed: int, runs: int, detail: bool, trials := true) -> Dictionary:
	var p = Profile.new(profile_seed)
	var lines := []
	var opened := {}
	var all_at := 0
	var at_open := {} # place -> [the run it opened, wins of TRIAL_SEEDS there with the profile as it was then]
	for r in range(1, runs + 1):
		var had: Array = p.places()
		var e := expedition(p, profile_seed * 1000 + r)
		if trials:
			for place in p.places():
				if not had.has(place):
					at_open[place] = [r, trial(p, place)]
		for id in e.bought:
			opened[id] = r
		if all_at == 0 and opened.size() == Config.UNLOCKS.size():
			all_at = r
		if detail:
			var spirits: Array = p.bag.filter(func(it): return it.type == "spirit")
			var top := 0
			for s in spirits:
				top = maxi(top, s.level)
			lines.append("  run %2d: %-9s %s  +%3d (segments %d, boss %d, codex %d)  인연 %3d  bag %d spirits (best Lv%d), %d gear  %s" % [
				r, ("won" if e.won else "fell") + (" deep" if e.deep else ""), ("" if e.won else "in %d" % e.segment).rpad(5), e.earned, e.parts.segment,
				e.parts.boss, e.parts.codex, p.inyeon, spirits.size(), top, p.bag.size() - spirits.size(),
				("opened " + ", ".join(e.bought.map(func(id): return Config.UNLOCKS[id].name))) if not e.bought.is_empty() else ""])
	return { "lines": lines, "opened": opened, "all_at": all_at, "profile": p, "at_open": at_open }


## How the bot fares going to place with profile p as it is (cards on), over TRIAL_SEEDS seeds: { boss: how often
## the place's boss fell (docs/sessions/5-content.md: about 60% on the run the place opens), deep: how often it went
## on into 저승 어귀, chasa: how often 저승차사 fell too (6-underworld.md: 40-50% of the boss kills, at 쇠부리터's opening) }.
static func trial(p, place: String) -> Dictionary:
	var out := { "boss": 0, "deep": 0, "chasa": 0 }
	var copy = Profile.from_dict(p.to_dict()) # world_options draws the drop seed: the profile itself is left as it was
	for s in range(1, TRIAL_SEEDS + 1):
		var o: Dictionary = copy.world_options()
		o.place = place
		var w = World.new(7000 + s, p.build(), true, o)
		var bot = Bot.new()
		for i in MOST:
			w.step(bot.frame(w))
			if w.phase == "won" or w.phase == "dead":
				break
		out.boss += int(w.bosses >= 1)
		out.deep += int(w.deep)
		out.chasa += int(w.bosses >= 2)
	return out


static func run(runs := RUNS) -> String:
	var lines := ["progress: the bot on one profile (seed 1) for %d expeditions" % runs]
	var first := grow(1, runs, true)
	lines.append_array(first.lines)
	var order: Array = Config.UNLOCKS.keys()
	order.sort_custom(func(a, b): return first.opened.get(a, 999) < first.opened.get(b, 999))
	lines.append("progress: opened on runs: " + ", ".join(order.map(func(id): return "%s %s" % [Config.UNLOCKS[id].name, str(first.opened.get(id, "-"))])))
	var alls := [first.all_at]
	var opens := [first.at_open]
	for s in range(2, PROFILES + 1):
		var g := grow(s, runs, false)
		alls.append(g.all_at)
		opens.append(g.at_open)
	for place in Config.UNLOCKS.values().filter(func(u): return u.has("place")).map(func(u): return u.place):
		var shares := []
		for o in opens:
			if o.has(place):
				shares.append(100.0 * o[place][1].boss / TRIAL_SEEDS)
		var mean: float = shares.reduce(func(a, b): return a + b, 0.0) / maxi(1, shares.size())
		lines.append("progress: %s (tier %d): with the bag each profile has on the run it opens, the bot ends it on %s (mean %d%%, %d seeds each); target about 60%%" % [
			Config.PLACES[place].name, Config.PLACES[place].tier, ", ".join(shares.map(func(x): return "%d%%" % roundi(x))), roundi(mean), TRIAL_SEEDS])
	var boss := 0
	var deep := 0
	var chasa := 0
	for o in opens:
		if o.has("soebu"):
			boss += o.soebu[1].boss
			deep += o.soebu[1].deep
			chasa += o.soebu[1].chasa
	lines.append("progress: 저승 어귀 (tier 4) with the bags 쇠부리터 opens with: of %d boss kills it went deeper %d times and downed 저승차사 %d times (%d%% of the boss kills); target 40-50%%" % [
		boss, deep, chasa, roundi(100.0 * chasa / maxi(1, boss))])
	lines.append("progress: everything open by run %s over %d profiles (0: not within %d runs); target 10-20" % [", ".join(alls.map(func(n): return str(n))), PROFILES, runs])
	return "\n".join(lines)
