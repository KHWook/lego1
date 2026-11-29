## How the bot (src/bot.gd) fares on whole expeditions over many seeds: how far it gets (which segment it falls in,
## or the boss down), when, with how many kills; once taking the cards it is offered, once with no cards at all. The
## difficulty target (docs/CONCEPT.md, 자는 동안 정한 것): without cards the bot mostly falls in segments 4-5; with
## cards it ends the expedition on about 60% of seeds. A tuning aid: ./verify --balance [--build=...].
extends RefCounted

const World := preload("res://src/sim/world.gd")
const Bot := preload("res://src/bot.gd")
const Config := preload("res://src/sim/config.gd")
const Build := preload("res://src/sim/build.gd")

const SEEDS := 20
## What the boss terrain was used for (World.used, 보스전의 지형): rushes run into something solid, coils caught round a
## 말뚝, chains wound round something, names wiped in the light, pools frozen, scraps blown away.
const USES := { "crash": "돌진 박기", "coil": "말뚝 감기", "wrap": "사슬 감김", "erase_mark": "명부 지움", "ice": "웅덩이 얼림", "blown": "쇳조각 날림" }
const MOST := 60 * 60 * 20 # steps before a run that has not ended is called (it should never come to this)


## One expedition: { seed, phase, segment, time, hp, kills, cards }.
static func play(seed_value: int, build: Dictionary = {}, cards_on := true, options: Dictionary = {}) -> Dictionary:
	var w = World.new(seed_value, build, cards_on, options)
	var bot = Bot.new()
	for s in MOST:
		w.step(bot.frame(w))
		if w.phase == "won" or w.phase == "dead":
			break
	return { "seed": seed_value, "phase": w.phase, "segment": w.segment + 1, "time": w.time, "hp": w.player.hp,
		"kills": w.kills, "cards": w.cards.size(), "boss": w.bosses >= 1, "deep": w.deep, "chasa": w.bosses >= 2, "used": w.used.duplicate(), "shards": w.shards, "boss_times": w.boss_times.duplicate() }


static func run(build: Dictionary = {}, seeds := SEEDS, place := "sutgamagol") -> String:
	var b: Dictionary = build if not build.is_empty() else Build.basic()
	var lines := ["balance: the bot as %s on whole expeditions to %s (tier %d), seeds 1-%d" % [Build.say(b), Config.PLACES[place].name, Config.PLACES[place].tier, seeds]]
	for cards_on in [true, false]:
		var won := 0
		var fell := {} # segment -> how many fell there
		var row := []
		var deeper := 0
		var used := {} # object kind -> times it answered over these seeds (맵 상호작용)
		var times := {} # boss kind -> its kill times over these seeds
		var chasa := 0
		for s in range(1, seeds + 1):
			var r := play(s, b, cards_on, { "place": place })
			deeper += int(r.deep)
			for k in r.boss_times:
				times[k] = times.get(k, []) + [r.boss_times[k]]
			for k in r.used:
				used[k] = used.get(k, 0) + r.used[k]
			chasa += int(r.chasa)
			if r.boss: # the place's boss down: the expedition is won, whatever came after it
				won += 1
				row.append("C" if r.chasa else ("D" if r.deep else "W"))
			else:
				fell[r.segment] = fell.get(r.segment, 0) + 1
				row.append(str(r.segment))
		var where := []
		for seg in range(1, Config.EXPEDITIONS[place].size() + 1):
			if fell.has(seg):
				where.append("%d구간 %d" % [seg, fell[seg]])
		lines.append("  %s: won %d of %d (%d%%); fell in %s  [%s]" % ["with cards" if cards_on else "no cards  ", won, seeds,
			roundi(100.0 * won / seeds), ", ".join(where) if not where.is_empty() else "none", " ".join(row)])
		lines.append("              저승 어귀: went in after %d of %d boss kills, downed 저승차사 in %d (%d%% of those that went in)  [W home, D fell deep, C 저승차사 down]" % [
			deeper, won, chasa, roundi(100.0 * chasa / maxi(1, deeper))])
		for k in times:
			var sum: float = times[k].reduce(func(a, b): return a + b, 0.0)
			lines.append("              %s: fell %d times, mean %.0f s from its coming (%.0f-%.0f)" % [Config.ENEMIES[k].name, times[k].size(), sum / times[k].size(), times[k].min(), times[k].max()])
		lines.append("              objects and terrain used: %s" % (", ".join(used.keys().map(func(k): return "%s %d" % [Config.OBJECTS[k].name if Config.OBJECTS.has(k) else USES.get(k, k), used[k]])) if not used.is_empty() else "none"))
	return "\n".join(lines)
