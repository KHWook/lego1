## Scenes that show each rule of the fight doing what it says (R1). Each sets up a small world by hand (no wave unless
## the scene is about the wave), plays it, and says what went wrong; empty when every scene holds.
extends RefCounted

const World := preload("res://src/sim/world.gd")
const Enemy := preload("res://src/sim/enemy.gd")
const InputFrame := preload("res://src/sim/input_frame.gd")
const Config := preload("res://src/sim/config.gd")
const Bot := preload("res://src/bot.gd")

const D := Config.DOKKAEBI
const SW: Dictionary = Config.CHARACTERS.swordsman.main
const RUSH: Dictionary = Config.CHARACTERS.swordsman.skill

## Every scene, in the order they run.
static func scenes() -> Array:
	return [_slash, _slash_once, _held_attack, _walk_out, _aim, _dash, _roll, _telegraph, _rolled_out, _stagger, _commit,
		_flee, _fall, _freeze, _wave, _clear, _bot]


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


## The swordsman at the middle facing face, and dokkaebi at these offsets from him; nothing else comes.
static func _scene(face: Vector2, at: Array) -> World:
	var w := World.new()
	w.plan = [{ "at": INF, "pos": Vector2.ZERO }] # one never due: the segment does not end
	w.player.face = face
	for i in at.size():
		w.enemies.append(Enemy.new(w.player.pos + at[i], i + 1))
	return w


static func _run(w: World, steps: int, f: InputFrame = null) -> void:
	for i in steps:
		w.step(f if f != null else _frame())


## The slash cuts the half circle in front, not behind, and not past its reach.
static func _slash() -> Array:
	var out := []
	var w := _scene(Vector2.RIGHT, [Vector2(30, 0), Vector2(0, 30), Vector2(-30, 0), Vector2(SW.sweeps[0].reach + D.radius + 30, 0)])
	var front = w.enemies[0]
	var side = w.enemies[1]
	var back = w.enemies[2]
	var far = w.enemies[3]
	w.step(_frame([], -1, ["attack"]))
	_run(w, SW.sweeps[0].until + Config.FREEZE.hit * 3) # the cut, and the hit-stops it makes
	if front.hp != D.hp - SW.damage:
		out.append("slash: the dokkaebi in front has %d hp, not %d" % [front.hp, D.hp - SW.damage])
	if side.hp != D.hp - SW.damage:
		out.append("slash: the dokkaebi at his side (the edge of the half circle) was not cut")
	if back.hp != D.hp:
		out.append("slash: the dokkaebi behind him was cut")
	if far.hp != D.hp:
		out.append("slash: a dokkaebi past the slash's reach was cut")
	return out


## One slash cuts each dokkaebi once, however many steps the blade is out; hits come only in the cut's steps.
static func _slash_once() -> Array:
	var out := []
	var w := _scene(Vector2.RIGHT, [Vector2(28, 0)])
	var e = w.enemies[0]
	e.hp = 10
	w.step(_frame([], -1, ["attack"]))
	var first_hit := -1
	for i in SW.steps + 10:
		w.step(_frame())
		if e.hp < 10 and first_hit < 0:
			first_hit = w.player.act_t
	if e.hp != 10 - SW.damage:
		out.append("slash: one swing took %d hp, not %d: each dokkaebi is cut once a swing" % [10 - e.hp, SW.damage])
	if first_hit <= SW.sweeps[0].from or first_hit > SW.sweeps[0].until:
		out.append("slash: it cut at step %d of the swing, outside the cut (%d to %d)" % [first_hit, SW.sweeps[0].from + 1, SW.sweeps[0].until])
	return out


## Holding attack swings again at SW.ready (J held, docs/CONCEPT.md); a press during a swing does not.
static func _held_attack() -> Array:
	var out := []
	var w := _scene(Vector2.RIGHT, [])
	var starts := 0
	for i in SW.ready * 3:
		w.step(_frame(["attack"]))
		starts += w.events.filter(func(ev): return ev.kind == "swing").size()
	if starts != 3:
		out.append("held attack: %d swings in %d steps, not 3 (one every %d)" % [starts, SW.ready * 3, SW.ready])
	var p := _scene(Vector2.RIGHT, [])
	p.step(_frame([], -1, ["attack"]))
	p.step(_frame([], -1, ["attack"]))
	if p.player.act_t != 2:
		out.append("a second press early in a swing started it over")
	return out


## He is rooted through the follow-through; walking after it ends the swing.
static func _walk_out() -> Array:
	var out := []
	var w := _scene(Vector2.RIGHT, [])
	var from: Vector2 = w.player.pos
	w.step(_frame([], -1, ["attack"]))
	_run(w, SW.lock - 2, _frame(["down"]))
	if w.player.pos != from:
		out.append("he walked during the swing's wind-up and cut (before step %d)" % SW.lock)
	_run(w, 4, _frame(["down"]))
	if w.player.action != "" or w.player.pos.y <= from.y:
		out.append("walking after the follow-through did not end the swing")
	return out


## The weak auto-aim: toward the nearest dokkaebi inside the cone, turned no more than the bend; none outside it.
static func _aim() -> Array:
	var out := []
	var w := _scene(Vector2.RIGHT, [Vector2(60, 60)]) # 45 degrees off: inside the cone, past the bend
	var a: Vector2 = w.aim(w.player.pos, Vector2.RIGHT, SW.aim_range)
	if not is_equal_approx(a.angle(), Config.AIM.bend):
		out.append("aim: a dokkaebi 45 degrees off turned the aim %.1f degrees, not the bend's %.1f" % [rad_to_deg(a.angle()), rad_to_deg(Config.AIM.bend)])
	w.enemies[0].pos = w.player.pos + Vector2(80, 10)
	a = w.aim(w.player.pos, Vector2.RIGHT, SW.aim_range)
	if not a.is_equal_approx((w.enemies[0].pos - w.player.pos).normalized()):
		out.append("aim: a dokkaebi a little off was not aimed at straight")
	w.enemies[0].pos = w.player.pos + Vector2(0, 60) # 90 degrees off
	if w.aim(w.player.pos, Vector2.RIGHT, SW.aim_range) != Vector2.RIGHT:
		out.append("aim: a dokkaebi outside the cone pulled the aim")
	w.enemies[0].pos = w.player.pos + Vector2(SW.aim_range + 10, 0)
	if w.aim(w.player.pos, Vector2.UP, SW.aim_range) != Vector2.UP:
		out.append("aim: a dokkaebi out of range pulled the aim")
	return out


## 발도 돌진: crouch, rush (unhurt, cutting what it passes), rise; then it waits for its cooldown.
static func _dash() -> Array:
	var out := []
	var w := _scene(Vector2.RIGHT, [Vector2(40, 0), Vector2(-40, 0)])
	var ahead = w.enemies[0]
	var behind = w.enemies[1]
	var from: Vector2 = w.player.pos
	w.step(_frame([], -1, ["skill"]))
	_run(w, RUSH.windup - 1)
	if w.player.pos != from:
		out.append("dash: he moved while crouching")
	_run(w, 3)
	if w.player.open():
		out.append("dash: he can be hit while rushing")
	_run(w, RUSH.move + RUSH.recover)
	var went: float = w.player.pos.x - from.x
	var want: float = RUSH.speed * Config.STEP * RUSH.move
	if absf(went - want) > 1.0:
		out.append("dash: he went %.1f px, not %.1f" % [went, want])
	if ahead.hp != D.hp - RUSH.damage and not ahead.dead:
		out.append("dash: the dokkaebi in his way has %d hp, not %d" % [ahead.hp, D.hp - RUSH.damage])
	if behind.hp != D.hp:
		out.append("dash: a dokkaebi behind him was cut")
	w.enemies = [] # nothing left to hit him while he waits
	w.step(_frame([], -1, ["skill"]))
	if w.player.action == "skill":
		out.append("dash: it went again before its cooldown")
	_run(w, RUSH.cooldown)
	w.step(_frame([], -1, ["skill"]))
	if w.player.action != "skill":
		out.append("dash: it did not go again after its cooldown")
	return out


## The roll slides the way he steers, unhurt early on, and waits about 1.5 s before the next.
static func _roll() -> Array:
	var out := []
	var w := _scene(Vector2.RIGHT, [])
	var from: Vector2 = w.player.pos
	w.step(_frame([], 16, ["dodge"])) # stick down
	if w.player.open():
		out.append("roll: he can be hit as the roll starts")
	_run(w, Config.ROLL.steps)
	var want: float = Config.ROLL.speed * Config.STEP * (Config.ROLL.slide_until - Config.ROLL.slide_from)
	if absf(w.player.pos.y - from.y - want) > 1.0 or absf(w.player.pos.x - from.x) > 0.01:
		out.append("roll: he slid to %s, not %.1f px down" % [w.player.pos - from, want])
	if not w.player.open():
		out.append("roll: he still cannot be hit after the roll")
	w.step(_frame([], -1, ["dodge"]))
	if w.player.action == "roll":
		out.append("roll: it rolled again before its cooldown")
	_run(w, Config.ROLL.cooldown)
	w.step(_frame([], -1, ["dodge"]))
	if w.player.action != "roll":
		out.append("roll: it did not roll again after %d steps" % Config.ROLL.cooldown)
	if absf(Config.ROLL.cooldown * Config.STEP - 1.5) > 0.01:
		out.append("roll: its cooldown is %.2f s, not about 1.5 (docs/CONCEPT.md)" % (Config.ROLL.cooldown * Config.STEP))
	return out


## A dokkaebi in reach raises its club: the warning is told at once and the club lands 0.4 s later, there.
static func _telegraph() -> Array:
	var out := []
	var w := _scene(Vector2.RIGHT, [Vector2(D.reach - 4, 0)])
	var told := -1
	var landed := -1
	for i in 60:
		w.step(_frame())
		for ev in w.events:
			if ev.kind == "telegraph" and told < 0:
				told = i
			if ev.kind == "smash" and landed < 0:
				landed = i
	if told < 0 or landed < 0:
		return ["telegraph: the dokkaebi in reach did not raise and land its club in a second"]
	var gap := (landed - told) * Config.STEP
	if absf(gap - 0.4) > 0.001:
		out.append("telegraph: the club landed %.3f s after its warning, not 0.4 (docs/CONCEPT.md)" % gap)
	if w.player.hp != Config.PLAYER.hp - D.attacks[0].damage:
		out.append("telegraph: standing in the warning did not hurt him (hp %d)" % w.player.hp)
	return out


## Rolling out of the warning before the club lands: no hit.
static func _rolled_out() -> Array:
	var out := []
	var w := _scene(Vector2.RIGHT, [Vector2(D.reach - 4, 0)])
	while w.enemies[0].state != "attack":
		w.step(_frame())
	w.step(_frame([], 32, ["dodge"])) # stick left, away
	_run(w, 60)
	if w.player.hp != Config.PLAYER.hp:
		out.append("rolling out of the warning still got him hit")
	return out


## A blow before the warning shows breaks off what a dokkaebi was about and pushes it back.
static func _stagger() -> Array:
	var out := []
	var w := _scene(Vector2.RIGHT, [Vector2(SW.sweeps[0].reach + D.radius - 4, 0)]) # in his reach, not yet in its own
	var e = w.enemies[0]
	var from: Vector2 = e.pos
	w.step(_frame([], -1, ["attack"]))
	_run(w, SW.sweeps[0].until + Config.FREEZE.hit)
	if e.stagger == 0 and e.pos.x <= from.x:
		out.append("stagger: a cut before its warning did not stagger the dokkaebi or push it back")
	return out


## Once the warning shows, the attack goes through: a cut does not break it, and the blow lands
## (docs/CONCEPT.md, 자는 동안 정한 것).
static func _commit() -> Array:
	var out := []
	var w := _scene(Vector2.RIGHT, [Vector2(D.reach - 4, 0)])
	var e = w.enemies[0]
	e.hp = 10.0
	while e.state != "attack":
		w.step(_frame())
	var mark: Vector2 = e.warns[0].pos
	w.step(_frame([], -1, ["attack"]))
	_run(w, SW.sweeps[0].until + Config.FREEZE.hit)
	if e.hp >= 10.0:
		out.append("commit: the cut did not land")
	if e.state != "attack" or e.stagger > 0 or e.warns[0].pos != mark:
		out.append("commit: a cut after the warning broke or moved the dokkaebi's swing")
	_run(w, D.attacks[0].steps)
	if w.player.hp != Config.PLAYER.hp - D.attacks[0].damage:
		out.append("commit: the swing it was cut in did not land (hp %d)" % w.player.hp)
	return out


## Low on hp it runs, then comes back.
static func _flee() -> Array:
	var out := []
	var w := _scene(Vector2.RIGHT, [Vector2(28, 0)])
	var e = w.enemies[0]
	e.cool = 1 << 20 # it does not swing: the scene is about running
	e.hp = D.flee_at + SW.damage
	w.step(_frame([], -1, ["attack"]))
	_run(w, SW.steps)
	if e.state != "flee":
		return ["flee: at %.1f hp it did not run" % e.hp]
	var d0: float = e.pos.distance_to(w.player.pos)
	_run(w, 60)
	if e.pos.distance_to(w.player.pos) <= d0:
		out.append("flee: running, it did not get farther away")
	_run(w, D.flee)
	if e.state == "flee":
		out.append("flee: it never came back")
	return out


## Out of hp he falls, and the segment ends there.
static func _fall() -> Array:
	var out := []
	var w := _scene(Vector2.RIGHT, [])
	w.player.hp = 1
	w.player.hurt(w.player.pos + Vector2.RIGHT)
	w.step(_frame())
	if w.phase != "dead" or not w.player.dead():
		out.append("fall: at 0 hp the segment did not end (phase %s)" % w.phase)
	if w.events.filter(func(ev): return ev.kind == "fell").size() != 1:
		out.append("fall: the fall was not told")
	var at: Vector2 = w.player.pos
	_run(w, 30, _frame(["right"], -1, ["attack"]))
	if w.player.pos != at:
		out.append("fall: he moved after falling")
	return out


## Hit-stop: a blow freezes the world for Config.FREEZE.hit steps; a press made then is kept for the step after.
static func _freeze() -> Array:
	var out := []
	var w := _scene(Vector2.RIGHT, [Vector2(28, 0)])
	w.enemies[0].hp = 10
	w.step(_frame([], -1, ["attack"]))
	while w.freeze == 0:
		w.step(_frame())
	if w.freeze != Config.FREEZE.hit:
		out.append("freeze: a blow froze %d steps, not %d" % [w.freeze, Config.FREEZE.hit])
	var t: float = w.time
	w.step(_frame([], -1, ["dodge"]))
	if w.time != t:
		out.append("freeze: time went on during hit-stop")
	_run(w, Config.FREEZE.hit - 1)
	if w.player.roll_cool != 0:
		out.append("freeze: something happened during hit-stop")
	w.step(_frame())
	if w.player.action != "roll":
		out.append("freeze: the dodge pressed during hit-stop was lost")
	return out


## The wave: the seed decides when, where and what comes; never more than the segment's alive at once (the elite
## besides); none after its length; one elite, at Config.WAVE.elite_at of the wave.
static func _wave() -> Array:
	var out := []
	var seg: Dictionary = Config.SEGMENTS[0]
	var a := World.new(3)
	var b := World.new(3)
	var c := World.new(4)
	if JSON.stringify(a.plan) != JSON.stringify(b.plan):
		out.append("wave: the same seed planned different waves")
	if JSON.stringify(a.plan) == JSON.stringify(c.plan):
		out.append("wave: two seeds planned the same wave")
	var elites: Array = a.plan.filter(func(p): return p.elite)
	if elites.size() != 1 or not is_equal_approx(elites[0].at, seg.length * Config.WAVE.elite_at):
		out.append("wave: the segment did not plan one elite at %.0f%% of its wave" % (Config.WAVE.elite_at * 100.0))
	for p in a.plan:
		if p.at >= seg.length or not Config.FIELD.has_point(p.pos):
			out.append("wave: an enemy is due at %.1f s at %s, past the wave's end or off the field" % [p.at, p.pos])
			break
	var most := 0
	var f := _frame()
	a.player.invuln = 1 << 30 # he stands still and cannot fall: the field fills up
	a.cards_on = false
	for i in roundi(seg.length / Config.STEP):
		a.step(f)
		most = maxi(most, a.enemies.filter(func(e): return not e.elite).size())
	if most != seg.alive + a.tier().alive: # the segment's number, and its place's tier's more
		out.append("wave: at most %d enemies were on the field, not %d" % [most, seg.alive + a.tier().alive])
	return out


## A segment is over once its wave has all come and is all down: the card offer, then the next segment.
static func _clear() -> Array:
	var out := []
	var w := _scene(Vector2.RIGHT, [Vector2(28, 0)])
	w.enemies[0].hp = 1
	w.plan = [{ "at": 1.0, "pos": Vector2(900, 300), "kind": "dokkaebi", "elite": false }]
	w.step(_frame([], -1, ["attack"]))
	_run(w, SW.steps)
	if w.phase != "fight":
		out.append("clear: the segment ended with an enemy still to come")
	w.enemies = []
	w.plan = []
	w.step(_frame())
	if w.phase != "pick" or w.offer_why != "segment" or w.offer.size() != Config.PICKS.offer:
		out.append("clear: the segment's end did not put %d cards on the table (phase %s)" % [Config.PICKS.offer, w.phase])
	w.step(_frame([], -1, ["pick_1"]))
	if w.phase != "fight" or w.segment != 1:
		out.append("clear: taking a card did not begin the next segment")
	return out


## The bot plays a whole expedition to its end, never changes the world, and plays it the same both times.
static func _bot() -> Array:
	var out := []
	var ends := []
	for r in 2:
		var w := World.new(2)
		var bot := Bot.new()
		for i in 60 * 60 * 20:
			var before: Vector2 = w.player.pos
			var f := bot.frame(w)
			if w.player.pos != before:
				return ["bot: reading the world changed it"]
			w.step(f)
			if w.phase == "won" or w.phase == "dead":
				break
		ends.append([w.phase, w.steps, w.player.hp, w.kills, w.taken.size()])
	if ends[0] != ends[1]:
		out.append("bot: two runs of seed 2 ended differently: %s" % [ends])
	if ends[0][0] != "won" and ends[0][0] != "dead":
		out.append("bot: on seed 2 the expedition did not end (%s)" % [ends[0]])
	return out
