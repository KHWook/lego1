## The simulation: one segment of an expedition. Pure data (S1): no nodes, no engine input, no clock.
## Same seed + same inputs = same game, step for step (tools/replay_test.gd holds us to it).
##
## phase: "fight", then "clear" (the wave is over and every enemy that came is down) or "dead" (he fell).
## Time goes on in both endings, so the motions finish; nothing else happens. Cards come in stage 3.
## The wave (Config.WAVE) is drawn from the seed when the world is made: plan holds { at, pos, kind } for each enemy.
## freeze is hit-stop (Config.FREEZE): while it counts down, a step only keeps the presses for the step after.
## What his skills leave in the field: shots in flight, rains about to land, seals and thorn patches on the ground.
## Every blow goes through strike(): the gear option, the spirit's damage and effect, hardness.
##
## events is how the world tells whoever shows it what happened in the last step. The rules only add to it and
## never read it (E1). Kinds: "swing" and "roll" { pos, dir } when he starts one, "dash" { pos, dir } when a rush sets
## off, "shot" { pos, dir } when a shot flies; "hit" { pos, dir, what, element } for a blow that lands on an enemy and
## "kill" { pos, dir, element } for one that kills; "burst" { pos, radius, element } where something bursts,
## "rain" { pos, radius } where a rain lands, "seal" { pos } where a seal is laid, "chain" { from, to } for a metal
## chain, "freeze" { pos } and "thaw" { pos }; "telegraph" { pos, radius, steps } when an enemy raises its weapon (it
## lands there after steps), "smash" { pos, radius } when it lands; "hurt" { pos, dir } when he is hit, "healed"
## { pos, amount }; "spawn" { pos } when an enemy comes; "fell" { pos } when he falls and "clear" {} at the end.
extends RefCounted

const Config := preload("res://src/sim/config.gd")
const SimRng := preload("res://src/sim/rng.gd")
const Player := preload("res://src/sim/player.gd")
const Enemy := preload("res://src/sim/enemy.gd")
const Build := preload("res://src/sim/build.gd")
const InputFrame := preload("res://src/sim/input_frame.gd")
const W := Config.WAVE

var seed_value: int
var build: Dictionary
var rng
var phase := "fight"
var time := 0.0 # seconds into the segment; stands still during hit-stop
var steps := 0 # every step, frozen ones too
var ticks := 0 # steps that ran (not frozen): what rains and seals count by
var schedule: Array = [] # [{ "at": time, "fn": Callable }]: things that happen later (D3)
var player
var enemies: Array = []
var plan: Array = [] # enemies still to come: { at, pos, kind }, soonest first
var came := 0 # how many have come
var kills := 0
var dealt := 0.0 # all the damage his skills have done (the variety tool reads it)
var forest_kills := 0 # kills toward the next heal of the trait 숲기운
var freeze := 0
var kept := {} # presses made during hit-stop, for the next step that runs
var shots: Array = [] # { pos, dir, speed, left, radius, spec, hit (enemies it went through) }
var rains: Array = [] # { pos, radius, at (ticks), spec }
var zones: Array = [] # seals and thorn patches: { pos, shape, radius, length, width, dir, left, tick, next, damage, spec, what }
var events: Array = [] # what happened in the last step; see the top of this file


func _init(seed_value_: int = 1, build_: Dictionary = {}) -> void:
	seed_value = seed_value_
	build = build_ if not build_.is_empty() else Build.basic()
	reset()


func reset() -> void:
	rng = SimRng.new(seed_value)
	phase = "fight"
	time = 0.0
	steps = 0
	ticks = 0
	schedule = []
	events = []
	enemies = []
	shots = []
	rains = []
	zones = []
	came = 0
	kills = 0
	dealt = 0.0
	forest_kills = 0
	freeze = 0
	kept = {}
	player = Player.new(build, Config.PLAYER)
	plan = wave_plan()


## The wave this seed brings: when and where each dokkaebi comes (Config.WAVE).
func wave_plan() -> Array:
	var out := []
	var at: float = W.first
	while at < W.length:
		out.append({ "at": at, "pos": _edge_point(), "kind": "dokkaebi" })
		var gap: float = lerpf(W.gap_start, W.gap_end, at / W.length)
		at += gap * rng.range_f(1.0 - W.jitter, 1.0 + W.jitter)
	return out


## A point just inside one of the field's four edges, drawn from the rng.
func _edge_point() -> Vector2:
	var f := Config.FIELD.grow(-W.edge)
	var along: float = rng.next()
	match rng.index(4):
		0:
			return Vector2(lerpf(f.position.x, f.end.x, along), f.position.y)
		1:
			return Vector2(lerpf(f.position.x, f.end.x, along), f.end.y)
		2:
			return Vector2(f.position.x, lerpf(f.position.y, f.end.y, along))
	return Vector2(f.end.x, lerpf(f.position.y, f.end.y, along))


## Run fn after delay seconds. Never use engine timers in the simulation.
func later(delay: float, fn: Callable) -> void:
	schedule.append({ "at": time + delay, "fn": fn })


func tell(kind: String, what: Dictionary) -> void:
	what["kind"] = kind
	events.append(what)


func step(inp) -> void:
	steps += 1
	events = []
	if freeze > 0:
		freeze -= 1
		kept.merge(inp.pressed)
		return
	if not kept.is_empty():
		var f := InputFrame.new()
		f.held = inp.held
		f.stick = inp.stick
		f.pressed = kept
		f.pressed.merge(inp.pressed)
		kept = {}
		inp = f
	ticks += 1
	time += Config.STEP
	if not schedule.is_empty():
		var due := schedule.filter(func(s): return s.at <= time)
		schedule = schedule.filter(func(s): return s.at > time)
		for s in due:
			s.fn.call()
	if phase != "fight":
		if player.dead():
			player.act_t += 1
		return
	_spawn()
	player.step(self, inp)
	_shots()
	_rains()
	_zones()
	for e in enemies:
		if not e.dead:
			e.step(self)
	enemies = enemies.filter(func(e): return not e.dead)
	if player.dead():
		phase = "dead"
		tell("fell", { "pos": player.pos })
	elif plan.is_empty() and enemies.is_empty():
		phase = "clear"
		tell("clear", {})


func _spawn() -> void:
	while not plan.is_empty() and plan[0].at <= time and enemies.size() < W.alive_most:
		var p: Dictionary = plan.pop_front()
		came += 1
		enemies.append(Enemy.new(p.pos, came, p.get("kind", "dokkaebi")))
		tell("spawn", { "pos": p.pos })


## Where a skill from from facing face goes (docs/CONCEPT.md, 조작): toward the nearest enemy within range_px and
## Config.AIM.cone of the facing, turned at most Config.AIM.bend from it; the facing itself when there is none.
func aim(from: Vector2, face: Vector2, range_px: float) -> Vector2:
	var best = null
	var best_d := INF
	for e in enemies:
		var to: Vector2 = e.pos - from
		var d := to.length()
		if d < best_d and d <= range_px and d > 0.0 and absf(face.angle_to(to)) <= Config.AIM.cone:
			best = e
			best_d = d
	if best == null:
		return face
	var turn := clampf(face.angle_to(best.pos - from), -Config.AIM.bend, Config.AIM.bend)
	return face.rotated(turn)


## Whether an enemy's body (radius r at at) is inside the cut of a sweep reaching reach px either side of dir.
static func in_arc(from: Vector2, dir: Vector2, reach: float, half_arc: float, at: Vector2, r: float) -> bool:
	var to: Vector2 = at - from
	var d := to.length()
	if d > reach + r:
		return false
	if d <= r:
		return true
	return absf(dir.angle_to(to)) <= half_arc + asin(minf(1.0, r / d))


## Sweep i of a melee skill cuts, this step: every enemy in it that it has not hit yet.
func sweep(p, s: Dictionary, i: int) -> void:
	var sw: Dictionary = s.sweeps[i]
	var dir: Vector2 = p.aim.rotated(sw.angle)
	if not p.struck.has(i):
		p.struck[i] = []
	for e in enemies:
		if not e.dead and not p.struck[i].has(e) and in_arc(p.pos, dir, sw.reach, sw.half_arc, e.pos, e.T.radius):
			p.struck[i].append(e)
			strike(e, s.damage * sw.share, s, p.pos, s.push, "slash")


## Dash i of a rush cuts, this step: every enemy within its radius that it has not hit yet.
func rush(p, s: Dictionary, i: int) -> void:
	if not p.struck.has(i):
		p.struck[i] = []
	for e in enemies:
		if not e.dead and not p.struck[i].has(e) and e.pos.distance_to(p.pos) <= s.radius + e.T.radius:
			p.struck[i].append(e)
			strike(e, s.damage, s, p.pos - p.aim * s.radius, s.push, "dash")


## A circle cut: every enemy within radius of at, for damage, except those in spared.
func burst(at: Vector2, radius: float, damage: float, s: Dictionary, what: String, spared: Array = []) -> void:
	tell("burst", { "pos": at, "radius": radius, "element": s.get("spirit", "") })
	for e in enemies.duplicate():
		if not e.dead and not spared.has(e) and e.pos.distance_to(at) <= radius + e.T.radius:
			strike(e, damage, s, at, s.push, what)


## A shot skill fires: count shots, spread apart, along his aim.
func fire(p, s: Dictionary) -> void:
	for i in s.count:
		var dir: Vector2 = p.aim.rotated((i - (s.count - 1) / 2.0) * s.spread)
		shots.append({ "pos": p.pos + Vector2(0.0, -12.0), "dir": dir, "speed": s.speed, "left": s.range,
			"radius": s.radius, "spec": s, "hit": [], "done": false })
		tell("shot", { "pos": p.pos, "dir": dir })


func _shots() -> void:
	for sh in shots:
		var s: Dictionary = sh.spec
		var go: float = minf(sh.speed * Config.STEP, sh.left)
		sh.pos += sh.dir * go
		sh.left -= go
		var ground: Vector2 = sh.pos + Vector2(0.0, 12.0) # where on the ground it flies over
		for e in enemies.duplicate():
			if e.dead or sh.hit.has(e) or e.pos.distance_to(ground) > sh.radius + e.T.radius:
				continue
			sh.hit.append(e)
			strike(e, s.damage, s, ground - sh.dir * 8.0, s.push, "shot")
			if not s.pierce:
				if s.burst > 0.0:
					burst(ground, s.burst, s.burst_damage, s, "burst", [e])
				sh.done = true
				break
		if not sh.done and (sh.left <= 0.0 or not Config.FIELD.grow(16.0).has_point(ground)):
			sh.done = true
			if s.pierce and s.end_burst > 0.0:
				burst(ground, s.end_burst, s.end_damage, s, "burst")
			elif not s.pierce and s.burst > 0.0:
				burst(ground, s.burst, s.burst_damage, s, "burst")
	shots = shots.filter(func(sh): return not sh.done)


## The points a rain or a seal falls on: the nearest enemies within reach, as many as count (a seal's three are a
## triangle round the nearest); short of enemies, ahead of him along the aim.
func _targets(p, s: Dictionary) -> Array:
	var near: Array = enemies.filter(func(e): return e.pos.distance_to(p.pos) <= s.reach)
	near.sort_custom(func(a, b): return a.pos.distance_to(p.pos) < b.pos.distance_to(p.pos))
	var centre: Vector2 = near[0].pos if not near.is_empty() else p.pos + p.aim * s.ahead
	if s.count == 1:
		return [centre]
	if s.kind == "seal":
		var out := []
		for i in s.count:
			out.append(centre + Vector2.from_angle(p.aim.angle() + TAU * i / s.count) * s.radius * 1.2)
		return out
	var pts := []
	for i in s.count:
		pts.append(near[i].pos if i < near.size() else centre + p.aim.rotated(TAU * i / s.count) * s.radius * 1.5)
	return pts


## A rain skill looses: marks where it will land, delay steps from now.
func rain(p, s: Dictionary) -> void:
	for at in _targets(p, s):
		rains.append({ "pos": at, "radius": s.radius, "at": ticks + s.delay, "spec": s })


func _rains() -> void:
	for r in rains:
		if ticks >= r.at:
			var s: Dictionary = r.spec
			tell("rain", { "pos": r.pos, "radius": r.radius })
			for e in enemies.duplicate():
				if not e.dead and e.pos.distance_to(r.pos) <= r.radius + e.T.radius:
					strike(e, s.damage, s, r.pos, s.push, "rain")
			if s.thorns > 0:
				zones.append({ "pos": r.pos, "shape": "circle", "radius": r.radius, "length": 0.0, "width": 0.0,
					"dir": Vector2.RIGHT, "left": s.thorns, "tick": s.tick, "next": s.tick, "damage": s.thorn_damage,
					"spec": s, "what": "thorns" })
	rains = rains.filter(func(r): return ticks < r.at)


## A seal skill lays its seals.
func seal(p, s: Dictionary) -> void:
	var pts: Array = [p.pos] if s.shape == "band" else _targets(p, s)
	for at in pts:
		zones.append({ "pos": at, "shape": s.shape, "radius": s.radius, "length": s.length, "width": s.width,
			"dir": p.aim, "left": s.duration, "tick": s.tick, "next": 1, "damage": s.damage, "spec": s, "what": "seal" })
		tell("seal", { "pos": at })


## Whether an enemy's feet (radius r at at) are in a zone.
static func in_zone(z: Dictionary, at: Vector2, r: float) -> bool:
	if z.shape == "band":
		var local: Vector2 = (at - z.pos).rotated(-z.dir.angle())
		return local.x >= -r and local.x <= z.length + r and absf(local.y) <= z.width / 2.0 + r
	return at.distance_to(z.pos) <= z.radius + r


func _zones() -> void:
	for z in zones:
		z.left -= 1
		z.next -= 1
		if z.next <= 0:
			z.next = z.tick
			for e in enemies.duplicate():
				if not e.dead and in_zone(z, e.pos, e.T.radius):
					strike(e, z.damage, z.spec, z.pos, 0.0, z.what, false)
	zones = zones.filter(func(z): return z.left > 0)


## A blow lands on e: amount, from a skill s, from from_pos, pushing push px/s. The gear option and the spirit's
## damage, 상극, hardness (pierce ignores it), then the spirit's effect and what a kill brings. stops: whether it makes
## hit-stop and staggers (damage over time does neither). chained: a metal chain's blow, which chains no further.
func strike(e, amount: float, s: Dictionary, from_pos: Vector2, push: float, what: String, stops := true, chained := false) -> void:
	if e.dead:
		return
	var d: float = amount * (1.0 + s.get("sharp", 0.0))
	if s.get("finish", 0.0) > 0.0 and e.hp <= e.max_hp * Config.OPTIONS.finish.below:
		d *= 1.0 + s.finish
	if s.get("crit", 0.0) > 0.0 and rng.chance(s.crit):
		d *= Config.OPTIONS.vital.crit
	var spirit: String = s.get("spirit", "")
	if spirit != "" and s.trait == "hunter" and Config.BEATS.get(Config.SPIRITS[spirit].element, "") == e.T.element:
		d *= Config.TRAITS.hunter.damage
	if not s.get("pierce", false):
		d *= e.T.hard
	if spirit == "wood" and s.trait != "root":
		push += Config.SPIRITS.wood.push * s.strength
	var dir: Vector2 = (e.pos - from_pos).normalized()
	dealt += minf(d, maxf(e.hp, 0.0)) if not e.dummy else d
	var killed: bool = e.hurt(d, from_pos, push, stops)
	if spirit != "" and not killed:
		_affect(e, s)
	if spirit == "metal" and not chained:
		_chain(e, d, s)
	if spirit == "wood":
		player.haste = Config.SPIRITS.wood.haste * s.strength
		player.haste_left = Config.SPIRITS.wood.haste_time
	if killed:
		_killed(e, dir, s)
		if stops:
			freeze = maxi(freeze, Config.FREEZE.kill)
	else:
		tell("hit", { "pos": e.pos, "dir": dir, "what": what, "element": spirit })
		if stops:
			freeze = maxi(freeze, Config.FREEZE.hit)


## The spirit's effect on an enemy a blow from s landed on.
func _affect(e, s: Dictionary) -> void:
	var sp: Dictionary = Config.SPIRITS[s.spirit]
	var lasting: float = Config.TRAITS.lasting.time if s.trait == "lasting" else 1.0
	e.spreads = e.spreads or s.trait == "spread"
	e.effect_spec = s
	match s.spirit:
		"fire":
			var most: int = sp.stacks + (Config.TRAITS.charcoal.stacks if s.trait == "charcoal" else 0)
			e.burn_stacks = mini(most, e.burn_stacks + 1)
			e.burn_dps = maxf(e.burn_dps, sp.dps * s.strength)
			e.burn_left = roundi(sp.time * lasting)
			e.embers = e.embers or s.trait == "ember"
		"water":
			var was_slow: bool = e.slow_left > 0
			var deep: float = Config.TRAITS.deep.slow if s.trait == "deep" else 1.0
			e.slow = minf(sp.slow_most, maxf(e.slow, sp.slow * s.strength * deep))
			e.slow_left = roundi(sp.time * lasting)
			e.frostbreak = e.frostbreak or s.trait == "frostbreak"
			if was_slow and e.frozen == 0:
				e.wet += 1
				if e.wet >= sp.freeze_hits - 1: # the blow that slowed it was the first
					e.frozen = roundi(sp.freeze * lasting)
					e.wet = 0
					e.state = "walk" if e.state == "attack" else e.state
					tell("freeze", { "pos": e.pos })
		"wood":
			if s.trait == "root":
				e.root = roundi(Config.TRAITS.root.root * lasting)


## A metal chain: share of the blow jumps to the nearest other enemy within range, jumps times.
func _chain(from_e, amount: float, s: Dictionary) -> void:
	var sp: Dictionary = Config.SPIRITS.metal
	var jumps: int = sp.jumps + (Config.TRAITS.clang.jumps if s.trait == "clang" else 0)
	var at = from_e
	var done := [from_e]
	for j in jumps:
		var next = _nearest(at.pos, sp.range, done)
		if next == null:
			return
		tell("chain", { "from": at.pos, "to": next.pos })
		if s.trait == "magnet":
			next.pos += (at.pos - next.pos).normalized() * minf(Config.TRAITS.magnet.pull, next.pos.distance_to(at.pos))
		done.append(next)
		strike(next, amount * sp.share * s.strength, s, at.pos, 0.0, "chain", false, true)
		at = next


func _nearest(from: Vector2, within: float, skip: Array):
	var best = null
	var best_d := within
	for e in enemies:
		if e.dead or skip.has(e):
			continue
		var d: float = e.pos.distance_to(from)
		if d <= best_d:
			best = e
			best_d = d
	return best


## An enemy fell to a blow or to its burn: told, counted, and what the kill brings (vigor, 숲기운, 불씨터짐, 번짐).
func _killed(e, dir: Vector2, s: Dictionary) -> void:
	kills += 1
	tell("kill", { "pos": e.pos, "dir": dir, "element": s.get("spirit", "") })
	var heal: int = player.skills[0].vigor + player.skills[1].vigor
	if s.get("spirit", "") == "wood" and s.trait == "forest":
		forest_kills += 1
		if forest_kills >= Config.TRAITS.forest.kills:
			forest_kills = 0
			heal += 1
	if heal > 0 and player.hp < player.P.hp:
		player.heal(heal)
		tell("healed", { "pos": player.pos, "amount": heal })
	if e.embers and e.burning():
		burst(e.pos, Config.TRAITS.ember.radius, Config.TRAITS.ember.damage, { "push": 0.0 }, "ember", [e])
	if e.spreads and e.effect_spec != null:
		var next = _nearest(e.pos, Config.TRAITS.spread.range, [e])
		if next != null:
			next.burn_stacks = maxi(next.burn_stacks, e.burn_stacks)
			next.burn_dps = maxf(next.burn_dps, e.burn_dps)
			next.burn_left = maxi(next.burn_left, e.burn_left)
			next.slow = maxf(next.slow, e.slow)
			next.slow_left = maxi(next.slow_left, e.slow_left)
			next.spreads = true
			next.effect_spec = e.effect_spec


## A burn's damage for this step (Enemy._effects): no hit-stop, no stagger.
func burn(e, amount: float) -> void:
	if e.dead:
		return
	dealt += amount if e.dummy else minf(amount, maxf(e.hp, 0.0))
	if e.hurt(amount, e.pos, 0.0, false):
		_killed(e, Vector2.UP, e.effect_spec if e.effect_spec != null else {})


## A frozen enemy thaws: with 서리깨짐 it slows those round it.
func thaw(e) -> void:
	tell("thaw", { "pos": e.pos })
	if not e.frostbreak:
		return
	for o in enemies:
		if o != e and not o.dead and o.pos.distance_to(e.pos) <= Config.TRAITS.frostbreak.radius:
			o.slow = maxf(o.slow, e.slow)
			o.slow_left = maxi(o.slow_left, Config.SPIRITS.water.time)


## An enemy's blow lands on its mark.
func smash(e) -> void:
	tell("smash", { "pos": e.mark, "radius": e.T.smash_radius })
	if player.pos.distance_to(e.mark) <= e.T.smash_radius + player.P.radius and player.hurt(e.pos):
		tell("hurt", { "pos": player.pos, "dir": (player.pos - e.pos).normalized() })
		freeze = maxi(freeze, Config.FREEZE.hurt)


## How fast e is pushed off the enemies standing too close to it, px/s.
func apart(e) -> Vector2:
	var push := Vector2.ZERO
	for o in enemies:
		if o == e or o.dead:
			continue
		var d: Vector2 = e.pos - o.pos
		var gap: float = e.T.apart - d.length()
		if gap > 0.0:
			push += (d.normalized() if d != Vector2.ZERO else Vector2.RIGHT.rotated(e.id)) * gap * e.T.apart_push
	return push
