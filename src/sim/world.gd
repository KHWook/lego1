## The simulation: one segment of an expedition. Pure data (S1): no nodes, no engine input, no clock.
## Same seed + same inputs = same game, step for step (tools/replay_test.gd holds us to it).
##
## phase: "fight", then "clear" (the wave is over and every dokkaebi that came is down) or "dead" (the swordsman fell).
## Time goes on in both endings, so the motions finish; nothing else happens. Cards come in stage 3.
## The wave (Config.WAVE) is drawn from the seed when the world is made: plan holds { at, pos } for each dokkaebi.
## freeze is hit-stop (Config.FREEZE): while it counts down, a step only keeps the presses for the step after.
##
## events is how the world tells whoever shows it what happened in the last step. The rules only add to it and
## never read it (E1). Kinds: "swing" and "roll" { pos, dir } when the swordsman starts one, "dash" { pos, dir } when
## his rush sets off; "hit" { pos, dir, what } for a blow that lands on a dokkaebi (what: "slash" or "dash") and
## "kill" { pos, dir } for one that kills; "telegraph" { pos, radius, steps } when a dokkaebi raises its club (the club
## lands there after steps), "smash" { pos, radius } when it lands; "hurt" { pos, dir } when the swordsman is hit;
## "spawn" { pos } when a dokkaebi comes; "fell" { pos } when he falls and "clear" {} when the wave is over.
extends RefCounted

const Config := preload("res://src/sim/config.gd")
const SimRng := preload("res://src/sim/rng.gd")
const Player := preload("res://src/sim/player.gd")
const Enemy := preload("res://src/sim/enemy.gd")
const InputFrame := preload("res://src/sim/input_frame.gd")
const W := Config.WAVE

var seed_value: int
var rng
var phase := "fight"
var time := 0.0 # seconds into the segment; stands still during hit-stop
var steps := 0 # every step, frozen ones too
var schedule: Array = [] # [{ "at": time, "fn": Callable }]: things that happen later (D3)
var player
var enemies: Array = []
var plan: Array = [] # dokkaebi still to come: { at, pos }, soonest first
var came := 0 # how many have come
var kills := 0
var freeze := 0
var kept := {} # presses made during hit-stop, for the next step that runs
var events: Array = [] # what happened in the last step; see the top of this file


func _init(seed_value_: int = 1) -> void:
	seed_value = seed_value_
	reset()


func reset() -> void:
	rng = SimRng.new(seed_value)
	phase = "fight"
	time = 0.0
	steps = 0
	schedule = []
	events = []
	enemies = []
	came = 0
	kills = 0
	freeze = 0
	kept = {}
	player = Player.new(Config.PLAYER)
	plan = wave_plan()


## The wave this seed brings: when and where each dokkaebi comes (Config.WAVE).
func wave_plan() -> Array:
	var out := []
	var at: float = W.first
	while at < W.length:
		out.append({ "at": at, "pos": _edge_point() })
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
		enemies.append(Enemy.new(p.pos, came))
		tell("spawn", { "pos": p.pos })


## Where an attack from from facing face goes (docs/CONCEPT.md, 조작): toward the nearest enemy within range_px and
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


## Whether an enemy's body (radius r at at) is inside the swordsman's slash toward p.aim.
func in_slash(p, at: Vector2, r: float) -> bool:
	var to: Vector2 = at - p.pos
	var d := to.length()
	if d > Config.SLASH.reach + r:
		return false
	if d <= r:
		return true
	return absf(p.aim.angle_to(to)) <= Config.SLASH.half_arc + asin(minf(1.0, r / d))


## The slash cuts, this step: every enemy in it that it has not hit yet.
func slash(p) -> void:
	for e in enemies:
		if not e.dead and not p.struck.has(e) and in_slash(p, e.pos, Config.DOKKAEBI.radius):
			p.struck.append(e)
			_blow(e, Config.SLASH.damage, p.pos, Config.SLASH.push, "slash")


## The rush cuts, this step: every enemy within Config.DASH.radius of him that it has not hit yet.
func rush(p) -> void:
	for e in enemies:
		if not e.dead and not p.struck.has(e) and e.pos.distance_to(p.pos) <= Config.DASH.radius + Config.DOKKAEBI.radius:
			p.struck.append(e)
			_blow(e, Config.DASH.damage, p.pos - p.aim * Config.DASH.radius, Config.DASH.push, "dash")


func _blow(e, damage: int, from: Vector2, push: float, what: String) -> void:
	var dir: Vector2 = (e.pos - from).normalized()
	if e.hurt(damage, from, push):
		kills += 1
		tell("kill", { "pos": e.pos, "dir": dir })
		freeze = maxi(freeze, Config.FREEZE.kill)
	else:
		tell("hit", { "pos": e.pos, "dir": dir, "what": what })
		freeze = maxi(freeze, Config.FREEZE.hit)


## A dokkaebi's club lands on its mark.
func smash(e) -> void:
	tell("smash", { "pos": e.mark, "radius": Config.DOKKAEBI.smash_radius })
	if player.pos.distance_to(e.mark) <= Config.DOKKAEBI.smash_radius + player.P.radius and player.hurt(e.pos):
		tell("hurt", { "pos": player.pos, "dir": (player.pos - e.pos).normalized() })
		freeze = maxi(freeze, Config.FREEZE.hurt)


## How fast e is pushed off the dokkaebi standing too close to it (Config.DOKKAEBI.apart), px/s.
func apart(e) -> Vector2:
	var push := Vector2.ZERO
	for o in enemies:
		if o == e or o.dead:
			continue
		var d: Vector2 = e.pos - o.pos
		var gap: float = Config.DOKKAEBI.apart - d.length()
		if gap > 0.0:
			push += (d.normalized() if d != Vector2.ZERO else Vector2.RIGHT.rotated(e.id)) * gap * Config.DOKKAEBI.apart_push
	return push
