## Scenes for the field's objects (R1; docs/CONCEPT.md, 맵 상호작용): where they stand, each one's answer to a blow
## and how the spirit that struck it changes the answer (parts, as skills are), the 성황당 돌탑's blessings, and that
## they are no enemies (no kill, no aim, no hold on the segment's end).
extends RefCounted

const World := preload("res://src/sim/world.gd")
const Enemy := preload("res://src/sim/enemy.gd")
const InputFrame := preload("res://src/sim/input_frame.gd")
const Config := preload("res://src/sim/config.gd")
const Skill := preload("res://src/sim/skill.gd")
const Build := preload("res://src/sim/build.gd")
const Profile := preload("res://src/sim/profile.gd")
const Field := preload("res://src/sim/field.gd")
const Painter := preload("res://src/art/painter.gd")

const NEVER := { "at": INF, "pos": Vector2.ZERO, "kind": "dokkaebi", "elite": false }


static func scenes() -> Array:
	return [_layout, _jar, _kiln, _pool, _bellows, _cauldron, _lamp, _shrine, _no_enemy, _aim, _decor]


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


## A world with nothing coming, one object of kind at offset from him and enemies at these offsets.
static func _scene(kind: String, at: Vector2, foes: Array = [], build := "검객", options: Dictionary = {}) -> World:
	var w := World.new(1, Build.parse(build).build, true, options)
	w.plan = [NEVER.duplicate()]
	w.boss_due = false
	w.enemies = []
	var o := Enemy.new(w.player.pos + at, 1000, kind)
	o.state = "ready"
	w.props = [o]
	for i in foes.size():
		var e := Enemy.new(w.player.pos + foes[i], i + 1, "dokkaebi")
		e.dummy = true
		w.enemies.append(e)
	return w


## A blow from a skill with this spirit ("" for none).
static func _blow(spirit := "") -> Dictionary:
	var s := Skill.empty_slot()
	s.spirit = spirit
	return Skill.assemble("swordsman", "main", s)


## They stand in the band round the field, clear of where he starts, the same for the same seed and segment: the
## place's own, the 돌탑 in its segment only, 1-2 장독 (Config.FIELD_OBJECTS); the ground's props take the spots left.
static func _layout() -> Array:
	var out := []
	for place in ["sutgamagol", "mulangae", "soebu", "jeo"]:
		for seg in 5:
			var a := Field.layout(place, 11, seg)
			if a != Field.layout(place, 11, seg):
				out.append("layout: not the same twice")
			var kinds: Array = a.map(func(o): return o.kind)
			for own in Config.FIELD_OBJECTS.own[place]:
				if not kinds.has(own):
					out.append("layout: %s segment %d has no %s" % [place, seg, own])
			var jars: int = kinds.count("jar")
			if jars < Config.FIELD_OBJECTS.jars[0] or jars > Config.FIELD_OBJECTS.jars[0] + Config.FIELD_OBJECTS.jars[1]:
				out.append("layout: %d 장독 in %s segment %d" % [jars, place, seg])
			if kinds.has("shrine") != (place != "jeo" and seg == Field.shrine_segment(11)):
				out.append("layout: the 돌탑 in %s segment %d" % [place, seg])
			for o in a:
				if o.pos.distance_to(Config.PLAYER.start) < Config.FIELD_OBJECTS.clear or not Config.FIELD.grow(-Config.FIELD_OBJECTS.band[0] + 1.0).has_point(o.pos):
					out.append("layout: %s at %s is out of the band" % [o.kind, o.pos])
	var spots := Painter.prop_spots(Field.salt(11, 1))
	var objs := Field.layout("sutgamagol", 11, 1)
	if spots.slice(0, objs.size()) != objs.map(func(o): return o.pos):
		out.append("layout: the objects do not stand on the first of the ground's spots")
	return out


## A 장독 breaks: hurt, he heals 1 some of the time (heal_chance), else and when whole it gives a 혼불 조각 (인연 home).
static func _jar() -> Array:
	var out := []
	var heals := 0
	for i in 40: # hurt: a heal heal_chance of the time, else a 혼불 조각
		var w := _scene("jar", Vector2(30, 0))
		w.rng = load("res://src/sim/rng.gd").new(100 + i)
		w.player.hp -= 2
		w.strike(w.props[0], 1.0, _blow(), w.player.pos, 0.0, "slash")
		if w.props[0].state != "broken" or (w.player.hp == Config.PLAYER.hp - 1) == (w.shards == 1):
			return ["jar: struck while hurt, it did not break and give one of a heal or a 혼불 조각"]
		heals += int(w.player.hp == Config.PLAYER.hp - 1)
	if heals < roundi(40 * Config.OBJECTS.jar.heal_chance * 0.3) or heals > roundi(40 * Config.OBJECTS.jar.heal_chance * 2.0):
		out.append("jar: hurt, 40 of them healed %d times (about %d%%)" % [heals, roundi(100 * Config.OBJECTS.jar.heal_chance)])
	var full := _scene("jar", Vector2(30, 0))
	full.strike(full.props[0], 1.0, _blow(), full.player.pos, 0.0, "slash")
	if full.shards != 1:
		out.append("jar: struck at full hp, it gave no 혼불 조각")
	var p := Profile.new(1)
	full.phase = "dead"
	if p.return_from(full).parts.shard != Config.SHARD:
		out.append("jar: the 혼불 조각 brought no 인연 home")
	return out


## 숯가마: struck, it warns, then bursts and burns what is near; struck with fire, wider.
static func _kiln() -> Array:
	var out := []
	var T: Dictionary = Config.OBJECTS.kiln
	var far: float = T.reach * 1.25 # in reach only with fire
	for spirit in ["", "fire"]:
		var w := _scene("kiln", Vector2(60, 0), [Vector2(60, 30), Vector2(60 + far, 0)])
		w.strike(w.props[0], 1.0, _blow(spirit), w.player.pos, 0.0, "slash")
		if w.props[0].state != "warn":
			return ["kiln: struck, it did not warn first"]
		var hp0: float = w.enemies[0].hp
		_run(w, T.warn - 1)
		if w.enemies[0].hp < hp0:
			out.append("kiln: it burst before its warning ran out")
		_run(w, 2 + Config.FREEZE.hit) # the blow's hit-stop holds the clock too
		if w.enemies[0].burn_left <= 0:
			out.append("kiln: the one beside it was not burned")
		if (w.enemies[1].burn_left > 0) != (spirit == "fire"):
			out.append("kiln: the one %.0f px off was %s burned with %s" % [far, "" if w.enemies[1].burn_left > 0 else "not", spirit if spirit != "" else "no spirit"])
		_run(w, T.cool + Config.FREEZE.hit + 1)
		if w.props[0].state != "ready":
			out.append("kiln: it was not ready again after its wait")
	return out


## 물웅덩이: what stands in it is slowed; struck with water it freezes them, struck without, it does not.
static func _pool() -> Array:
	var out := []
	var w := _scene("pool", Vector2(80, 0), [Vector2(80, 10)])
	_run(w, 2)
	if w.enemies[0].slow < Config.OBJECTS.pool.slow:
		out.append("pool: standing in it, it was not slowed")
	w.strike(w.props[0], 1.0, _blow("fire"), w.player.pos, 0.0, "slash")
	if w.enemies[0].frozen > 0:
		out.append("pool: struck with fire, it froze")
	var c := _scene("pool", Vector2(80, 0), [Vector2(80, 10)])
	c.strike(c.props[0], 1.0, _blow("water"), c.player.pos, 0.0, "slash")
	if c.enemies[0].frozen != Config.OBJECTS.pool.spirit.water.set.freeze:
		out.append("pool: struck with water, what stood in it did not freeze")
	return out


## 풀무: the enemies in front of it, away from him, are blown back; with wood, harder.
static func _bellows() -> Array:
	var knocks := []
	for spirit in ["", "wood"]:
		var w := _scene("bellows", Vector2(40, 0), [Vector2(100, 0)])
		w.enemies[0].dummy = false
		w.strike(w.props[0], 1.0, _blow(spirit), w.player.pos, 0.0, "slash")
		knocks.append(w.enemies[0].knock.x)
	if knocks[0] <= 0.0 or knocks[1] <= knocks[0]:
		return ["bellows: the enemy in front was pushed %s, with wood %s (away from him, harder)" % knocks]
	return []


## 쇳물 통: tipped over, a pool that hurts them, not him; with metal it lasts twice as long.
static func _cauldron() -> Array:
	var out := []
	var lefts := []
	for spirit in ["", "metal"]:
		var w := _scene("cauldron", Vector2(40, 0), [Vector2(40, 10)])
		w.strike(w.props[0], 1.0, _blow(spirit), w.player.pos, 0.0, "slash")
		var z: Array = w.zones.filter(func(x): return x.what == "spill")
		if z.size() != 1:
			return ["cauldron: struck, it made no molten pool"]
		lefts.append(z[0].left)
		w.player.pos = w.props[0].pos
		var hp: int = w.player.hp
		var foe: float = w.enemies[0].hp
		w.enemies[0].dummy = false
		w.enemies[0].frozen = 9999
		_run(w, 60)
		if w.player.hp != hp:
			out.append("cauldron: its pool hurt him")
		if w.enemies[0].hp >= foe:
			out.append("cauldron: its pool did not hurt the enemy in it")
	if lefts[1] != lefts[0] * 2:
		out.append("cauldron: with metal it lasts %d, not twice %d" % [lefts[1], lefts[0]])
	return out


## 돌장승: lit, no 혼 near it gets up and 어둑시니 near it shrinks.
static func _lamp() -> Array:
	var out := []
	var w := _scene("lamp", Vector2(60, 0), [], "검객", { "place": "soebu" })
	w.go_deep()
	w.plan = [NEVER.duplicate()]
	w.boss_due = false
	w.enemies = []
	var o := Enemy.new(w.player.pos + Vector2(60, 0), 1000, "lamp")
	o.state = "ready"
	w.props = [o]
	var e = w._come("dokkaebi", o.pos + Vector2(30, 0), 1.0)
	w.strike(e, 100.0, _blow(), w.player.pos, 0.0, "slash")
	var eod = w._come("eod", o.pos + Vector2(-30, 0), 1.0)
	eod.dummy = true
	eod.gazed = Config.ENEMIES.eod.grow * 3.0
	eod._restage(4)
	w.strike(o, 1.0, _blow(), w.player.pos, 0.0, "slash")
	w.player.face = (eod.pos - w.player.pos).normalized()
	_run(w, Config.ENEMIES.hon.revive + 10)
	if w.enemies.any(func(x): return x.kind == "dokkaebi" and not x.dead):
		out.append("lamp: a 혼 near it got up while it was lit")
	if eod.stage >= 4:
		out.append("lamp: an 어둑시니 near it did not shrink, though he looked at it")
	return out


## 성황당 돌탑: stood on 2 s, three blessings to choose from (no reroll), once an expedition; each does what it says.
static func _shrine() -> Array:
	var out := []
	var w := _scene("shrine", Vector2(0, 0))
	_run(w, Config.OBJECTS.shrine.stand - 2)
	if w.phase != "fight":
		out.append("shrine: it asked before he had stood 2 s")
	_run(w, 3)
	if w.phase != "pick" or w.offer.size() != 3 or w.offer.any(func(id): return not Config.BLESSINGS.has(id)) or w.can_reroll():
		return out + ["shrine: stood on 2 s, it did not offer the three blessings (phase %s)" % w.phase]
	var speed: float = w.player.speed_bonus
	w.take("windward")
	if not is_equal_approx(w.player.speed_bonus, speed + Config.BLESSINGS.windward.speed):
		out.append("shrine: 바람결 did not quicken him")
	var hp := _scene("shrine", Vector2(0, 0))
	_run(hp, Config.OBJECTS.shrine.stand + 1)
	hp.take("stone_guard")
	if hp.player.max_hp != Config.PLAYER.hp + 1:
		out.append("shrine: 돌탑의 가호 did not raise his most hp by 1")
	var cd := _scene("shrine", Vector2(0, 0))
	var was: int = cd.player.skills[1].cooldown
	_run(cd, Config.OBJECTS.shrine.stand + 1)
	cd.take("clear_breath")
	if cd.player.skills[1].cooldown >= was:
		out.append("shrine: 맑은 숨 did not shorten his skill's wait")
	if not cd.shrine_used or cd.props[0].state != "broken":
		out.append("shrine: it can be used again")
	return out


## An object is no enemy: striking it is no kill, and the segment ends without it.
static func _no_enemy() -> Array:
	var out := []
	var w := _scene("jar", Vector2(30, 0))
	w.strike(w.props[0], 1.0, _blow(), w.player.pos, 0.0, "slash")
	if w.kills != 0:
		out.append("objects: a 장독 broken was counted a kill")
	var s := _scene("kiln", Vector2(60, 0))
	s.plan = []
	_run(s, 2)
	if s.phase == "fight" and s.segment == 0:
		out.append("objects: the segment did not end with only an object standing")
	return out


## The aim (자는 동안 정한 것): with no enemy in reach it turns to the nearest object that answers a blow; an enemy in
## reach always comes first; the 돌탑 (stood on, not struck) is never aimed at.
static func _aim() -> Array:
	var out := []
	var w := _scene("jar", Vector2(100, 40))
	var to_jar: Vector2 = (w.props[0].pos - w.player.pos).normalized()
	var a: Vector2 = w.aim(w.player.pos, Vector2.RIGHT, 300.0)
	if a.angle_to(to_jar) > Vector2.RIGHT.angle_to(to_jar) - 0.01:
		out.append("aim: with no enemy in reach it did not turn toward the 장독")
	var e := Enemy.new(w.player.pos + Vector2(150, -40), 1, "dokkaebi")
	w.enemies.append(e)
	var b: Vector2 = w.aim(w.player.pos, Vector2.RIGHT, 300.0)
	if b.y > 0.0:
		out.append("aim: with an enemy in reach it turned to the 장독, not the enemy")
	var s := _scene("shrine", Vector2(100, 40))
	if s.aim(s.player.pos, Vector2.RIGHT, 300.0) != Vector2.RIGHT:
		out.append("aim: it turned to the 돌탑")
	return out


## 숯가마골's ground has no 숯가마 among its props: only the one that answers a blow looks like one.
static func _decor() -> Array:
	if Config.PLACES.sutgamagol.props.has("sut_kiln"):
		return ["decor: the 숯가마 is still among 숯가마골's props"]
	return []
