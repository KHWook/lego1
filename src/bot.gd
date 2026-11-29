## A simple deterministic player for the replay test, `./verify --balance`, `./verify --variety` and `--bot` demo
## runs. It plays any build from the numbers of its skills (Skill.reach_of): it steps out of a warning (rolling when it
## can), rolls out of a crowd, uses its skill when something is in its reach, turns to the nearest enemy and attacks it
## when it is in reach, walks up to it otherwise, and a ranged one backs off from what comes too close.
## It reads the world and returns the InputFrame a player would produce; it never changes the world.
extends RefCounted

const InputFrame := preload("res://src/sim/input_frame.gd")
const Config := preload("res://src/sim/config.gd")
const Skill := preload("res://src/sim/skill.gd")

const CLEAR_OF := 6.0 # how far past a warning's edge counts as out of it
const CROWD := 3 # this many enemies close by is a crowd to roll out of
const CROWD_NEAR := 56.0 # how close counts for a crowd
const IN_REACH := 0.85 # it attacks an enemy this share of its main attack's reach (plus the body) away or closer
const TURN := Config.AIM.bend * 0.9 # it turns before attacking an enemy further than this from its facing: then the
# auto-aim reaches it
const LEAD := 0.9 # a slow shot is loosed only at what it reaches in this many seconds, before it walks away
const RANGED := 80.0 # a main attack reaching farther than this is ranged
const KEEP_OFF := 60.0 # a ranged one backs off from an enemy closer than this
const RUSH_FROM := 0.6 # it rushes at an enemy between this share of the rush's length and all of it
const SKILL_NEAR := 0.8 # it rains or seals on an enemy within this share of the skill's reach
const PROBE := 18.0 # how far ahead it looks before stepping toward a foe
const TRIES := 16 # ways round it tries when the straight way out is blocked
const ROLL_FROM := 36.0 # it rolls out of a danger this deep or deeper (px it must go; shallower, it walks out)
## The cards it takes first, in this order (a combined one before all; build cards after these; fillers last).
const PREFER := ["herb_pouch", "sturdy", "flurry", "edge", "quick_hand", "fire", "metal", "fifth_blow", "fork",
	"wider", "pierce_burst", "riposte", "iai_chain", "one_more", "range", "charm_stack", "charm_store", "water", "wood",
	"wide", "breath", "light_foot", "roll_master", "grudge_burst", "rolled_ground", "rest", "whetstone", "sandals"]
const HOME := Vector2(480.0, 300.0)
const KEEP_GEAR := 2 # gear pieces of a kind it keeps; more are melted
const SPIRIT_ORDER := ["fire", "metal", "water", "wood"] # the spirits it puts in first, at the same level
## The gear it plays best with, by character, best first (what ./verify --variety's bot column shows).
## Per slot (main, skill); gear not listed it leaves in the bag.
const GEAR_ORDER := {
	"swordsman": [["bell", "norigae"], ["fan", "knife", "norigae"]],
	"archer": [["bell", "knife"], ["knife", "norigae", "fan"]],
	"dosa": [["bell", "fan", "norigae"], ["bell", "knife", "fan"]],
}
const HOME_NEAR := 40.0
const DEEP_AT := 0.6 # 보스 뒤 선택: it goes deeper with this share of its hp or more, and a spirit on (자는 동안 정한 것: MVP 다듬기)
const MARK_ROLL := 8 # it rolls this many steps before 저승차사's name lands (inside the roll's unhurt steps)
const OBJECT_NEAR := 170.0 # 맵 상호작용: it goes to an object this near
const OBJECT_CROWD := 2 # a place object is worth striking when this many enemies stand within its reach
const JAR_CALM := 120.0 # it breaks a 장독 or stands on the 돌탑 only with no enemy this near
const JAR_ON_WAY := 80.0 # at full hp it breaks a 장독 only this near
const OBJECT_SHOT := 140.0 # a shooter strikes an object from no further than this
## 보스전의 지형: the rushes and chains it hides from behind something solid, by boss (the attack, and how many steps
## before it may come again it goes to hide); how near the spot counts as there.
const LURE := { "hwama": "charge", "gb": "roll", "chasa": "chain" }
const LURE_SOON := 60
const HIDE_NEAR := 10.0
const AROUND := 36.0 # px ahead it looks for something solid in its way


func frame(w) -> InputFrame:
	var f := InputFrame.new()
	if w.phase == "pick":
		f.pressed["pick_%d" % (choose(w) + 1)] = true
		return f
	if w.phase == "choice": # 더 깊이 가기 while it has DEEP_AT of its hp and a spirit in a slot, else home
		var spirit: bool = w.build.slots.any(func(s): return s.spirit != "")
		f.pressed["pick_2" if spirit and w.player.hp >= w.player.max_hp * DEEP_AT else "pick_1"] = true
		return f
	if w.phase != "fight":
		return f
	var p = w.player
	if not w.marks.is_empty(): # 보스전의 지형: in a lit 돌장승's light the name is wiped; strike one to light it
		var lamp = _light(w, p)
		if lamp != null and lamp.state == "lit" and lamp.pos.distance_to(p.pos) > lamp.get_meta("r", lamp.T).reach * 0.6:
			_steer(f, _around(w, p, lamp.pos - p.pos))
			return f
	var saving := false # a name is written over him: the roll is kept for it
	for m in w.marks:
		if m.left <= MARK_ROLL and m.left > 2 and p.roll_cool == 0:
			f.pressed["dodge"] = true
			return f
		saving = saving or m.left <= Config.ROLL.cooldown + MARK_ROLL
	if p.grab_left > 0 and p.roll_cool == 0 and not saving: # a hand or a chain holds him: roll out
		f.pressed["dodge"] = true
		return f
	var main: Dictionary = p.skills[0]
	var sk: Dictionary = p.skills[1]
	var away = _escape(w, p)
	if away != null:
		_steer(f, away)
		var rooted: bool = p.action == "attack" and p.act_t <= main.lock
		if p.roll_cool == 0 and not saving and (rooted or away.length() > ROLL_FROM):
			f.pressed["dodge"] = true
		return f
	var near: Array = w.enemies.filter(func(e): return e.pos.distance_to(p.pos) <= CROWD_NEAR)
	if near.size() >= CROWD and p.roll_cool == 0 and not saving:
		var middle := Vector2.ZERO
		for e in near:
			middle += e.pos
		_steer(f, p.pos - middle / near.size())
		f.pressed["dodge"] = true
		return f
	var thing = _object_to_use(w, p) # 맵 상호작용: an object worth going to (simply)
	if thing != null:
		var at: Vector2 = thing.pos - p.pos
		if thing.T.react == "shrine":
			if at.length() > thing.radius * 0.5:
				_steer(f, at)
			return f
		if at.length() <= Skill.reach_of(main) * IN_REACH + thing.radius and main.kind == "melee" or at.length() <= minf(Skill.reach_of(main), OBJECT_SHOT) and main.kind != "melee":
			if absf(p.face.angle_to(at)) > TURN and p.action == "":
				_steer(f, at)
			else:
				f.held["attack"] = true
		elif p.action != "attack" or p.act_t > main.lock:
			_steer(f, _around(w, p, at))
		return f
	var hide = _hide_spot(w, p) # 보스전의 지형: behind something solid when the boss's rush or chain is about to come
	if hide != null:
		if p.pos.distance_to(hide) > HIDE_NEAR:
			_steer(f, _around(w, p, hide - p.pos))
		return f
	var foe = _nearest(p.pos, w.enemies)
	if foe != null and foe.boss and foe.hardened > 0: # a 풀무 귀신 keeps the boss hard: the others first
		var other = _nearest(p.pos, w.enemies.filter(func(e): return not e.boss and not e.dead))
		if other != null:
			foe = other
	if foe == null:
		if p.pos.distance_to(HOME) > HOME_NEAR:
			_steer(f, HOME - p.pos)
		return f
	var to: Vector2 = foe.pos - p.pos
	var d := to.length()
	if p.charges > 0 and p.action == "" and _skill_now(sk, d) and (sk.kind != "rush" or _clear_path(w, p, to.normalized(), Skill.reach_of(sk))):
		_steer(f, to)
		f.pressed["skill"] = true
		return f
	var reach: float = Skill.reach_of(main)
	if main.kind == "shot":
		reach = minf(reach, main.speed * LEAD)
	var ranged: bool = reach > RANGED
	if ranged and d < KEEP_OFF:
		_steer(f, -to)
		return f
	if d <= reach * IN_REACH + foe.radius:
		if absf(p.face.angle_to(to)) > TURN and p.action == "":
			_steer(f, to) # one step toward it turns the facing
		else:
			f.held["attack"] = true
		return f
	if p.action != "attack" or p.act_t > main.lock:
		var turns: Array = [0.0, PI / 4.0, -PI / 4.0, PI / 2.0, -PI / 2.0] if main.kind == "melee" else [0.0] # a melee one goes round the danger in the way; a shooter waits
		for turn in turns:
			var dir: Vector2 = _around(w, p, to).normalized().rotated(turn)
			if not _unsafe(w, p, p.pos + dir * PROBE) and Config.FIELD.grow(-4.0).has_point(p.pos + dir * PROBE):
				_steer(f, dir)
				break
	return f


func _skill_now(sk: Dictionary, d: float) -> bool:
	if sk.kind == "rush":
		var length: float = Skill.reach_of(sk)
		return d >= length * RUSH_FROM and d <= length + sk.radius
	return d <= sk.reach * SKILL_NEAR


## Which way to step out of danger, or null: out of an enemy's warning (a circle or a ring away from its middle, a
## line sideways), a coal's landing mark or a burning patch it stands in, with CLEAR_OF to spare. The length is how
## far it must go to be out (it rolls when that is far).
func _escape(w, p, spare := CLEAR_OF):
	var way = _way_out(w, p, spare)
	if way == null:
		return null
	# the way out may run into the field's edge or another danger: of the ways round, the nearest to it that does not
	var best: Vector2 = way
	var best_turn := INF
	for i in TRIES:
		var dir: Vector2 = way.rotated(TAU * i / TRIES)
		var to: Vector2 = p.pos + dir.normalized() * (dir.length() + 4.0)
		if not Config.FIELD.grow(-4.0).has_point(to) or _unsafe(w, p, to):
			continue
		var turn: float = absf(angle_difference(0.0, TAU * i / TRIES))
		if turn < best_turn:
			best_turn = turn
			best = dir
	return best


## The way straight out of the danger it stands in (see _escape), or null.
func _way_out(w, p, spare: float):
	var shapes := _dangers(w)
	var reach: float = p.P.radius + spare
	for z in shapes:
		if not w.in_shape(z, p.pos, reach):
			continue
		var out: Vector2 = p.pos - z.pos
		var away: Vector2 = out.normalized() if out != Vector2.ZERO else Vector2.RIGHT
		match z.shape:
			"line":
				var side: Vector2 = z.dir.orthogonal()
				var across: float = side.dot(out)
				if across < 0.0:
					side = -side
				return side * (z.width / 2.0 + reach - absf(across))
			"ring":
				var hole: float = z.radius * z.inner
				if out.length() < hole - p.P.radius - 2.0: # in the hole in its middle: stay
					continue
				if out.length() < (hole + z.radius) / 2.0: # nearer the hole than the outside: into it
					return -away * (out.length() - hole + p.P.radius + 2.0)
				return away * (z.radius + reach - out.length())
		return away * (z.get("radius", 20.0) + reach - out.length())
	return null


## The shapes it keeps out of: the enemies' warnings (a charge's also while it rushes), the coals' marks, the burning
## patches.
func _dangers(w) -> Array:
	var shapes := []
	for e in w.enemies:
		if e.warning() or (e.state == "attack" and e.attack.do == "charge" and e.t <= e.attack.telegraph + e.attack.move):
			shapes.append_array(e.warns)
	for c in w.coals:
		shapes.append(c.warn)
	shapes.append_array(w.hazards)
	return shapes


## Whether a step to at would put it into a warning, a coal's mark or a burning patch.
func _unsafe(w, p, at: Vector2) -> bool:
	var shapes := _dangers(w)
	return shapes.any(func(z): return w.in_shape(z, at, p.P.radius + CLEAR_OF))


## Whether a rush along dir for length px would cross no danger.
func _clear_path(w, p, dir: Vector2, length: float) -> bool:
	var n: int = maxi(1, int(length / PROBE))
	for i in range(1, n + 1):
		if _unsafe(w, p, p.pos + dir * length * i / n):
			return false
	return true


## Which card of the offer it takes (from 0): the first by PREFER that is there, else the first one.
func choose(w) -> int:
	for id in PREFER:
		var i: int = w.offer.find(id)
		if i >= 0 and (id != "rest" or w.player.hp < w.player.max_hp):
			return i
	for i in w.offer.size():
		var row: Dictionary = Config.CARDS.get(w.offer[i], {})
		if row.get("kind", "") == "build":
			return i
	return 0


func _nearest(from: Vector2, list: Array):
	var best = null
	var best_d := INF
	for e in list:
		var d: float = from.distance_to(e.pos)
		if d < best_d:
			best = e
			best_d = d
	return best


static func _steer(f: InputFrame, dir: Vector2) -> void:
	f.stick = posmod(roundi(dir.angle() / (TAU / Config.STICK_DIRECTIONS)), Config.STICK_DIRECTIONS)


# --- Between expeditions (the --progress tool and --bot demo runs) ---------------------------------------------

## What the bot does at the inn: merges the spirits it can, melts the gear it has three or more of (keeping the two
## best of a kind), buys every unlock it can (the cheapest first), and puts its best things in its slots.
static func spend(p) -> Array:
	var bought := []
	var merged := true
	while merged:
		merged = false
		for a in p.bag:
			for b in p.bag:
				if p.can_merge(a.id, b.id):
					p.merge(a.id, b.id, a.id)
					merged = true
					break
			if merged:
				break
	for kind in Config.GEAR:
		var pieces: Array = p.bag.filter(func(it): return it.type == "gear" and it.kind == kind)
		pieces.sort_custom(func(x, y): return x.grade > y.grade)
		for it in pieces.slice(KEEP_GEAR):
			p.melt(it.id)
	var more := true
	while more:
		more = false
		var can: Array = Config.UNLOCKS.keys().filter(func(id): return p.can_unlock(id))
		can.sort_custom(func(x, y): return Config.UNLOCKS[x].cost < Config.UNLOCKS[y].cost)
		if not can.is_empty():
			p.unlock(can[0])
			bought.append(can[0])
			more = true
	equip(p)
	_go(p)
	return bought


## Where the bot goes next: the hardest place it can go to (Config.PLACES tier).
static func _go(p) -> void:
	for place in p.places():
		if Config.PLACE_LIST[place].open and Config.PLACES[place].tier > Config.PLACES[p.loadout.place].tier:
			p.loadout.place = place


## Puts the best two spirits (highest level; fire and metal first, the damage ones) and gear pieces (GEAR_ORDER, then
## the highest grade)
## in the two slots, the best in the main attack.
static func equip(p) -> void:
	var spirits: Array = p.bag.filter(func(it): return it.type == "spirit")
	spirits.sort_custom(func(x, y): return x.level > y.level or (x.level == y.level and SPIRIT_ORDER.find(x.kind) < SPIRIT_ORDER.find(y.kind)))
	var taken := []
	for i in 2:
		p.loadout.slots[i].spirit = spirits[i].id if i < spirits.size() else 0
		var order: Array = GEAR_ORDER[p.loadout.character][i]
		var gear: Array = p.bag.filter(func(it): return it.type == "gear" and order.has(it.kind) and not taken.has(it.id))
		gear.sort_custom(func(x, y): return order.find(x.kind) < order.find(y.kind) or (x.kind == y.kind and x.grade > y.grade))
		p.loadout.slots[i].gear = gear[0].id if not gear.is_empty() else 0
		if not gear.is_empty():
			taken.append(gear[0].id)
	var sup_order: Array = GEAR_ORDER[p.loadout.support][0] if GEAR_ORDER.has(p.loadout.support) else []
	var left: Array = p.bag.filter(func(it): return it.type == "gear" and not taken.has(it.id))
	left.sort_custom(func(x, y): return sup_order.find(x.kind) < sup_order.find(y.kind) or (x.kind == y.kind and x.grade > y.grade))
	p.loadout.support_gear = left[0].id if not left.is_empty() else 0


## The object worth going to now, or null (맵 상호작용, kept simple; a melee main only, the 돌탑 for all): the 돌탑 or a 장독 (hurt, or with nothing near)
## when no enemy is near; a place object that answers a blow (Config.OBJECTS) when enough enemies stand within its
## reach (for a 돌장승, any 혼 or 어둑시니). Only ones within OBJECT_NEAR.
static func _object_to_use(w, p):
	if p.skills[0].kind != "melee": # a shooter: the aim turns to an object only with no enemy in reach, so the 돌탑 and 장독 when calm
		for o in w.props:
			if (o.T.react == "shrine" or o.T.react == "break") and o.state == "ready" and o.pos.distance_to(p.pos) <= OBJECT_NEAR and not w.enemies.any(func(e): return not e.dead and e.kind != "hon" and e.pos.distance_to(p.pos) <= JAR_CALM):
				return o
		return null
	var calm: bool = not w.enemies.any(func(e): return not e.dead and e.kind != "hon" and e.pos.distance_to(p.pos) <= JAR_CALM)
	var best = null
	var best_d := INF
	for o in w.props:
		var d: float = o.pos.distance_to(p.pos)
		if o.state != "ready" or d > OBJECT_NEAR or d >= best_d:
			continue
		var worth := false
		match o.T.react:
			"shrine":
				worth = calm
			"break": # a 장독 when hurt, or on the way
				worth = calm and (p.hp < p.max_hp or d <= JAR_ON_WAY)
			"pool": # against 이무기 with water in his main attack: freeze its pools
				worth = p.skills[0].spirit == "water" and w.enemies.any(func(e): return e.kind == "imugi" and not e.dead)
			"lamp":
				worth = not w.marks.is_empty() or w.enemies.any(func(e): return (e.kind == "hon" or e.kind == "eod") and e.pos.distance_to(o.pos) <= o.T.reach)
			_:
				var reach: float = o.T.get("reach", 60.0)
				worth = w.enemies.filter(func(e): return not e.dead and e.pos.distance_to(o.pos) <= reach).size() >= OBJECT_CROWD
		if worth:
			best = o
			best_d = d
	return best


## Where to stand behind something solid from the boss when its rush or chain is about to come (LURE), or null: the
## nearest solid thing within reach, on its far side from the boss. Not while the boss is in that attack already (the
## escape answers that) nor when it is near.
static func _hide_spot(w, p):
	for b in w.enemies:
		if not b.boss or b.dead or not LURE.has(b.kind) or b.state == "attack" or b.cools.get(LURE[b.kind], 0) > LURE_SOON or b.pos.distance_to(p.pos) < 100.0:
			continue
		var best = null
		for o in w.props:
			if o.solid and o.pos.distance_to(p.pos) < 220.0 and (best == null or o.pos.distance_to(p.pos) < best.pos.distance_to(p.pos)):
				best = o
		if best == null:
			return null
		var spot: Vector2 = best.pos + (best.pos - b.pos).normalized() * (best.radius + p.P.radius + 8.0)
		return spot if Config.FIELD.grow(-8.0).has_point(spot) else null
	return null


## The lit 돌장승 to step into, else one ready to strike (melee only), or null.
static func _light(w, p):
	var best = null
	for o in w.props:
		if o.kind == "lamp" and (o.state == "lit" or (o.state == "ready" and p.skills[0].kind == "melee")) and (best == null or o.pos.distance_to(p.pos) < best.pos.distance_to(p.pos)):
			best = o
	return best if best != null and best.state == "lit" else null


## The way toward dir, turned round anything solid within AROUND px ahead (the side nearer the way it wants).
static func _around(w, p, dir: Vector2) -> Vector2:
	if dir == Vector2.ZERO:
		return dir
	var ahead: Vector2 = dir.normalized() * AROUND
	var o = w.solid_hit(p.pos, p.pos + ahead, p.P.radius)
	if o == null:
		return dir
	var side: Vector2 = dir.normalized().orthogonal()
	if side.dot(p.pos - o.pos) < 0.0:
		side = -side
	return (dir.normalized() + side * 1.5).normalized() * dir.length()
