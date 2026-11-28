## What lasts between expeditions (docs/CONCEPT.md, 구조에 미치는 영향): 인연 points, what is unlocked, the loot bag
## and the codex, the loadout last chosen, the settings, and the drop rng. Pure data like the world (S1): src/save.gd
## writes it to its file and reads it back (to_dict, from_dict). The world of an expedition gets its drop seed from
## here (drop_seed), so the same save and the same inputs give the same drops (the replay holds).
## An item is { id, type ("spirit" or "gear"), kind (a spirit or a gear id), level, trait, option, grade }.
extends RefCounted

const Config := preload("res://src/sim/config.gd")
const SimRng := preload("res://src/sim/rng.gd")
const Skill := preload("res://src/sim/skill.gd")
const Build := preload("res://src/sim/build.gd")

var seed_value := 1
var rng
var inyeon := 0
var unlocked: Array = [] # Config.UNLOCKS ids, in the order they were bought
var bag: Array = [] # items
var next_id := 1
var codex := { "spirit": [], "form": [], "resonance": [], "yokai": [] } # what has been brought home (spirit ids, gear forms) and set off (resonance keys, "coop:main/support"); yokai: kinds downed (their codex words, src/story.gd)
var deep_open: Array = [] # places whose boss has fallen: 저승 어귀 opens through them (더 깊이 가기)
var chasa_down: Array = [] # places through which 저승차사 has fallen
var chasa_twice: Array = [] # places through which it has fallen a second time (their second secret)
var secrets: Array = [] # resonance keys whose parts the codex shows (공명 비결, Config.SECRETS)
var talks_read: Array = [] # the inn talks read (src/story.gd ids)
var runs := 0
var wins := 0
var settings := { "sharp": false, "auto": false, "music": true }
## The loadout last chosen on the prep screen: the place, the character, each slot's gear and spirit (item ids, 0 for
## none), the support character and its gear (chosen now, fighting from stage 5).
var loadout := { "place": "sutgamagol", "character": "swordsman", "slots": [{ "gear": 0, "spirit": 0 }, { "gear": 0, "spirit": 0 }],
	"support": "archer", "support_gear": 0 }


func _init(seed_value_: int = 1) -> void:
	seed_value = seed_value_
	rng = SimRng.new(seed_value)


# --- What is open ---------------------------------------------------------------------------------------------

func characters() -> Array:
	var out: Array = Config.STARTING.characters.duplicate()
	for id in unlocked:
		if Config.UNLOCKS[id].has("character"):
			out.append(Config.UNLOCKS[id].character)
	return out


## The places unlocked (shown on the prep screen); only those with a fight (PLACE_LIST open) can be chosen.
func places() -> Array:
	var out: Array = Config.STARTING.places.duplicate()
	for id in unlocked:
		if Config.UNLOCKS[id].has("place"):
			out.append(Config.UNLOCKS[id].place)
	return out


func spirit_cap() -> int:
	var cap: int = Config.STARTING.spirit_cap
	for id in unlocked:
		cap = maxi(cap, Config.UNLOCKS[id].get("cap", 0))
	return cap


## The ★ cards the innkeeper has opened (World offers them).
func cards_open() -> Array:
	var out := []
	for id in unlocked:
		out.append_array(Config.UNLOCKS[id].get("cards", []))
	return out


## The next unlock in a person's line, or "".
func next_in_line(who: String) -> String:
	var best := ""
	for id in Config.UNLOCKS:
		var row: Dictionary = Config.UNLOCKS[id]
		if row.who == who and not unlocked.has(id) and (best == "" or row.order < Config.UNLOCKS[best].order):
			best = id
	return best


## Whether an unlock can be bought now: the next in its line, and the 인연 to pay for it.
func can_unlock(id: String) -> bool:
	return next_in_line(Config.UNLOCKS[id].who) == id and inyeon >= Config.UNLOCKS[id].cost


func unlock(id: String) -> bool:
	if not can_unlock(id):
		return false
	inyeon -= Config.UNLOCKS[id].cost
	unlocked.append(id)
	return true


# --- An expedition: out and back ------------------------------------------------------------------------------

## A seed for the next expedition's drops, drawn from the profile's rng.
func drop_seed() -> int:
	return 1 + rng.index(999999)


func item(id: int):
	for it in bag:
		if it.id == id:
			return it
	return null


## The build the loadout makes (Build): the items' kinds, levels, traits and options in each slot.
func build() -> Dictionary:
	var b := Build.basic(loadout.character)
	for i in 2:
		var slot: Dictionary = b.slots[i]
		var g = item(loadout.slots[i].gear)
		var s = item(loadout.slots[i].spirit)
		if g != null:
			slot.gear = g.kind
			slot.option = g.option
			slot.grade = g.grade
			slot.option2 = g.get("option2", "")
			slot.grade2 = g.get("grade2", 0.0)
		if s != null:
			slot.spirit = s.kind
			slot.level = mini(s.level, spirit_cap())
			slot.trait = s.trait
	return b


## What the world of the next expedition is given besides the build: its drop seed, the spirit cap, the open ★
## cards, the place.
func world_options() -> Dictionary:
	return { "drop_seed": drop_seed(), "cap": spirit_cap(), "cards_open": cards_open(), "place": loadout.place,
		"support": support() }


## The support character the loadout takes along, for the world: { character, slot } (its gear in its one slot), or
## {} when it is the main character himself.
func support() -> Dictionary:
	if loadout.support == loadout.character or not characters().has(loadout.support):
		return {}
	var slot := {}
	var g = item(loadout.support_gear)
	if g != null:
		slot = { "gear": g.kind, "option": g.option, "grade": g.grade, "option2": g.get("option2", ""), "grade2": g.get("grade2", 0.0) }
	return { "character": loadout.support, "slot": slot }


## Brings an expedition home (귀환): on a win the whole bag, on a fall one thing from it at random (the profile's
## rng); 인연 for each segment passed, the boss, and each codex entry the kept things open. Returns { kept, inyeon,
## parts (what each was for), new (codex entries) }.
func return_from(w) -> Dictionary:
	var won: bool = w.phase == "won"
	var loot: Array = w.loot.duplicate(true)
	var kept: Array = loot
	if not won and not loot.is_empty():
		kept = [loot[rng.index(loot.size())]]
	elif not won:
		kept = []
	var x: float = Config.INYEON.deep # 저승 어귀 pays this many times over
	var parts := { "segment": w.passed * Config.INYEON.segment + roundi(w.deep_passed * Config.INYEON.segment * x),
		"boss": (Config.INYEON.boss if w.bosses >= 1 else 0) + (roundi(Config.INYEON.boss * x) if w.bosses >= 2 else 0), "codex": 0 }
	var new := []
	for it in kept:
		var entry := codex_entry(it)
		if not codex[entry[0]].has(entry[1]):
			codex[entry[0]].append(entry[1])
			new.append(entry)
			parts.codex += roundi(Config.INYEON.codex * (x if it.get("deep", false) else 1.0))
		add(it)
	parts["resonance"] = 0
	for key in w.resonated:
		if not codex.resonance.has(key):
			codex.resonance.append(key)
			new.append(["resonance", key])
			parts.resonance += Config.INYEON.resonance
	for kind in w.met:
		if not codex.yokai.has(kind):
			codex.yokai.append(kind)
	var place: String = w.options.place
	if w.bosses >= 1 and not deep_open.has(place):
		deep_open.append(place)
	if w.deep and w.bosses >= 2: # 저승차사 downed through this place: its first secret, the second time its second
		var nth := 0
		if not chasa_down.has(place):
			chasa_down.append(place)
		elif not chasa_twice.has(place):
			chasa_twice.append(place)
			nth = 1
		else:
			nth = -1
		if nth >= 0 and not secrets.has(Config.SECRETS[place][nth]):
			secrets.append(Config.SECRETS[place][nth])
			new.append(["secret", Config.SECRETS[place][nth]])
	parts["shard"] = w.shards * Config.SHARD # 혼불 조각 from 장독 (맵 상호작용), kept whatever happens
	var earned: int = parts.segment + parts.boss + parts.codex + parts.resonance + parts.shard
	inyeon += earned
	runs += 1
	if won:
		wins += 1
	return { "kept": kept, "inyeon": earned, "parts": parts, "new": new, "won": won }


## The codex entry an item fills: ["spirit", its spirit] or ["form", its gear's form].
static func codex_entry(it: Dictionary) -> Array:
	return ["spirit", it.kind] if it.type == "spirit" else ["form", Config.GEAR[it.kind].form]


## Puts an item in the bag, with an id of its own.
func add(it: Dictionary) -> Dictionary:
	var copy := it.duplicate()
	copy["id"] = next_id
	next_id += 1
	bag.append(copy)
	return copy


func equipped(id: int) -> bool:
	if id == 0:
		return false
	for s in loadout.slots:
		if s.gear == id or s.spirit == id:
			return true
	return loadout.support_gear == id


# --- The bag (겹친 물건 처리) ------------------------------------------------------------------------------------

## Whether two spirits can be merged: the same spirit at the same level, below the cap.
func can_merge(a: int, b: int) -> bool:
	var x = item(a)
	var y = item(b)
	return x != null and y != null and a != b and x.type == "spirit" and y.type == "spirit" and x.kind == y.kind \
		and x.level == y.level and x.level < spirit_cap()


## Merges two spirits into one a level higher, with the trait of the one named keep (a or b). The merged spirit keeps
## a's id, and a slot that held b now holds it.
func merge(a: int, b: int, keep: int) -> bool:
	if not can_merge(a, b) or (keep != a and keep != b):
		return false
	var x = item(a)
	x.level += 1
	x.trait = item(keep).trait
	_remove(b, a)
	return true


## Whether a spirit can be sent back (혼불 돌려보내기, 자는 동안 정한 것): one not in a slot.
func can_release(id: int) -> bool:
	var it = item(id)
	return it != null and it.type == "spirit" and not equipped(id)


## Sends a spirit back for 인연 (Config.LOOT.release).
func release(id: int) -> bool:
	if not can_release(id):
		return false
	_remove(id, 0)
	inyeon += Config.LOOT.release
	return true


func can_melt(id: int) -> bool:
	var it = item(id)
	return it != null and it.type == "gear" and not equipped(id)


## Melts a gear piece into 인연 (Config.LOOT.melt).
func melt(id: int) -> bool:
	if not can_melt(id):
		return false
	_remove(id, 0)
	inyeon += Config.LOOT.melt
	return true


## Whether keep's option can be drawn again by spending use: two of the same gear piece.
func can_reroll(keep: int, use: int) -> bool:
	var x = item(keep)
	var y = item(use)
	return x != null and y != null and keep != use and x.type == "gear" and y.type == "gear" and x.kind == y.kind \
		and not equipped(use)


## Spends use to draw keep's option again (the profile's rng): another of the eight, its grade drawn again.
func reroll(keep: int, use: int) -> bool:
	if not can_reroll(keep, use):
		return false
	var x = item(keep)
	var others: Array = Config.OPTIONS.keys().filter(func(o): return o != x.option)
	x.option = others[rng.index(others.size())]
	x.grade = draw_grade(rng)
	_remove(use, 0)
	return true


## Takes an item out of the bag; a slot that held it holds instead (0: empty).
func _remove(id: int, instead: int) -> void:
	bag = bag.filter(func(it): return it.id != id)
	for s in loadout.slots:
		if s.gear == id:
			s.gear = instead
		if s.spirit == id:
			s.spirit = instead
	if loadout.support_gear == id:
		loadout.support_gear = instead


# --- Drawing loot (the world calls these with its drop rng) --------------------------------------------------

## One thing that falls in place, drawn from r: a spirit or a gear piece, the place's own more often.
static func draw_item(r, place: String, cap: int, deep := false) -> Dictionary:
	var favour: Dictionary = Config.PLACE_LIST[place]
	if r.next() < Config.LOOT.spirit:
		var kind := _favoured(r, Config.SPIRITS.keys(), favour.spirit)
		var level := 1
		var roll: float = r.next()
		var levels: Array = Config.DEEP_LOOT.levels if deep else Config.LOOT.levels
		for i in levels.size():
			roll -= levels[i]
			if roll < 0.0:
				level = i + 1
				break
		var traits := traits_of(kind)
		return { "type": "spirit", "kind": kind, "level": mini(level, cap), "trait": traits[r.index(traits.size())],
			"option": "", "grade": 0.0, "deep": deep }
	var gear := _favoured(r, Config.GEAR.keys(), favour.gear)
	var options: Array = Config.OPTIONS.keys()
	var it := { "type": "gear", "kind": gear, "level": 0, "trait": "", "option": options[r.index(options.size())], "grade": draw_grade(r), "deep": deep }
	if deep: # 저승 어귀: a second option, not the first again
		var others: Array = options.filter(func(o): return o != it.option)
		it["option2"] = others[r.index(others.size())]
		it["grade2"] = draw_grade(r)
	return it


static func _favoured(r, kinds: Array, own: String) -> String:
	var total := 0.0
	for k in kinds:
		total += Config.LOOT.favour if k == own else 1.0
	var roll: float = r.next() * total
	for k in kinds:
		roll -= Config.LOOT.favour if k == own else 1.0
		if roll < 0.0:
			return k
	return kinds.back()


static func draw_grade(r) -> float:
	var roll: float = r.next()
	var grades := [0.0, 0.5, 1.0]
	for i in Config.LOOT.grades.size():
		roll -= Config.LOOT.grades[i]
		if roll < 0.0:
			return grades[i]
	return grades.back()


## The traits a spirit can have: the four common and its own two.
static func traits_of(spirit: String) -> Array:
	return Config.TRAITS.keys().filter(func(t): return Config.TRAITS[t].spirit == "" or Config.TRAITS[t].spirit == spirit)


# --- To and from the file (src/save.gd) -----------------------------------------------------------------------

func to_dict() -> Dictionary:
	return { "seed": seed_value, "rng": str(rng.state()), "inyeon": inyeon, "unlocked": unlocked.duplicate(),
		"bag": bag.duplicate(true), "next_id": next_id, "codex": codex.duplicate(true), "runs": runs, "wins": wins,
		"settings": settings.duplicate(), "loadout": loadout.duplicate(true), "deep_open": deep_open.duplicate(),
		"chasa_down": chasa_down.duplicate(), "chasa_twice": chasa_twice.duplicate(), "secrets": secrets.duplicate(), "talks_read": talks_read.duplicate() }


## A profile from what to_dict gave (src/save.gd has checked its types). Unknown unlocks, items of kinds this
## version does not know and loadout ids no item has are left out.
static func from_dict(d: Dictionary):
	var p = load("res://src/sim/profile.gd").new(int(d.get("seed", 1)))
	var state = d.get("rng") # a string: a 64-bit state does not survive as a JSON number
	if typeof(state) == TYPE_STRING and state.is_valid_int():
		p.rng.set_state(state.to_int())
	p.inyeon = int(d.get("inyeon", 0))
	var u = d.get("unlocked", [])
	p.unlocked = u.filter(func(id): return Config.UNLOCKS.has(id)) if typeof(u) == TYPE_ARRAY else []
	var items = d.get("bag", [])
	for it in (items if typeof(items) == TYPE_ARRAY else []):
		if typeof(it) == TYPE_DICTIONARY and _known(it):
			var copy: Dictionary = it.duplicate()
			copy.id = int(it.id)
			copy.level = int(it.get("level", 0))
			copy.grade = float(it.get("grade", 0.0))
			if copy.has("grade2"):
				copy.grade2 = float(copy.grade2)
			p.bag.append(copy)
	p.next_id = maxi(int(d.get("next_id", 1)), 1 + p.bag.reduce(func(m, it): return maxi(m, it.id), 0))
	var cx = d.get("codex", {})
	if typeof(cx) == TYPE_DICTIONARY:
		p.codex = { "spirit": cx.get("spirit", []).duplicate(), "form": cx.get("form", []).duplicate(), "resonance": cx.get("resonance", []).duplicate(),
			"yokai": cx.get("yokai", []).duplicate() }
	for k in ["deep_open", "chasa_down", "chasa_twice", "secrets", "talks_read"]: # stage 6 (version 3); an older file has none
		var v = d.get(k, [])
		p.set(k, v.filter(func(x): return typeof(x) == TYPE_STRING) if typeof(v) == TYPE_ARRAY else [])
	p.runs = int(d.get("runs", 0))
	p.wins = int(d.get("wins", 0))
	var st = d.get("settings", {})
	if typeof(st) == TYPE_DICTIONARY:
		for k in p.settings:
			if typeof(st.get(k)) == TYPE_BOOL:
				p.settings[k] = st[k]
	var lo = d.get("loadout", {})
	if typeof(lo) == TYPE_DICTIONARY:
		if p.characters().has(lo.get("character", "")):
			p.loadout.character = lo.character
		if p.characters().has(lo.get("support", "")):
			p.loadout.support = lo.support
		if Config.PLACE_LIST.has(lo.get("place", "")):
			p.loadout.place = lo.place
		var slots = lo.get("slots", [])
		for i in mini(2, slots.size() if typeof(slots) == TYPE_ARRAY else 0):
			for k in ["gear", "spirit"]:
				var id := int(slots[i].get(k, 0)) if typeof(slots[i]) == TYPE_DICTIONARY else 0
				p.loadout.slots[i][k] = id if p.item(id) != null else 0
		var sg := int(lo.get("support_gear", 0))
		p.loadout.support_gear = sg if p.item(sg) != null else 0
	return p


static func _known(it: Dictionary) -> bool:
	if typeof(it.get("id")) != TYPE_FLOAT and typeof(it.get("id")) != TYPE_INT:
		return false
	if it.get("type") == "spirit":
		return Config.SPIRITS.has(it.get("kind", "")) and Config.TRAITS.has(it.get("trait", ""))
	return it.get("type") == "gear" and Config.GEAR.has(it.get("kind", "")) and Config.OPTIONS.has(it.get("option", "")) \
		and (it.get("option2", "") == "" or Config.OPTIONS.has(it.option2))


## How near the loadout is to each resonance (Config.RESONANCES), the nearest first: { key, name, have (of 3 parts:
## the character, then a slot's gear and spirit), done }. A resonance with a slot counts only that slot; the co-op of
## the main and the support character comes last when there is one, as { key "coop:...", name, have 2, done true }.
func resonance_status() -> Array:
	var out := []
	for key in Config.RESONANCES:
		var r: Dictionary = Config.RESONANCES[key]
		var want: PackedStringArray = key.split("/")
		var best := 0
		for i in 2:
			if r.has("slot") and r.slot != ["main", "skill"][i]:
				continue
			var g = item(loadout.slots[i].gear)
			var s = item(loadout.slots[i].spirit)
			var have := int(loadout.character == want[0]) + int(g != null and g.kind == want[1]) + int(s != null and s.kind == want[2])
			best = maxi(best, have)
		out.append({ "key": key, "name": r.name, "have": best, "done": best == 3 })
	out.sort_custom(func(a, b): return a.have > b.have or (a.have == b.have and a.key < b.key))
	var sup := support()
	if not sup.is_empty():
		var ck := "%s/%s" % [loadout.character, sup.character]
		if Config.COOPS.has(ck):
			out.append({ "key": "coop:" + ck, "name": Config.COOPS[ck].name, "have": 2, "done": true })
	return out
