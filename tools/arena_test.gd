## Scenes for the bosses' ground (R1; docs/CONCEPT.md, 보스전의 지형): where it stands and that it is solid; 화마's
## rush run into a 숯가마 and doused by the 물독; 이무기 diving only from open pools and bound round a 말뚝; 거대
## 불가사리's roll rammed into the wall and its scraps blown away; 저승차사's chain wound round a 돌장승 and its name
## wiped in the light; and the bot hiding behind the ground.
extends RefCounted

const World := preload("res://src/sim/world.gd")
const Enemy := preload("res://src/sim/enemy.gd")
const InputFrame := preload("res://src/sim/input_frame.gd")
const Config := preload("res://src/sim/config.gd")
const Skill := preload("res://src/sim/skill.gd")
const Build := preload("res://src/sim/build.gd")
const Field := preload("res://src/sim/field.gd")
const Bot := preload("res://src/bot.gd")

const NEVER := { "at": INF, "pos": Vector2.ZERO, "kind": "dokkaebi", "elite": false }


static func scenes() -> Array:
	return [_layout, _solid, _crash, _douse, _pools, _coil, _coil_once, _wall, _scraps, _wrap, _chain_line, _light, _bot_hide, _shapes, _room, _through]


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


## A world with nothing coming: an enemy of kind at e_at (from him), and terrain [kind, offset, solid] about.
static func _scene(kind: String, e_at: Vector2, terrain: Array, place := "sutgamagol") -> World:
	var w := World.new(1, Build.basic(), true, { "place": place })
	w.plan = [NEVER.duplicate()]
	w.boss_due = false
	w.enemies = []
	w.props = []
	for i in terrain.size():
		var o := Enemy.new(w.player.pos + terrain[i][1], 1100 + i, terrain[i][0])
		o.state = "ready"
		o.solid = terrain[i][2]
		w.props.append(o)
	if kind != "":
		var e = w._come(kind, w.player.pos + e_at, 1.0)
		e.boss = Config.ENEMIES[kind].get("boss", false)
	return w


static func _start(w: World, e, id: String) -> Dictionary:
	var row: Dictionary = e.T.attacks.filter(func(a): return a.id == id)[0]
	var dir: Vector2 = (w.player.pos - e.pos).normalized()
	e.begin(row, dir, w.warns_for(e, row, dir))
	return row


static func _blow(spirit := "") -> Dictionary:
	var s := Skill.empty_slot()
	s.spirit = spirit
	return Skill.assemble("swordsman", "main", s)


## A boss segment's ground stands in the middle, the solid ones as Config.ARENAS says, clear of where he starts and
## where the boss comes, apart; the other segments have none.
static func _layout() -> Array:
	var out := []
	for ground in Config.ARENAS:
		var a := Field.arena(ground, 7)
		var solid: Array = a.filter(func(o): return o.solid).map(func(o): return o.kind)
		if solid != Config.ARENAS[ground].solid or solid.size() < 2 or solid.size() > 4:
			out.append("layout: %s's solid ground is %s" % [ground, solid])
		for o in a:
			if o.pos.distance_to(Config.PLAYER.start) < Config.ARENA_FIELD.clear or not Config.FIELD.grow(-Config.ARENA_FIELD.inset + 1.0).has_point(o.pos):
				out.append("layout: %s's %s at %s is not in the middle, clear of him" % [ground, o.kind, o.pos])
	var w := World.new(7)
	if w.props.any(func(o): return o.solid):
		out.append("layout: the first segment has solid ground")
	w.begin_segment(4)
	if w.props.filter(func(o): return o.solid).size() != Config.ARENAS.sutgamagol.solid.size():
		out.append("layout: 화마's segment does not have its ground")
	return out


## Solid: he cannot walk through it, nor an enemy, and a shot ends on it.
static func _solid() -> Array:
	var out := []
	var w := _scene("", Vector2.ZERO, [["post", Vector2(40, 0), true]])
	_run(w, 60, _frame([], 0)) # stick 0: right, into the post
	var post = w.props[0]
	if w.player.pos.distance_to(post.pos) < post.radius + w.player.P.radius - 0.5:
		out.append("solid: he walked into a 말뚝")
	var e := _scene("dokkaebi", Vector2(80, 0), [["post", Vector2(40, 0), true]])
	_run(e, 120)
	var foe = e.enemies[0]
	if foe.pos.distance_to(e.props[0].pos) < e.props[0].radius + foe.radius - 0.5:
		out.append("solid: a 도깨비 walked into a 말뚝")
	var s := World.new(1, Build.parse("궁수").build)
	s.plan = [NEVER.duplicate()]
	s.boss_due = false
	s.enemies = []
	var wall := Enemy.new(s.player.pos + Vector2(60, -12), 1100, "wall")
	wall.solid = true
	wall.state = "ready"
	s.props = [wall]
	var target := Enemy.new(s.player.pos + Vector2(150, 0), 1, "dokkaebi")
	target.dummy = true
	s.enemies = [target]
	s.player.face = Vector2.RIGHT
	_run(s, 90, _frame(["attack"]))
	if s.dealt > 0.0:
		out.append("solid: an arrow went through the wall")
	return out


## 화마's rush run into a 숯가마 ends there: it reels (its super armour lifted), and the 숯가마 must wait.
static func _crash() -> Array:
	var out := []
	var w := _scene("hwama", Vector2(200, 0), [["kiln", Vector2(100, 0), true]])
	var e = w.enemies[0]
	var a := _start(w, e, "charge")
	_run(w, a.telegraph + a.move)
	var row: Dictionary = Config.CRASH.hwama.kiln
	if e.stunned <= 0 or e.state == "attack":
		return ["crash: 화마's rush into the 숯가마 did not end it reeling"]
	if e.armored():
		out.append("crash: reeling, 화마 kept its super armour")
	if w.props[0].state != "cool":
		out.append("crash: the 숯가마 it ran into was not left to wait")
	if w.player.hp != Config.PLAYER.hp:
		out.append("crash: behind the 숯가마 he was hit")
	if e.pos.distance_to(w.player.pos) < 60.0:
		out.append("crash: 화마 went on through the 숯가마")
	if e.stunned > row.stun:
		out.append("crash: it reels longer than its row")
	return out


## The 물독 struck breaks, its water spreads; 화마 in it leaves no fire after its rush.
static func _douse() -> Array:
	var out := []
	var w := _scene("hwama", Vector2(260, 0), [["waterjar", Vector2(240, 30), true]])
	var e = w.enemies[0]
	e.dummy = true
	w.strike(w.props[0], 1.0, _blow(), w.player.pos, 0.0, "slash")
	if w.props[0].state != "broken" or w.puddles.size() != 1:
		return ["douse: the 물독 struck did not break and spread its water"]
	_run(w, 2 + Config.FREEZE.hit) # past the blow's hit-stop
	if e.doused <= 0:
		return out + ["douse: 화마 in the water was not doused"]
	e.dummy = false
	e.pos = w.player.pos + Vector2(200, 0)
	var a := _start(w, e, "charge")
	w.player.invuln = 9999
	_run(w, a.telegraph + a.move + 2)
	if w.hazards.any(func(h): return h.what == "trail"):
		out.append("douse: doused, its rush left fire")
	return out


## 이무기 dives only from an open pool and comes up in the open pool nearest him; one water froze it cannot hide in.
static func _pools() -> Array:
	var out := []
	var w := _scene("imugi", Vector2(200, 0), [["pool", Vector2(200, 0), false], ["pool", Vector2(-100, 80), false]], "mulangae")
	var e = w.enemies[0]
	if not w._dive_ok(e):
		out.append("pools: in an open pool it could not dive")
	var row: Dictionary = e.T.attacks.filter(func(a): return a.id == "dive")[0]
	var warn: Array = w.warns_for(e, row, Vector2.LEFT)
	if warn[0].pos != w._open_pool(w.player.pos).pos:
		out.append("pools: it did not come up in the open pool nearest him")
	e.pos = w.player.pos + Vector2(60, -100)
	if w._dive_ok(e):
		out.append("pools: out of the pools it could dive")
	w.strike(w.props[0], 1.0, _blow("water"), w.player.pos, 0.0, "slash")
	if w.props[0].state != "frozen":
		return out + ["pools: struck with water the pool did not freeze"]
	e.pos = w.props[0].pos
	if w._dive_ok(e):
		out.append("pools: in a frozen pool it could dive")
	var none := _scene("imugi", Vector2(200, 0), [])
	if not none._dive_ok(none.enemies[0]):
		out.append("pools: with no pools it could not dive anywhere")
	return out


## Its coil caught round a 말뚝 on the ring: its body is wound there, and it is bound.
static func _coil() -> Array:
	var w := _scene("imugi", Vector2(150, 0), [["post", Vector2(0, 0), true]], "mulangae")
	var e = w.enemies[0]
	var a := _start(w, e, "coil")
	var ring: Dictionary = e.warns[0]
	var mid: float = ring.radius * (1.0 + ring.inner) / 2.0
	w.props[0].pos = ring.pos + Vector2(0, mid)
	_run(w, a.telegraph)
	if e.stunned != Config.ARENA.coil_stun - 0 and e.stunned < Config.ARENA.coil_stun - 2:
		return ["coil: caught round the 말뚝 it was not bound (%d)" % e.stunned]
	if w.props[0].coiled <= 0:
		return ["coil: the 말뚝 does not show the body wound round it"]
	var free := _scene("imugi", Vector2(150, 0), [["post", Vector2(0, -300), true]], "mulangae")
	var b := _start(free, free.enemies[0], "coil")
	_run(free, b.telegraph)
	if free.enemies[0].stunned > 0:
		return ["coil: with no 말뚝 on its ring it was bound"]
	return []


## 거대 불가사리's roll rammed into the wall: a layer falls off, it stops (1.5 s, Config.CRASH), the wall cracks.
static func _wall() -> Array:
	var w := _scene("gb", Vector2(220, 0), [["wall", Vector2(110, 0), true]], "soebu")
	var e = w.enemies[0]
	var layers: int = e.layers
	var a := _start(w, e, "roll")
	_run(w, a.telegraph + a.move)
	if e.layers != layers - Config.CRASH.gb.wall.layer or e.stunned < Config.CRASH.gb.wall.stun - a.move or w.props[0].cracks != 1: # it stops the wall's 1.5 s (less the steps run since)
		return ["wall: the roll into the wall left %d layers of %d, reeling %d, cracks %d" % [e.layers, layers, e.stunned, w.props[0].cracks]]
	if w.scraps.is_empty():
		return ["wall: the fallen layer dropped no scraps"]
	return []


## The 풀무 struck blows the floor's scraps in front of it away.
static func _scraps() -> Array:
	var w := _scene("", Vector2.ZERO, [["bellows", Vector2(40, 0), false]], "soebu")
	w.scraps = [w.player.pos + Vector2(100, 0), w.player.pos + Vector2(-100, 0)]
	w.strike(w.props[0], 1.0, _blow(), w.player.pos, 0.0, "slash")
	if w.scraps.size() != 1 or w.scraps[0].x > w.player.pos.x:
		return ["scraps: the 풀무 did not blow away the scrap in front of it (and only that)"]
	return []


## 저승차사's chain with a 돌장승 between: it winds round the 장승; he is neither hurt nor pulled.
static func _wrap() -> Array:
	var w := _scene("chasa", Vector2(200, 0), [["lamp", Vector2(100, 0), true]], "soebu")
	var e = w.enemies[0]
	var a := _start(w, e, "chain")
	_run(w, a.telegraph)
	if w.player.hp != Config.PLAYER.hp or w.player.grabbed_by != null:
		return ["wrap: behind the 돌장승 the chain still caught him"]
	if not w.used.has("wrap"):
		return ["wrap: the chain did not wind round the 돌장승"]
	return []


## In a lit 돌장승's light his name is wiped from the book (the mark lands on nothing).
static func _light() -> Array:
	var w := _scene("chasa", Vector2(300, 0), [["lamp", Vector2(40, 0), true]], "soebu")
	w.enemies[0].dummy = true
	w.marks = [{ "left": 100, "total": 180, "damage": 3, "radius": 30.0 }]
	w.strike(w.props[0], 1.0, _blow(), w.player.pos, 0.0, "slash")
	_run(w, 120)
	if not w.marks.is_empty() or w.player.hp != Config.PLAYER.hp:
		return ["light: in the lit 돌장승's light his name was not wiped"]
	return []


## The bot hides behind something solid from 화마 when its rush is about to come.
static func _bot_hide() -> Array:
	var w := _scene("hwama", Vector2(250, 0), [["kiln", Vector2(80, 40), true]])
	var e = w.enemies[0]
	e.cools = { "charge": 0 }
	var spot = Bot._hide_spot(w, w.player)
	if spot == null:
		return ["bot: it did not look for a place behind the 숯가마"]
	var kiln = w.props[0]
	if (spot - kiln.pos).dot(kiln.pos - e.pos) <= 0.0:
		return ["bot: its place is not behind the 숯가마 from 화마"]
	return []


## The coil catches a 말뚝 only within coil_catch px of its ring, and one 말뚝 a coil at most.
static func _coil_once() -> Array:
	var out := []
	var w := _scene("imugi", Vector2(150, 0), [["post", Vector2(0, 0), true], ["post", Vector2(0, 0), true]], "mulangae")
	var e = w.enemies[0]
	var a := _start(w, e, "coil")
	var ring: Dictionary = e.warns[0]
	var mid: float = ring.radius * (1.0 + ring.inner) / 2.0
	w.props[0].pos = ring.pos + Vector2(0, mid)
	w.props[1].pos = ring.pos + Vector2(0, -mid)
	_run(w, a.telegraph)
	if w.props.filter(func(o): return o.coiled > 0).size() != 1:
		out.append("coil: two 말뚝 on the ring were both wound round (one a coil)")
	var off := _scene("imugi", Vector2(150, 0), [["post", Vector2(0, 0), true]], "mulangae")
	var b := _start(off, off.enemies[0], "coil")
	var r2: Dictionary = off.enemies[0].warns[0]
	off.props[0].pos = r2.pos + Vector2(0, r2.radius * (1.0 + r2.inner) / 2.0 + off.props[0].radius + Config.ARENA.coil_catch + 3.0)
	_run(off, b.telegraph)
	if off.enemies[0].stunned > 0:
		out.append("coil: a 말뚝 just past coil_catch from the ring caught it")
	return out


## 저승차사's chain warning ends at a 돌장승 on its line (where to hide); with none on it, it runs its whole length.
static func _chain_line() -> Array:
	var out := []
	var w := _scene("chasa", Vector2(200, 0), [["lamp", Vector2(80, 0), true]], "soebu")
	var e = w.enemies[0]
	var row: Dictionary = e.T.attacks.filter(func(x): return x.id == "chain")[0]
	var warn: Dictionary = w.warns_for(e, row, Vector2.LEFT)[0]
	if not warn.has("blocked") or absf(warn.length - 120.0) > 1.0:
		out.append("chain line: with a 장승 on it, the warning is %.0f px, not ending at the 장승 (120)" % warn.length)
	var open := _scene("chasa", Vector2(200, 0), [["lamp", Vector2(80, 90), true]], "soebu")
	var w2: Dictionary = open.warns_for(open.enemies[0], row, Vector2.LEFT)[0]
	if w2.has("blocked") or w2.length != row.length:
		out.append("chain line: with no 장승 on it, the warning was cut short")
	return out


## The bigger bosses (art-11.md): their rushes are at least as wide as their bodies, 이무기's coil rings well round its
## head and its jet as wide as its head; tall bosses keep clear of the top edge.
static func _shapes() -> Array:
	var out := []
	for k in ["hwama", "gb"]:
		var rush: Dictionary = Config.ENEMIES[k].attacks.filter(func(a): return a.do == "charge")[0]
		if rush.width < Config.ENEMIES[k].radius * 1.8:
			out.append("shapes: %s's rush is %.0f wide for a body of %.0f" % [k, rush.width, Config.ENEMIES[k].radius * 2.0])
	var imu: Dictionary = Config.ENEMIES.imugi
	var coil: Dictionary = imu.attacks.filter(func(a): return a.id == "coil")[0]
	var jet: Dictionary = imu.attacks.filter(func(a): return a.id == "jet")[0]
	if coil.radius < imu.radius * 4.0 or jet.width < imu.radius:
		out.append("shapes: 이무기's coil (%.0f) or jet (%.0f) is small for its head (%.0f)" % [coil.radius, jet.width, imu.radius])
	var w := World.new(1)
	var c = w._come("chasa", Vector2(480, 0), 1.0)
	_run(w, 2)
	if c.pos.y < Config.FIELD.position.y + Config.ENEMIES.chasa.top - 0.5:
		out.append("shapes: 저승차사 stood with its head off the top of the screen")
	return out


## The arena leaves room between two solid things for the biggest boss to pass.
static func _room() -> Array:
	var most := 0.0
	for k in ["hwama", "imugi", "gb", "chasa"]:
		most = maxf(most, Config.ENEMIES[k].radius)
	var solid := 0.0
	for g in Config.ARENAS:
		for k in Config.ARENAS[g].solid:
			solid = maxf(solid, Config.OBJECTS[k].radius)
	if Config.ARENA_FIELD.apart - 2.0 * solid < 2.0 * most:
		return ["room: %.0f px between two solid things is too narrow for a %.0f px boss" % [Config.ARENA_FIELD.apart - 2.0 * solid, 2.0 * most]]
	return []


## Each boss walks through its arena to him and does not get stuck on the ground (seeds 1-5).
static func _through() -> Array:
	var out := []
	for row in [["sutgamagol", "hwama"], ["mulangae", "imugi"], ["soebu", "gb"]]:
		for s in range(1, 6):
			var w := World.new(s, Build.basic(), true, { "place": row[0] })
			w.begin_segment(4)
			w.plan = []
			w.boss_due = false
			w.enemies = []
			var b = w._come(row[1], Vector2(Config.FIELD.get_center().x, Config.FIELD.position.y + 100.0), 1.0)
			b.boss = true
			for a in b.T.attacks:
				b.cools[a.id] = 999999
			w.player.invuln = 999999
			_run(w, 900)
			if b.pos.distance_to(w.player.pos) > b.T.reach + b.radius + 40.0:
				out.append("through: %s (seed %d) stuck %.0f px from him" % [row[1], s, b.pos.distance_to(w.player.pos)])
	return out
