## Scenes for what stage 3 brought (R1): the expedition's five segments and its boss, the elite in each, the card
## offers and their rules, what the cards do, the 숯가마골 yokai's attacks and warnings, super armor and ice on it,
## the place's affinity, and the stage 2 numbers settled since (자는 동안 정한 것).
extends RefCounted

const World := preload("res://src/sim/world.gd")
const Enemy := preload("res://src/sim/enemy.gd")
const InputFrame := preload("res://src/sim/input_frame.gd")
const Config := preload("res://src/sim/config.gd")
const Skill := preload("res://src/sim/skill.gd")
const Build := preload("res://src/sim/build.gd")

const NEVER := { "at": INF, "pos": Vector2.ZERO, "kind": "dokkaebi", "elite": false } # one never due: the segment goes on


static func scenes() -> Array:
	return [_segments, _elite_offer, _boss, _telegraphs, _armor, _slots, _offer_rules, _reroll, _combo, _stat_cards,
		_herb_pouch, _rule_cards, _build_cards, _bul, _coal, _ring, _charge, _summon, _affinity, _settled]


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


## A world with this build: him at the middle facing right, enemies at these offsets, nothing else coming.
static func _scene(build: Dictionary, at: Array, kind := "dokkaebi") -> World:
	var w := World.new(1, build)
	w.plan = [NEVER.duplicate()]
	w.boss_due = false
	w.player.face = Vector2.RIGHT
	for i in at.size():
		w.enemies.append(Enemy.new(w.player.pos + at[i], i + 1, kind))
	return w


static func _run(w: World, steps: int, f: InputFrame = null) -> void:
	for i in steps:
		w.step(f if f != null else _frame())


static func _slot(gear := "", spirit := "", level := 1) -> Dictionary:
	var s := Skill.empty_slot()
	s.gear = gear
	s.spirit = spirit
	s.level = level
	return s


static func _b(character: String, main: Dictionary = {}, skill: Dictionary = {}) -> Dictionary:
	var b := Build.basic(character)
	if not main.is_empty():
		b.slots[0] = main
	if not skill.is_empty():
		b.slots[1] = skill
	return b


## Five segments, each beginning on the last one's card; the ground deepens (art-3.md: 1-3, 4, 5).
static func _segments() -> Array:
	var out := []
	if Config.SEGMENTS.size() != 5 or Config.SEGMENTS[4].boss == "" or Config.SEGMENTS.slice(0, 4).any(func(s): return s.boss != ""):
		out.append("segments: not five, the boss in the last only")
	var depths: Array = Config.SEGMENTS.map(func(s): return s.depth)
	if depths != [0, 0, 0, 1, 2]:
		out.append("segments: the ground's depths are %s, not 1-3, 4, 5" % [depths])
	var w := _scene(Build.basic(), [])
	for i in 4:
		w.plan = []
		w.enemies = []
		w.step(_frame())
		if w.phase != "pick":
			return out + ["segments: segment %d's end brought no offer" % (i + 1)]
		w.step(_frame([], -1, ["pick_1"]))
		if w.segment != i + 1:
			return out + ["segments: after segment %d's card the expedition is at segment %d" % [i + 1, w.segment + 1]]
	if not w.boss_due:
		out.append("segments: the last segment does not hold its boss")
	return out


## Killing the segment's elite puts three cards on the table; the clock stands while picking.
static func _elite_offer() -> Array:
	var w := _scene(Build.basic(), [Vector2(30, 0)], "gama")
	var e = w.enemies[0]
	e.elite = true
	e.hp = 0.5
	w.strike(e, 1.0, w.player.skills[0], w.player.pos, 0.0, "test", false)
	if w.phase != "pick" or w.offer_why != "elite" or w.offer.size() != 3:
		return ["elite: killing the elite did not put 3 cards on the table (phase %s)" % w.phase]
	var t: float = w.time
	_run(w, 30)
	if w.time != t:
		return ["elite: time went on while picking"]
	w.step(_frame([], -1, ["pick_2"]))
	if w.phase != "fight" or w.taken.size() != 1:
		return ["elite: pick_2 did not take a card and go on"]
	return []


## The last segment's boss comes once its wave has; its fall clears the field and asks 돌아가기 or 더 깊이 가기
## (stage 6: the choice), and pick_1 goes home, won.
static func _boss() -> Array:
	var w := World.new(1)
	w.begin_segment(4)
	w.plan = []
	w.step(_frame())
	var bosses: Array = w.enemies.filter(func(e): return e.boss)
	if bosses.size() != 1 or bosses[0].kind != "hwama":
		return ["boss: the last segment's done wave did not bring 화마"]
	w.strike(bosses[0], 1000.0, w.player.skills[0], w.player.pos, 0.0, "test", false)
	if w.phase != "choice" or not w.enemies.all(func(e): return e.dead):
		return ["boss: its fall did not clear the field and ask 돌아가기 or 더 깊이 가기 (%s)" % w.phase]
	w.step(_frame([], -1, ["pick_1"]))
	if w.phase != "won":
		return ["boss: pick_1 at the choice did not go home, won"]
	return []


## Warnings: the plain ones 0.4 s, the elite's longer, the boss's at least 0.8 s (docs/CONCEPT.md, 요괴 15종).
static func _telegraphs() -> Array:
	var out := []
	for k in Config.ENEMIES:
		var en: Dictionary = Config.ENEMIES[k]
		for a in en.attacks:
			if a.damage == 0 or en.get("special", false):
				continue
			var least: int = 48 if en.get("boss", false) else (25 if en.armor else 24)
			if a.telegraph < least or (not en.armor and a.telegraph != 24):
				out.append("telegraphs: %s's %s warns %d steps, not %s" % [k, a.id, a.telegraph, "at least 0.8 s" if en.get("boss", false) else ("more than 0.4 s" if en.armor else "0.4 s")])
	return out


## Super armor: a blow never staggers or moves an elite; ice only slows it, hard.
static func _armor() -> Array:
	var out := []
	var w := _scene(_b("swordsman", _slot("", "water")), [Vector2(30, 0)], "gama")
	var e = w.enemies[0]
	e.elite = true
	var at: Vector2 = e.pos
	w.strike(e, 0.1, w.player.skills[0], w.player.pos, 400.0, "test")
	if e.stagger > 0 or e.knock != Vector2.ZERO:
		out.append("armor: a blow staggered the elite")
	for i in 3:
		w.strike(e, 0.0, w.player.skills[0], w.player.pos, 0.0, "test", false)
	if e.frozen > 0 or e.slow < Config.ARMOR_ICE_SLOW:
		out.append("armor: ice froze the elite (frozen %d, slow %.2f) instead of slowing it by %.1f" % [e.frozen, e.slow, Config.ARMOR_ICE_SLOW])
	return out


## Slots: six of his cards at most; a held one still comes to level up, to level 3.
static func _slots() -> Array:
	var out := []
	var w := _scene(Build.basic(), [])
	for id in ["edge", "breath", "quick_hand", "wide", "light_foot", "sturdy"]:
		w.cards[id] = 1
	if w.can_offer("roll_master"):
		out.append("slots: a seventh card could come with six slots full")
	if not w.can_offer("edge"):
		out.append("slots: a held card could not come to level up with the slots full")
	w.cards.edge = 3
	if w.can_offer("edge"):
		out.append("slots: a card at level 3 could come again")
	return out


## What never comes yet: the ★ cards (locked until the innkeeper, stage 4) and the support cards (stage 5); a build
## card comes only with its character, form or spirit.
static func _offer_rules() -> Array:
	var out := []
	var w := _scene(Build.basic(), [])
	for id in Config.CARDS:
		var row: Dictionary = Config.CARDS[id]
		if (row.get("locked", false) or row.side == "support") and w.can_offer(id):
			out.append("offer: %s could come" % row.name)
	if w.can_offer("one_more") or not w.can_offer("riposte"):
		out.append("offer: the character cards did not follow the character")
	if w.can_offer("fire") or w.can_offer("fork"):
		out.append("offer: a spirit or form card came without that spirit or form")
	var f := _scene(_b("archer", _slot("norigae", "fire")), [])
	if not f.can_offer("fire") or not f.can_offer("fork") or not f.can_offer("one_more"):
		out.append("offer: an archer with 삼작노리개 and 화 was not offered their cards")
	var offers := {}
	for s in range(1, 41):
		var x := World.new(s)
		x._offer("elite")
		for id in x.offer:
			offers[id] = true
	for id in offers:
		if Config.CARDS.has(id) and (Config.CARDS[id].get("locked", false) or Config.CARDS[id].side == "support"):
			out.append("offer: %s was on a table" % Config.CARDS[id].name)
	return out


## Rerolls: twice an expedition, each a new offer.
static func _reroll() -> Array:
	var w := _scene(Build.basic(), [])
	w._offer("elite")
	var first: Array = w.offer.duplicate()
	w.step(_frame([], -1, ["reroll"]))
	if w.offer == first or w.rerolls != 1:
		return ["reroll: it did not draw a new offer"]
	w.step(_frame([], -1, ["reroll"]))
	var third: Array = w.offer.duplicate()
	w.step(_frame([], -1, ["reroll"]))
	if w.rerolls != 0 or w.offer != third:
		return ["reroll: a third reroll was taken"]
	return []


## A combined card comes only while both its parts are held, and takes no slot.
static func _combo() -> Array:
	var w := _scene(Build.basic(), [])
	if w.can_offer("flurry"):
		return ["combo: 연격 could come without its parts"]
	w.cards.edge = 1
	w.cards.quick_hand = 1
	if not w.can_offer("flurry"):
		return ["combo: 연격 could not come with 날 세우기 and 빠른 손 held"]
	for id in ["breath", "wide", "light_foot", "sturdy"]:
		w.cards[id] = 1
	if not w.can_offer("flurry"):
		return ["combo: 연격 could not come with the slots full: it takes none"]
	return []


## The stat cards change what they say.
static func _stat_cards() -> Array:
	var out := []
	var w := _scene(Build.basic(), [])
	var base: Dictionary = w.player.skills[0].duplicate(true)
	var base_skill: Dictionary = w.player.skills[1].duplicate(true)
	w.take("edge")
	if not is_equal_approx(w.player.skills[0].damage, base.damage * 1.15):
		out.append("cards: 날 세우기 1 left the damage at %.2f, not x1.15" % w.player.skills[0].damage)
	w.take("edge")
	if not is_equal_approx(w.player.skills[0].damage, base.damage * 1.25):
		out.append("cards: 날 세우기 2 left the damage at %.2f, not x1.25" % w.player.skills[0].damage)
	w.take("quick_hand")
	if w.player.skills[0].ready >= base.ready:
		out.append("cards: 빠른 손 did not quicken the attack")
	w.take("breath")
	if w.player.skills[1].cooldown != roundi(base_skill.cooldown * 0.85):
		out.append("cards: 숨 고르기 left the cooldown at %d, not x0.85" % w.player.skills[1].cooldown)
	w.take("wide")
	if not is_equal_approx(w.player.skills[0].sweeps[0].reach, base.sweeps[0].reach * 1.15):
		out.append("cards: 넓은 품 did not reach 15% farther")
	var hp: int = w.player.hp
	w.take("sturdy")
	if w.player.max_hp != 6 or w.player.hp != hp + 1:
		out.append("cards: 단단한 몸 left him at %d of %d hp, not one more of 6" % [w.player.hp, w.player.max_hp])
	w.take("roll_master")
	if w.player.roll_every != roundi(Config.ROLL.cooldown * 0.75):
		out.append("cards: 구르기 달인 left the roll's cooldown at %d" % w.player.roll_every)
	w.take("light_foot")
	var from: Vector2 = w.player.pos
	w.step(_frame(["right"]))
	if not is_equal_approx(w.player.pos.x - from.x, Config.PLAYER.speed * 1.08 * Config.STEP):
		out.append("cards: 가벼운 발 did not quicken him 8%")
	return out


## 약재 주머니: a segment's end heals 30% of his hp.
static func _herb_pouch() -> Array:
	var w := _scene(Build.basic(), [])
	w.take("herb_pouch")
	w.player.hp = 1
	w.plan = []
	w.step(_frame())
	if w.player.hp != 1 + maxi(1, roundi(5 * 0.3)):
		return ["cards: 약재 주머니 healed him to %d at the segment's end, not %d" % [w.player.hp, 1 + roundi(5 * 0.3)]]
	return []


## The rule cards: 터지는 원한 bursts the fallen; 구른 자리 leaves a patch where he rolls.
static func _rule_cards() -> Array:
	var out := []
	var w := _scene(Build.basic(), [Vector2(30, 0), Vector2(30, 20)])
	w.take("grudge_burst")
	w.enemies[0].hp = 0.5
	w.strike(w.enemies[0], 1.0, w.player.skills[0], w.player.pos, 0.0, "test", false)
	if w.enemies[1].hp >= Config.DOKKAEBI.hp:
		out.append("cards: 터지는 원한: the enemy beside the fallen one was not hurt")
	var r := _scene(Build.basic(), [])
	r.take("rolled_ground")
	r.step(_frame([], -1, ["dodge"]))
	if r.zones.filter(func(z): return z.what == "rolled").size() != 1:
		out.append("cards: 구른 자리 left no patch where he rolled")
	return out


## Build cards: 다섯 번째 강타 triples every fifth attack; 갈래 +1 adds a part; 연격 doubles every third; 금 chains whole.
static func _build_cards() -> Array:
	var out := []
	var w := _scene(_b("swordsman", _slot("bell")), [Vector2(30, 0)])
	w.enemies[0].dummy = true
	w.take("fifth_blow")
	var blows := []
	for i in 5:
		var was: float = w.dealt
		w.step(_frame([], -1, ["attack"]))
		_run(w, w.player.skills[0].steps + 8)
		blows.append(snappedf(w.dealt - was, 0.01))
	if not is_equal_approx(blows[4], blows[0] * 3.0):
		out.append("cards: 다섯 번째 강타: blows %s, the fifth not 3x" % [blows])
	var a := _scene(_b("archer", _slot("norigae")), [])
	var count: int = a.player.skills[0].count
	a.take("fork")
	if a.player.skills[0].count != count + 1:
		out.append("cards: 갈래 +1 left the archer's arrows at %d" % a.player.skills[0].count)
	var m := _scene(_b("swordsman", _slot("", "metal")), [Vector2(30, 0), Vector2(30, 30)])
	m.take("metal")
	m.strike(m.enemies[0], 1.0, m.player.skills[0], m.player.pos, 0.0, "test", false)
	if not is_equal_approx(m.dealt, 2.0):
		out.append("cards: 금: the chain did %.2f, not the whole blow" % (m.dealt - 1.0))
	var fl := _scene(Build.basic(), [Vector2(30, 0)])
	fl.enemies[0].dummy = true
	for id in ["edge", "quick_hand", "flurry"]:
		fl.take(id)
	var cuts := []
	for i in 3:
		var was: float = fl.dealt
		fl.step(_frame([], -1, ["attack"]))
		_run(fl, fl.player.skills[0].steps + 12)
		cuts.append(snappedf(fl.dealt - was, 0.01))
	if not is_equal_approx(cuts[2], cuts[0] * 2.0):
		out.append("cards: 연격: cuts %s, the third not twice" % [cuts])
	return out


## 도깨비불: near him it warns 0.4 s round itself, bursts there and is gone (no kill of his), leaving fire a moment.
static func _bul() -> Array:
	var w := _scene(Build.basic(), [Vector2(18, 0)], "bul")
	w.step(_frame())
	var e = w.enemies[0]
	if e.state != "attack" or e.warns[0].shape != "circle":
		return ["bul: near him it did not begin its burst with a circle warning"]
	_run(w, Config.ENEMIES.bul.attacks[0].telegraph)
	if w.player.hp != Config.PLAYER.hp - 1 or not w.enemies.is_empty() or w.kills != 0:
		return ["bul: its burst did not hurt him and leave it gone (hp %d, left %d, kills %d)" % [w.player.hp, w.enemies.size(), w.kills]]
	if w.hazards.is_empty():
		return ["bul: no fire was left where it burst"]
	return []


## 숯장이: it warns where he stands, throws its coal, and the coal lands there after its flight; walking off saves him.
static func _coal() -> Array:
	var out := []
	var w := _scene(Build.basic(), [Vector2(200, 0)], "sut")
	w.step(_frame())
	var e = w.enemies[0]
	if e.state != "attack":
		return ["coal: in range it did not begin its throw"]
	var mark: Vector2 = e.warns[0].pos
	if mark.distance_to(w.player.pos) > 1.0:
		out.append("coal: the warning is not where he stood")
	var a: Dictionary = Config.ENEMIES.sut.attacks[0]
	_run(w, a.throw_at)
	if w.coals.size() != 1:
		return out + ["coal: no coal flew at its throw"]
	_run(w, a.flight)
	if w.player.hp != Config.PLAYER.hp - 1:
		out.append("coal: standing on its mark, he was not hit")
	var walk := _scene(Build.basic(), [Vector2(200, 0)], "sut")
	_run(walk, a.throw_at + a.flight + 2, _frame(["down"]))
	if walk.player.hp != Config.PLAYER.hp:
		out.append("coal: walking off its mark, he was still hit")
	return out


## 가마 도깨비's slam: a ring round itself; the hole in its middle is safe, the band is not.
static func _ring() -> Array:
	var out := []
	var a: Dictionary = Config.ENEMIES.gama.attacks[0]
	for c in [[a.radius * a.inner * 0.5, false], [a.radius * (1.0 + a.inner) / 2.0, true]]:
		var w := _scene(Build.basic(), [Vector2(c[0], 0)], "gama")
		w.enemies[0].cools = { "charge": 9999 }
		w.step(_frame())
		var e = w.enemies[0]
		if e.state != "attack" or e.attack.id != "slam":
			out.append("ring: at %.0f px it did not slam" % c[0])
			continue
		_run(w, a.telegraph)
		var hit: bool = w.player.hp < Config.PLAYER.hp
		if hit != c[1]:
			out.append("ring: standing %.0f px off he was %s" % [c[0], "hit (the hole is safe)" if hit else "not hit"])
	return out


## The charge: from far enough it warns a line and rushes along it, hurting him on its path and leaving fire.
static func _charge() -> Array:
	var a: Dictionary = Config.ENEMIES.gama.attacks[1]
	var w := _scene(Build.basic(), [Vector2(a.beyond + 20.0, 0)], "gama")
	w.step(_frame())
	var e = w.enemies[0]
	if e.state != "attack" or e.attack.id != "charge" or e.warns[0].shape != "line":
		return ["charge: from %d px it did not warn a line" % int(a.beyond + 20.0)]
	_run(w, a.telegraph + a.move + Config.FREEZE.hurt + 2) # the hit's hit-stop holds it a moment
	if w.player.hp != Config.PLAYER.hp - 1 or w.hazards.filter(func(h): return h.what == "trail").is_empty():
		return ["charge: standing on its line he was not hit, or no trail was left"]
	return []


## 화마 below half its hp calls 도깨비불 packs.
static func _summon() -> Array:
	var w := _scene(Build.basic(), [Vector2(300, 0)], "hwama")
	var e = w.enemies[0]
	e.boss = true
	e.hp = e.max_hp * 0.4
	e.cools = { "charge": 9999, "pillars": 9999 }
	var a: Dictionary = Config.ENEMIES.hwama.attacks[0]
	_run(w, a.telegraph + 2)
	var buls: int = w.enemies.filter(func(o): return o.kind == "bul").size()
	if buls != a.count * Config.WAVE.pack:
		return ["summon: below half its hp it called %d 도깨비불, not %d" % [buls, a.count * Config.WAVE.pack]]
	return []


## 숯가마골: its yokai resist fire (x0.75) and suffer water (x1.25); the dokkaebi (no element) neither.
static func _affinity() -> Array:
	var out := []
	var place: Dictionary = Config.PLACES[Config.PLACE]
	for c in [["fire", "sut", place.resist], ["water", "sut", place.suffer], ["fire", "dokkaebi", 1.0]]:
		var w := _scene(_b("swordsman", _slot("", c[0])), [Vector2(30, 0)], c[1])
		w.enemies[0].dummy = true
		w.strike(w.enemies[0], 1.0, w.player.skills[0], w.player.pos, 0.0, "test", false)
		if not is_equal_approx(w.dealt, c[2]):
			out.append("affinity: %s on a %s did %.2f, not %.2f" % [c[0], c[1], w.dealt, c[2]])
	return out


## The stage 2 numbers settled since (자는 동안 정한 것): the archer's 꿰뚫기 costs damage (-35% since stage 4) for range +25%;
## the archer's spread rain does 45% a rain.
static func _settled() -> Array:
	var out := []
	var base := Skill.assemble("archer", "main", Skill.empty_slot())
	var knife := Skill.assemble("archer", "main", _slot("knife"))
	if not is_equal_approx(knife.damage, base.damage * 0.65) or not is_equal_approx(knife.range, base.range * 1.25):
		out.append("settled: the archer's 꿰뚫기 is damage %.2f, range %.0f; not x0.65 (stage 4) and x1.25" % [knife.damage, knife.range])
	var rain := Skill.assemble("archer", "skill", _slot("norigae"))
	if not is_equal_approx(rain.damage, Config.CHARACTERS.archer.skill.damage * 0.45):
		out.append("settled: a spread rain does %.2f, not 45%%" % rain.damage)
	return out
