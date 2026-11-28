## Scenes for what stage 6 brought (R1): the choice after the first boss, 저승 어귀's segments and tier, 저승 물든
## yokai and their 혼, 어둑시니 growing while looked at, 저승차사's chain, name and cast, the deep rewards (levels, two
## options, 인연 x2, the secret), the talks, and the profile file's new keys.
extends RefCounted

const World := preload("res://src/sim/world.gd")
const Enemy := preload("res://src/sim/enemy.gd")
const InputFrame := preload("res://src/sim/input_frame.gd")
const Config := preload("res://src/sim/config.gd")
const Skill := preload("res://src/sim/skill.gd")
const Build := preload("res://src/sim/build.gd")
const Profile := preload("res://src/sim/profile.gd")
const SimRng := preload("res://src/sim/rng.gd")
const Save := preload("res://src/save.gd")
const Menu := preload("res://src/menu.gd")
const Story := preload("res://src/story.gd")
const Bot := preload("res://src/bot.gd")

const NEVER := { "at": INF, "pos": Vector2.ZERO, "kind": "dokkaebi", "elite": false }


static func scenes() -> Array:
	return [_choice, _bot_deep, _deep, _faded, _hon, _hon_struck, _gaze, _pounce, _chain, _mark, _cast, _deep_loot, _two_options,
		_deep_home, _deep_fall, _talks, _story, _file]


static func run() -> Array:
	var out := []
	for scene in scenes():
		out.append_array(scene.call())
	return out


static func _frame(held: Array = [], stick := -1, pressed: Array = []) -> InputFrame:
	var f := InputFrame.new()
	for a in held:
		f.held[a] = true
	for a in pressed:
		f.pressed[a] = true
	f.stick = stick
	return f


static func _run(w: World, steps: int, f: InputFrame = null) -> void:
	for i in steps:
		w.step(f if f != null else _frame())


## A world gone deep from place (its first segment), nothing coming; enemies of kind at these offsets.
static func _deep_scene(at: Array, kind := "dokkaebi", place := "sutgamagol") -> World:
	var w := World.new(1, Build.basic(), true, { "place": place })
	w.go_deep()
	w.plan = [NEVER.duplicate()]
	w.boss_due = false
	w.enemies = []
	w.player.face = Vector2.RIGHT
	for i in at.size():
		w._come(kind, w.player.pos + at[i], 1.0)
	return w


static func _start(w: World, e, id: String) -> Dictionary:
	var row: Dictionary = e.T.attacks.filter(func(a): return a.id == id)[0]
	var dir: Vector2 = (w.player.pos - e.pos).normalized()
	e.begin(row, dir, w.warns_for(e, row, dir))
	return row


## The first boss down: the field clears and the world waits on the choice; pick_2 goes deeper (the bag kept).
static func _choice() -> Array:
	var out := []
	var w := World.new(1)
	w.begin_segment(4)
	w.plan = []
	w.step(_frame())
	var boss = w.enemies.filter(func(e): return e.boss)[0]
	w.strike(boss, 1000.0, w.player.skills[0], w.player.pos, 0.0, "test", false)
	if w.phase != "choice" or w.bosses != 1:
		return ["choice: the first boss down did not ask (%s)" % w.phase]
	var t: float = w.time
	var loot: int = w.loot.size()
	_run(w, 20)
	if w.time != t:
		out.append("choice: time went on while it asked")
	w.step(_frame([], -1, ["pick_2"]))
	if not w.deep or w.phase != "fight" or w.segment != 0 or w.loot.size() != loot:
		out.append("choice: pick_2 did not go deeper with the bag (deep %s, phase %s)" % [w.deep, w.phase])
	return out


## 저승 어귀: three segments, 저승차사 at the end, tier 4, its own ground, 어둑시니 among the place's yokai.
static func _deep() -> Array:
	var out := []
	var w := World.new(1, Build.basic(), true, { "place": "mulangae" })
	w.go_deep()
	var segs: Array = w.segs()
	if segs.size() != 3 or segs[2].boss != "chasa" or segs[0].boss != "" or segs[1].boss != "":
		out.append("deep: not three segments ending in 저승차사")
	if w.tier() != Config.TIERS[4] or w.ground_place() != "jeo":
		out.append("deep: not tier 4 on 저승 어귀's ground")
	if not segs[0].mix.has("eod") or not segs[0].mix.has("mul") or segs[0].elite != "jara":
		out.append("deep: its yokai are not the place's with 어둑시니, its elite not the place's")
	return out


## In 저승 어귀 the place's yokai come 저승 물든; 어둑시니 and 저승차사 are its own.
static func _faded() -> Array:
	var w := _deep_scene([Vector2(100, 0)])
	var eod = w._come("eod", Vector2(100, 100), 1.0)
	var chasa = w._come("chasa", Vector2(100, 200), 1.0)
	if not w.enemies[0].underworld or eod.underworld or chasa.underworld:
		return ["faded: only the place's yokai should come 저승 물든"]
	var home := World.new(1)
	if home._come("dokkaebi", Vector2(100, 100), 1.0).underworld:
		return ["faded: a yokai outside 저승 어귀 came 저승 물든"]
	return []


## A 저승 물든 yokai downed leaves a 혼; left alone 3 s it gets up again with half its hp, and leaves none again.
static func _hon() -> Array:
	var out := []
	var w := _deep_scene([Vector2(200, 0)])
	var e = w.enemies[0]
	var full: float = e.max_hp
	w.strike(e, 100.0, w.player.skills[0], w.player.pos, 0.0, "test", false)
	var hons: Array = w.enemies.filter(func(o): return o.kind == "hon" and not o.dead)
	if hons.size() != 1:
		return ["hon: a 저승 물든 yokai downed left %d 혼" % hons.size()]
	_run(w, Config.ENEMIES.hon.revive + 2)
	var up: Array = w.enemies.filter(func(o): return o.kind == "dokkaebi" and not o.dead)
	if up.size() != 1 or not is_equal_approx(up[0].max_hp, full * Config.ENEMIES.hon.revive_hp) or not up[0].revived:
		return out + ["hon: left alone, it did not get up again with half its hp"]
	w.strike(up[0], 100.0, w.player.skills[0], w.player.pos, 0.0, "test", false)
	if w.enemies.any(func(o): return o.kind == "hon" and not o.dead):
		out.append("hon: one that got up again left another 혼")
	return out


## A 혼 struck scatters: no kill, and nothing gets up.
static func _hon_struck() -> Array:
	var w := _deep_scene([Vector2(30, 0)])
	var e = w.enemies[0]
	w.strike(e, 100.0, w.player.skills[0], w.player.pos, 0.0, "test", false)
	var kills: int = w.kills
	var hon = w.enemies.filter(func(o): return o.kind == "hon")[0]
	w.strike(hon, 1.0, w.player.skills[0], w.player.pos, 0.0, "test", false)
	_run(w, Config.ENEMIES.hon.revive + 2)
	if w.kills != kills or w.enemies.any(func(o): return not o.dead and o.kind != "hon"):
		return ["hon: struck, it was counted a kill or got up anyway"]
	return []


## 어둑시니 grows while he looks its way (its fourth stage the strongest) and shrinks once he turns his back.
static func _gaze() -> Array:
	var out := []
	var w := _deep_scene([Vector2(200, 0)], "eod")
	var e = w.enemies[0]
	e.dummy = true
	var T: Dictionary = Config.ENEMIES.eod
	_run(w, T.grow + 1)
	if e.stage != 2:
		out.append("gaze: looked at %d steps, it is stage %d, not 2" % [T.grow, e.stage])
	_run(w, T.grow * 4)
	if e.stage != 4 or e.radius != T.stages[3].radius or w._blow(e) != T.stages[3].damage:
		out.append("gaze: looked at long, it is not at its fourth stage, biggest and hardest-hitting")
	w.player.face = Vector2.LEFT
	_run(w, T.shrink + 1)
	if e.stage != 3:
		out.append("gaze: with his back to it, it did not shrink a stage (stage %d)" % e.stage)
	_run(w, T.shrink * 4)
	if e.stage != 1:
		out.append("gaze: with his back to it long, it did not shrink back to its first stage")
	return out


## Its pounce warns through both raised-arm frames, then lands where it warned, at its stage's damage.
static func _pounce() -> Array:
	var w := _deep_scene([Vector2(40, 0)], "eod")
	var e = w.enemies[0]
	e.gazed = Config.ENEMIES.eod.grow * 3.0
	e._restage(4)
	var a := _start(w, e, "pounce")
	if a.telegraph != Sprites_pounce():
		return ["pounce: it warns %d steps, not its two raised-arm frames" % a.telegraph]
	_run(w, a.telegraph)
	if w.player.hp != Config.PLAYER.hp - Config.ENEMIES.eod.stages[3].damage:
		return ["pounce: at its fourth stage it did not take %d" % Config.ENEMIES.eod.stages[3].damage]
	return []


static func Sprites_pounce() -> int:
	var t: Array = load("res://src/art/sprites.gd").EOD_TIMING.pounce
	return t[0] + t[1]


## 저승차사's chain: in its line he is hurt and pulled to it; a roll breaks it. Out of it, nothing.
static func _chain() -> Array:
	var out := []
	var w := _deep_scene([Vector2(180, 0)], "chasa")
	var e = w.enemies[0]
	e.dummy = true
	var a := _start(w, e, "chain")
	e.dummy = false
	_run(w, a.telegraph)
	if w.player.grabbed_by != e or w.player.hp != Config.PLAYER.hp - a.damage:
		return ["chain: in its line he was not caught and hurt"]
	var was: Vector2 = w.player.pos
	_run(w, 26) # the hit-stop and the hurt motion first
	if w.player.pos.x <= was.x + 1.0:
		out.append("chain: caught, he was not pulled to it")
	w.step(_frame([], -1, ["dodge"]))
	_run(w, 2)
	if w.player.grab_left != 0:
		out.append("chain: a roll did not break it")
	var off := _deep_scene([Vector2(180, 0)], "chasa")
	var b := _start(off, off.enemies[0], "chain")
	off.player.pos += Vector2(0, 80)
	_run(off, b.telegraph)
	if off.player.grabbed_by != null or off.player.hp != Config.PLAYER.hp:
		out.append("chain: out of its line he was caught anyway")
	return out


## Its book: a mark over his head lands mark steps later for mark_damage; rolling then, he is unhurt.
static func _mark() -> Array:
	var out := []
	var a: Dictionary = Config.ENEMIES.chasa.attacks.filter(func(x): return x.id == "write")[0]
	for rolls in [false, true]:
		var w := _deep_scene([Vector2(300, 0)], "chasa")
		var e = w.enemies[0]
		_start(w, e, "write")
		for x in ["chain", "fire", "water", "metal"]: # only its book, this time
			e.cools[x] = 99999
		_run(w, a.telegraph)
		if w.marks.size() != 1:
			return ["mark: writing his name put no mark over him"]
		_run(w, a.mark - 6)
		if rolls:
			w.step(_frame([], -1, ["dodge"]))
		_run(w, 10)
		var lost: int = Config.PLAYER.hp - w.player.hp
		if not rolls and lost != a.mark_damage:
			out.append("mark: standing, he lost %d, not %d" % [lost, a.mark_damage])
		if rolls and lost != 0:
			out.append("mark: rolling as it landed, he was hurt")
	return out


## Its cast is the place's: through 쇠부리터 the scrap, never the fire or the water.
static func _cast() -> Array:
	var out := []
	for place in ["sutgamagol", "mulangae", "soebu"]:
		var w := _deep_scene([Vector2(120, 0)], "chasa", place)
		var e = w.enemies[0]
		var seen := {}
		for i in 40:
			e.cools = { "chain": 9999, "write": 9999 }
			e.cool = 0
			if w.pick_attack(e):
				seen[e.attack.id] = true
				e.cools[e.attack.id] = 0
				e.state = "walk"
		var want: String = { "sutgamagol": "fire", "mulangae": "water", "soebu": "metal" }[place]
		if seen.keys() != [want]:
			out.append("cast: through %s it cast %s, not %s only" % [place, seen.keys(), want])
	return out


## What falls in 저승 어귀: spirits level 2-3 half the time (Config.DEEP_LOOT), gear with a second option unlike its first.
static func _deep_loot() -> Array:
	var out := []
	var r := SimRng.new(5)
	var high := [0, 0]
	var n := [0, 0]
	for deep in [false, true]:
		for i in 400:
			var it := Profile.draw_item(r, "sutgamagol", 3, deep)
			if it.type == "spirit":
				n[int(deep)] += 1
				high[int(deep)] += int(it.level >= 2)
			elif deep and (it.get("option2", "") == "" or it.option2 == it.option):
				out.append("deep loot: a piece of gear without a second option of its own")
				break
			elif not deep and it.has("option2"):
				out.append("deep loot: gear outside 저승 어귀 had a second option")
				break
	if float(high[1]) / n[1] < 0.4 or float(high[1]) / n[1] < float(high[0]) / n[0] * 1.5:
		out.append("deep loot: level 2-3 spirits %d%% in 저승 어귀 against %d%% outside" % [100 * high[1] / n[1], 100 * high[0] / n[0]])
	return out


## Gear with two options gets both: two 날카로움 add up.
static func _two_options() -> Array:
	var slot := Skill.empty_slot()
	slot.gear = "fan"
	slot.option = "sharp"
	slot.grade = 1.0
	var one := Skill.assemble("swordsman", "main", slot)
	slot.option2 = "sharp"
	slot.grade2 = 1.0
	var two := Skill.assemble("swordsman", "main", slot)
	if not is_equal_approx(two.sharp, one.sharp * 2.0):
		return ["two options: two 날카로움 gave %.2f, not %.2f" % [two.sharp, one.sharp * 2.0]]
	return []


## Home from 저승 어귀 with 저승차사 down: its segments and boss pay double, what fell there doubles its codex 인연, the
## place's secret is given (its second the second time), and the place's 저승 어귀 is open.
static func _deep_home() -> Array:
	var out := []
	var p := Profile.new(1)
	var w := World.new(1, p.build(), true, { "place": "soebu" })
	w.passed = 5
	w.deep = true
	w.deep_passed = 3
	w.bosses = 2
	w.phase = "won"
	w.loot = [{ "type": "spirit", "kind": "metal", "level": 2, "trait": "spread", "option": "", "grade": 0.0, "deep": true }]
	var r: Dictionary = p.return_from(w)
	var x: float = Config.INYEON.deep
	if r.parts.segment != 5 * Config.INYEON.segment + roundi(3 * Config.INYEON.segment * x) or r.parts.boss != Config.INYEON.boss + roundi(Config.INYEON.boss * x):
		out.append("deep home: segments %d, bosses %d" % [r.parts.segment, r.parts.boss])
	if r.parts.codex != roundi(Config.INYEON.codex * x):
		out.append("deep home: a new codex entry from 저승 어귀 gave %d" % r.parts.codex)
	if not p.secrets.has(Config.SECRETS.soebu[0]) or not p.chasa_down.has("soebu") or not p.deep_open.has("soebu"):
		out.append("deep home: the secret, 저승차사 down or 저승 어귀 open was not kept")
	var again: Array = []
	for i in 2: # the second time through 쇠부리터 its second secret, the third nothing more
		var w2 := World.new(2 + i, p.build(), true, { "place": "soebu" })
		w2.deep = true
		w2.bosses = 2
		w2.phase = "won"
		again.append(p.return_from(w2).new.filter(func(n): return n[0] == "secret").size())
	if again != [1, 0] or not p.secrets.has(Config.SECRETS.soebu[1]):
		out.append("deep home: the second 저승차사 did not give the second secret, or a third gave more (%s)" % [again])
	return out


## Fallen in 저승 어귀: one thing of the whole bag stays, the first boss's 인연 is kept.
static func _deep_fall() -> Array:
	var p := Profile.new(1)
	var w := World.new(1, p.build())
	w.passed = 5
	w.deep = true
	w.bosses = 1
	w.phase = "dead"
	w.loot = [{ "type": "gear", "kind": "fan", "level": 0, "trait": "", "option": "sharp", "grade": 0.0 },
		{ "type": "gear", "kind": "bell", "level": 0, "trait": "", "option": "step", "grade": 0.0 }]
	var r: Dictionary = p.return_from(w)
	if r.kept.size() != 1 or r.parts.boss != Config.INYEON.boss:
		return ["deep fall: kept %d, boss 인연 %d" % [r.kept.size(), r.parts.boss]]
	return []


## A talk opens with its unlock (and the first return, the first 저승차사); opening the person reads it.
static func _talks() -> Array:
	var out := []
	var p := Profile.new(1)
	if not Menu.talks_ready(p).is_empty():
		out.append("talks: one was open before anything happened")
	p.runs = 1
	var ready: Array = Menu.talks_ready(p).map(func(t): return t.id)
	if ready != ["first_return"]:
		out.append("talks: after the first return, open: %s" % [ready])
	p.unlocked.append("card_tier1")
	if Menu.talk_of(p, "jumo").id != "first_return":
		out.append("talks: the 주모 did not show her first unread talk first")
	var m := Menu.new()
	m.profile = p
	m.screen = "inn"
	m.tap(Menu.folk_rect("jumo").get_center())
	if not p.talks_read.has("first_return") or Menu.talk_of(p, "jumo").id != "jumo_1":
		out.append("talks: opening the 주모 did not read her talk")
	m.free()
	p.chasa_down.append("soebu")
	if not Menu.talks_ready(p).any(func(t): return t.id == "first_chasa"):
		out.append("talks: 저승차사 downed did not open the 노도사's talk")
	return out


## The story's words: three talks for the 주모, two each for the 보부상 and the 노도사 by their unlocks, one on the first
## return and one on the first 저승차사; a codex line for every yokai, spirit and gear.
static func _story() -> Array:
	var out := []
	var by := {}
	for t in Story.TALKS:
		if not Config.FOLK.has(t.who):
			out.append("story: %s is said by nobody at the inn" % t.id)
		if t.when.has("unlock"):
			by[t.who] = by.get(t.who, 0) + 1
	if by != { "jumo": 3, "bob": 2, "old": 2 }:
		out.append("story: talks by unlock %s" % [by])
	for k in Menu.yokai() + Config.SPIRITS.keys() + Config.GEAR.keys():
		if not Story.CODEX.has(k):
			out.append("story: the codex has no line on %s" % k)
	return out


## The profile file keeps 저승 어귀 open, the secrets and the talks read; a version 2 file reads with none of them.
static func _file() -> Array:
	var out := []
	var p := Profile.new(3)
	p.deep_open = ["sutgamagol"]
	p.chasa_down = ["sutgamagol"]
	p.secrets = [Config.SECRETS.sutgamagol[0]]
	p.talks_read = ["first_return"]
	p.codex.yokai = ["dokkaebi"]
	var back = Profile.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	if back.deep_open != p.deep_open or back.chasa_down != p.chasa_down or back.secrets != p.secrets or back.talks_read != p.talks_read or back.codex.yokai != p.codex.yokai:
		out.append("file: 저승 어귀, the secrets, the talks or the yokai did not come back")
	var old: Dictionary = p.to_dict()
	for k in ["deep_open", "chasa_down", "secrets", "talks_read"]:
		old.erase(k)
	old.codex.erase("yokai")
	old["version"] = 2
	var read = Profile.from_dict(Save.migrate(old))
	if not read.deep_open.is_empty() or not read.secrets.is_empty() or not read.talks_read.is_empty() or Save.migrate(old).version != Save.VERSION:
		out.append("file: a version 2 file did not read as version 3 with nothing of stage 6")
	return out


## The bot at the choice (자는 동안 정한 것: MVP 다듬기): deeper only with DEEP_AT of its hp and a spirit in a slot.
static func _bot_deep() -> Array:
	var out := []
	for c in [["검객", 1.0, "pick_1"], ["검객,-,화1", 1.0, "pick_2"], ["검객,-,화1", 0.4, "pick_1"]]:
		var w := World.new(1, Build.parse(c[0]).build)
		w.phase = "choice"
		w.player.hp = roundi(w.player.max_hp * c[1])
		var f = Bot.new().frame(w)
		if not f.pressed.has(c[2]):
			out.append("bot: %s with %d%% hp did not answer %s" % [c[0], roundi(100 * c[1]), c[2]])
	return out
