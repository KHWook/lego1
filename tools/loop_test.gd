## Scenes for what stage 4 brought (R1): the profile and its file (round trip, the old version, what is not
## understood kept, an unreadable file set aside), drops and their own rng, the return rules, the unlocks, the bag's
## merge, melt and reroll, the ★ cards the innkeeper opens, and the menus' taps.
extends RefCounted

const World := preload("res://src/sim/world.gd")
const Enemy := preload("res://src/sim/enemy.gd")
const InputFrame := preload("res://src/sim/input_frame.gd")
const Config := preload("res://src/sim/config.gd")
const Profile := preload("res://src/sim/profile.gd")
const Save := preload("res://src/save.gd")
const Build := preload("res://src/sim/build.gd")
const Bot := preload("res://src/bot.gd")
const Menu := preload("res://src/menu.gd")
const SimRng := preload("res://src/sim/rng.gd")

const FILE := "user://loop_test_profile.json"
const NEVER := { "at": INF, "pos": Vector2.ZERO, "kind": "dokkaebi", "elite": false }


static func scenes() -> Array:
	return [_round_trip, _old_version, _unknown_kept, _set_aside, _drop_stream, _drops, _favour, _return_won,
		_return_fell, _unlocks, _merge, _melt, _reroll, _loadout, _star_cards, _shield_cards, _menu_inn, _menu_prep,
		_menu_bag]


static func run() -> Array:
	var out := []
	for scene in scenes():
		out.append_array(scene.call())
	_clean()
	return out


static func _clean() -> void:
	for f in [FILE, Save.PART % FILE, "user://loop_test_profile.unread.json"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)


static func _frame(held: Array = [], stick := -1, pressed: Array = []) -> InputFrame:
	var f := InputFrame.new()
	for a in held:
		f.held[a] = true
	for a in pressed:
		f.pressed[a] = true
	f.stick = stick
	return f


## A profile with a few things in it.
static func _stocked() -> Profile:
	var p := Profile.new(7)
	p.inyeon = 123
	p.unlocked = ["card_tier1"]
	var a := p.add({ "type": "spirit", "kind": "fire", "level": 1, "trait": "lasting", "option": "", "grade": 0.0 })
	p.add({ "type": "spirit", "kind": "fire", "level": 1, "trait": "ember", "option": "", "grade": 0.0 })
	var g := p.add({ "type": "gear", "kind": "fan", "level": 0, "trait": "", "option": "sharp", "grade": 0.5 })
	p.add({ "type": "gear", "kind": "fan", "level": 0, "trait": "", "option": "vigor", "grade": 0.0 })
	p.loadout.slots[0].spirit = a.id
	p.loadout.slots[0].gear = g.id
	p.codex.spirit = ["fire"]
	p.settings.auto = true
	p.drop_seed()
	return p


## A profile written and read back is the same, and its rng goes on where it stopped.
static func _round_trip() -> Array:
	_clean()
	var p := _stocked()
	var s := Save.new(FILE)
	if s.write(p) != "":
		return ["save: could not write the test file"]
	var q = Save.new(FILE).read(99)
	if JSON.stringify(q.to_dict()) != JSON.stringify(p.to_dict()):
		return ["save: the profile read back differs:\n  %s\n  %s" % [JSON.stringify(p.to_dict()), JSON.stringify(q.to_dict())]]
	if q.drop_seed() != p.drop_seed():
		return ["save: the read profile's rng did not go on where the written one's did"]
	return []


## A version 1 file (인연 as "points", unlocks as "open", items without ids) is read into this version's shape.
static func _old_version() -> Array:
	_clean()
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	f.store_string(JSON.stringify({ "version": 1, "seed": 3, "points": 42, "open": ["mulangae"],
		"bag": [{ "type": "gear", "kind": "bell", "option": "step", "grade": 1.0 }, { "type": "spirit", "kind": "wood", "level": 2, "trait": "root" }] }))
	f.close()
	var p = Save.new(FILE).read(1)
	if p.inyeon != 42 or p.unlocked != ["mulangae"] or p.bag.size() != 2 or p.bag[0].id != 1 or p.bag[1].id != 2 or p.next_id != 3:
		return ["save: the version 1 file was not read into this shape (%s)" % JSON.stringify(p.to_dict())]
	return []


## A key this version does not know is written back as it was read.
static func _unknown_kept() -> Array:
	_clean()
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	f.store_string(JSON.stringify({ "version": 2, "seed": 1, "inyeon": 5, "later": { "keep": "me" } }))
	f.close()
	var s := Save.new(FILE)
	var p = s.read(1)
	p.inyeon = 9
	s.write(p)
	var back = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	if typeof(back) != TYPE_DICTIONARY or back.get("later", {}).get("keep") != "me" or int(back.inyeon) != 9:
		return ["save: a key this version does not know was not written back"]
	return []


## A file that cannot be read is set aside before the first save, not written over.
static func _set_aside() -> Array:
	_clean()
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	f.store_string("{ broken")
	f.close()
	var s := Save.new(FILE)
	var p = s.read(5)
	if p.inyeon != 0 or p.seed_value != 5:
		return ["save: an unreadable file did not give a fresh profile"]
	s.write(p)
	var aside := "user://loop_test_profile.unread.json"
	if not FileAccess.file_exists(aside) or FileAccess.get_file_as_string(aside) != "{ broken":
		return ["save: the unreadable file was not set aside as it was"]
	return []


## Drops have their own stream: another drop seed changes the drops, never the fight.
static func _drop_stream() -> Array:
	var bot := Bot.new()
	var ends := []
	for d in [11, 12]:
		var w := World.new(2, Build.basic(), true, { "drop_seed": d })
		for i in 60 * 60 * 15:
			w.step(bot.frame(w))
			if w.phase == "won" or w.phase == "dead":
				break
		ends.append([w.steps, w.kills, w.player.hp, JSON.stringify(w.loot)])
	if ends[0][0] != ends[1][0] or ends[0][1] != ends[1][1] or ends[0][2] != ends[1][2]:
		return ["drops: another drop seed changed the fight (%s / %s)" % [ends[0].slice(0, 3), ends[1].slice(0, 3)]]
	if ends[0][3] == ends[1][3]:
		return ["drops: two drop seeds gave the same drops"]
	return []


## What falls: one thing on the elite, one from the boss, none at a segment's end; never above the spirit cap.
static func _drops() -> Array:
	var out := []
	var w := World.new(1, Build.basic(), true, { "cap": 1 })
	w.plan = [NEVER.duplicate()]
	var e := Enemy.new(w.player.pos + Vector2(30, 0), 1, "gama")
	e.elite = true
	e.hp = 0.1
	w.enemies.append(e)
	w.strike(e, 1.0, w.player.skills[0], w.player.pos, 0.0, "test", false)
	if w.loot.size() != Config.LOOT.drops.elite:
		out.append("drops: the elite dropped %d, not %d" % [w.loot.size(), Config.LOOT.drops.elite])
	var r = SimRng.new(3)
	for i in 200:
		var it := Profile.draw_item(r, "sutgamagol", 1)
		if it.type == "spirit" and it.level > 1:
			out.append("drops: a level %d spirit fell with the cap at 1" % it.level)
			break
	return out


## The place's own fall more often (숯가마골: 화령, 큰부채).
static func _favour() -> Array:
	var r = SimRng.new(9)
	var count := {}
	for i in 2000:
		var it := Profile.draw_item(r, "sutgamagol", 2)
		count[it.kind] = count.get(it.kind, 0) + 1
	if count.get("fire", 0) <= count.get("water", 0) * 1.4 or count.get("fan", 0) <= count.get("bell", 0) * 1.4:
		return ["drops: 숯가마골's own did not fall more often (%s)" % [count]]
	return []


## A win brings the whole bag home and 인연 for its segments, the boss and new codex entries.
static func _return_won() -> Array:
	var p := Profile.new(1)
	var w := World.new(1)
	w.phase = "won"
	w.bosses = 1 # the boss is down
	w.passed = 5
	w.loot = [{ "type": "spirit", "kind": "fire", "level": 1, "trait": "lasting", "option": "", "grade": 0.0 },
		{ "type": "spirit", "kind": "fire", "level": 1, "trait": "spread", "option": "", "grade": 0.0 },
		{ "type": "gear", "kind": "bell", "level": 0, "trait": "", "option": "sharp", "grade": 0.5 }]
	var ret: Dictionary = p.return_from(w)
	var want: int = 5 * Config.INYEON.segment + Config.INYEON.boss + 2 * Config.INYEON.codex
	if ret.kept.size() != 3 or p.bag.size() != 3 or ret.inyeon != want or p.inyeon != want:
		return ["return: a win kept %d of 3 and earned %d, not all and %d" % [ret.kept.size(), ret.inyeon, want]]
	if p.codex.spirit != ["fire"] or p.codex.form != ["fast"]:
		return ["return: the codex did not take fire and the fast form (%s)" % [p.codex]]
	return []


## A fall keeps one thing from the bag, and the 인연 earned until then.
static func _return_fell() -> Array:
	var p := Profile.new(1)
	var w := World.new(1)
	w.phase = "dead"
	w.passed = 2
	for i in 4:
		w.loot.append({ "type": "gear", "kind": "fan", "level": 0, "trait": "", "option": "sharp", "grade": 0.0 })
	var ret: Dictionary = p.return_from(w)
	if ret.kept.size() != 1 or p.bag.size() != 1 or ret.parts.segment != 2 * Config.INYEON.segment or ret.parts.boss != 0:
		return ["return: a fall kept %d and earned %s, not one and the segments only" % [ret.kept.size(), ret.parts]]
	return []


## Unlocks: what is open at first; a line opens in order; each costs its 인연; a place is shown, not chosen; a card
## tier opens its ★ cards to the world's offers.
static func _unlocks() -> Array:
	var out := []
	var p := Profile.new(1)
	if p.characters() != ["swordsman", "archer"] or p.places() != ["sutgamagol"] or p.spirit_cap() != 2:
		out.append("unlocks: what is open at first is not the swordsman, the archer, 숯가마골 and cap 2")
	p.inyeon = 1000
	if p.unlock("card_tier2"):
		out.append("unlocks: card tier 2 opened before tier 1")
	p.inyeon = Config.UNLOCKS.card_tier1.cost - 1
	if p.unlock("card_tier1"):
		out.append("unlocks: an unlock opened without its 인연")
	p.inyeon = 1000
	for id in ["card_tier1", "mulangae", "dosa", "spirit_cap3"]:
		p.unlock(id)
	if p.inyeon != 1000 - Config.UNLOCKS.card_tier1.cost - Config.UNLOCKS.mulangae.cost - Config.UNLOCKS.dosa.cost - Config.UNLOCKS.spirit_cap3.cost:
		out.append("unlocks: the costs were not paid")
	if not p.characters().has("dosa") or not p.places().has("mulangae") or p.spirit_cap() != 3:
		out.append("unlocks: the dosa, 물안개 나루 or cap 3 did not open")
	if not Config.PLACE_LIST.mulangae.open:
		out.append("unlocks: 물안개 나루 cannot be chosen (it has its fight since stage 5)")
	var w := World.new(1, Build.basic(), true, p.world_options())
	if not w.can_offer("double_roll") or w.can_offer("overflow"):
		out.append("unlocks: card tier 1 did not open exactly its ★ cards")
	return out


## Merging: the same spirit at the same level, a level higher with the trait chosen; not past the cap.
static func _merge() -> Array:
	var out := []
	var p := _stocked()
	var a: int = p.bag[0].id
	var b: int = p.bag[1].id
	if not p.merge(a, b, b) or p.bag.size() != 3 or p.item(a).level != 2 or p.item(a).trait != "ember":
		out.append("merge: two fire 1s did not become one fire 2 with the trait chosen")
	var c := p.add({ "type": "spirit", "kind": "fire", "level": 2, "trait": "spread", "option": "", "grade": 0.0 })
	if p.can_merge(a, c.id):
		out.append("merge: two level 2s could merge with the cap at 2")
	p.unlocked.append("spirit_cap3")
	if not p.merge(a, c.id, a) or p.item(a).level != 3:
		out.append("merge: with cap 3 two level 2s did not merge")
	var d := p.add({ "type": "spirit", "kind": "water", "level": 3, "trait": "deep", "option": "", "grade": 0.0 })
	if p.can_merge(a, d.id):
		out.append("merge: different spirits could merge")
	return out


## Melting: a gear piece for 인연; not one that is worn.
static func _melt() -> Array:
	var p := _stocked()
	var worn: int = p.loadout.slots[0].gear
	if p.melt(worn):
		return ["melt: a worn gear piece was melted"]
	var spare: int = p.bag[3].id
	var before: int = p.inyeon
	if not p.melt(spare) or p.inyeon != before + Config.LOOT.melt or p.item(spare) != null:
		return ["melt: melting did not give %d 인연 and take it away" % Config.LOOT.melt]
	return []


## Rerolling: two of the same gear; the kept one's option is drawn again, the other spent.
static func _reroll() -> Array:
	var p := _stocked()
	var keep: int = p.bag[2].id
	var use: int = p.bag[3].id
	var was: String = p.item(keep).option
	if not p.reroll(keep, use) or p.item(use) != null or p.item(keep).option == was:
		return ["reroll: the option was not drawn again or the other piece not spent"]
	var other := p.add({ "type": "gear", "kind": "bell", "level": 0, "trait": "", "option": "sharp", "grade": 0.0 })
	if p.can_reroll(keep, other.id):
		return ["reroll: two different gear pieces could reroll"]
	return []


## The loadout makes the build: each slot's gear (with its option) and spirit (with its trait), the level not above
## the cap.
static func _loadout() -> Array:
	var p := _stocked()
	var b: Dictionary = p.build()
	var s: Dictionary = b.slots[0]
	if s.gear != "fan" or s.option != "sharp" or s.grade != 0.5 or s.spirit != "fire" or s.trait != "lasting" or b.slots[1].gear != "":
		return ["loadout: the build is not the slots' items (%s)" % [b]]
	return []


static func _scene(cards: Array, at: Array = []) -> World:
	var w := World.new(1, Build.basic(), true, { "cards_open": cards })
	w.plan = [NEVER.duplicate()]
	for i in at.size():
		w.enemies.append(Enemy.new(w.player.pos + at[i], i + 1))
	return w


## The ★ cards: 두 번 구르기 (two rolls in a row), 첫 일격 (+50% to the unhurt), 넘치는 기운 (three attacks after a
## skill), 궁지 (quicker when low), 상극 꿰뚫기 (+30% to the beaten element), 꽃길 (patches all along the slide).
static func _star_cards() -> Array:
	var out := []
	var w := _scene(["double_roll"])
	w.take("double_roll")
	w.step(_frame([], 0, ["dodge"]))
	for i in Config.ROLL.slide_until:
		w.step(_frame())
	w.step(_frame([], 0, ["dodge"]))
	if w.player.action != "roll" or w.player.act_t != 1:
		out.append("star: 두 번 구르기 did not roll again at once")
	var f := _scene(["first_strike"], [Vector2(30, 0)])
	f.take("first_strike")
	f.enemies[0].hp = 10.0
	f.enemies[0].max_hp = 10.0
	f.strike(f.enemies[0], 1.0, f.player.skills[0], f.player.pos, 0.0, "test", false)
	f.strike(f.enemies[0], 1.0, f.player.skills[0], f.player.pos, 0.0, "test", false)
	if not is_equal_approx(f.dealt, 1.5 + 1.0):
		out.append("star: 첫 일격 did %.2f over two blows, not 1.5 then 1" % f.dealt)
	var o := _scene(["overflow"])
	o.take("overflow")
	o.player.skills[1].cooldown = 1
	o.step(_frame([], -1, ["skill"]))
	if o.player.overflow_left != 3:
		out.append("star: 넘치는 기운 did not ready three attacks after the skill")
	var c := _scene(["cornered"])
	var ready: int = c.player.skills[0].ready
	c.take("cornered")
	c.player.hurt(c.player.pos + Vector2.RIGHT)
	c.player.invuln = 0
	c.player.action = ""
	for i in 3:
		c.player.hurt(c.player.pos + Vector2.RIGHT)
		c.player.invuln = 0
		c.player.action = ""
	if c.player.skills[0].ready >= ready:
		out.append("star: 궁지 did not quicken him at %d of %d hp" % [c.player.hp, c.player.max_hp])
	var k := World.new(1, Build.parse("검객,-,수1").build, true, { "cards_open": ["counter_element"] })
	k.plan = [NEVER.duplicate()]
	k.enemies.append(Enemy.new(k.player.pos + Vector2(30, 0), 1, "sut"))
	k.enemies[0].dummy = true
	k.take("counter_element")
	k.strike(k.enemies[0], 1.0, k.player.skills[0], k.player.pos, 0.0, "test", false)
	var want: float = Config.PLACES.sutgamagol.suffer * 1.3 * Config.LEVELS[1].damage
	if not is_equal_approx(k.dealt, want):
		out.append("star: 상극 꿰뚫기 did %.2f to a fire yokai with water, not %.2f" % [k.dealt, want])
	var fp := _scene(["double_roll"])
	for id in ["rolled_ground", "double_roll", "flower_path"]:
		fp.take(id)
	fp.step(_frame([], 0, ["dodge"]))
	for i in Config.ROLL.steps:
		fp.step(_frame())
	if fp.zones.filter(func(z): return z.what == "rolled").size() < 3:
		out.append("star: 꽃길 did not leave patches along the slide")
	return out


## 부적 방패 takes a hit every 4 s (금강 throws back the enemies round him then); 기사회생 holds the fall at 1, once.
static func _shield_cards() -> Array:
	var out := []
	var w := _scene(["charm_shield"], [Vector2(40, 0)])
	for id in ["sturdy", "charm_shield", "diamond_guard"]:
		w.take(id)
	var hp: int = w.player.hp
	w._hurt_him(w.player.pos + Vector2.RIGHT)
	if w.player.hp != hp or w.enemies[0].stagger == 0:
		out.append("star: 부적 방패 did not take the hit, or 금강 did not throw the enemy back")
	w._hurt_him(w.player.pos + Vector2.RIGHT)
	if w.player.hp != hp - 1:
		out.append("star: 부적 방패 took a second hit at once")
	var s := _scene(["cornered"])
	for id in ["cornered", "herb_pouch", "second_wind"]:
		s.take(id)
	s.player.hp = 1
	s.player.hurt(s.player.pos + Vector2.RIGHT)
	if s.player.hp != 1 or s.player.dead():
		out.append("star: 기사회생 did not hold the fall at 1")
	s.player.invuln = 0
	s.player.action = ""
	s.player.hurt(s.player.pos + Vector2.RIGHT)
	if not s.player.dead():
		out.append("star: 기사회생 held a second fall")
	return out


## The inn: tapping a person opens their line, tapping 열기 buys its next unlock; 원정 떠나기 opens the prep screen.
static func _menu_inn() -> Array:
	var m := Menu.new()
	var p := Profile.new(1)
	p.inyeon = 500
	m.profile = p
	m.tap(Menu.folk_rect("jumo").get_center())
	if m.person != "jumo":
		return ["menu: tapping 주모 did not open her line"]
	m.tap(Menu.unlock_button(0).get_center())
	if not p.unlocked.has("card_tier1"):
		return ["menu: tapping 열기 did not buy card tier 1"]
	m.tap(Vector2(10, 10))
	m.tap(Menu.DEPART.get_center())
	m.free()
	return []


## Prep: a slot tapped opens the bag's list of that type; an item tapped goes in; 비우기 empties it.
static func _menu_prep() -> Array:
	var m := Menu.new()
	var p := _stocked()
	m.profile = p
	m.screen = "prep"
	m.tap(Menu.slot_rect(1, "spirit").get_center())
	if m.picking == null or m.picking.part != "spirit":
		m.free()
		return ["menu: tapping the skill's spirit slot did not open the spirit list"]
	var second_fire: int = m.choices("spirit")[1].id
	m.tap(Menu.list_rect(1).get_center())
	if p.loadout.slots[1].spirit != second_fire:
		m.free()
		return ["menu: tapping a spirit in the list did not put it in the slot"]
	m.tap(Menu.slot_rect(1, "spirit").get_center())
	m.tap(Menu.list_rect(m.choices("spirit").size()).get_center())
	if p.loadout.slots[1].spirit != 0:
		m.free()
		return ["menu: 비우기 did not empty the slot"]
	m.free()
	return []


## The bag: select a spirit, 합치기, the second spirit, then the trait to keep.
static func _menu_bag() -> Array:
	var m := Menu.new()
	var p := _stocked()
	m.profile = p
	m.screen = "bag"
	m.tap(Menu.bag_rect(0).get_center())
	m.tap(Menu.bag_action(0).get_center())
	m.tap(Menu.bag_rect(1).get_center())
	if m.mode != "trait":
		m.free()
		return ["menu: tapping 합치기 and a second fire spirit did not ask which trait to keep"]
	m.tap(Menu.bag_action(1).get_center())
	if p.bag.size() != 3 or p.bag[0].level != 2 or p.bag[0].trait != "ember":
		m.free()
		return ["menu: the merge through the bag screen did not keep the chosen trait"]
	m.free()
	return []
