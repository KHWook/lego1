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
const HOME := Vector2(480.0, 300.0)
const HOME_NEAR := 40.0


func frame(w) -> InputFrame:
	var f := InputFrame.new()
	if w.phase != "fight":
		return f
	var p = w.player
	var main: Dictionary = p.skills[0]
	var sk: Dictionary = p.skills[1]
	var threat = _threat(w, p)
	if threat != null:
		var away: Vector2 = p.pos - threat
		_steer(f, away if away != Vector2.ZERO else Vector2.RIGHT)
		if p.roll_cool == 0:
			f.pressed["dodge"] = true
		return f
	var near: Array = w.enemies.filter(func(e): return e.pos.distance_to(p.pos) <= CROWD_NEAR)
	if near.size() >= CROWD and p.roll_cool == 0:
		var middle := Vector2.ZERO
		for e in near:
			middle += e.pos
		_steer(f, p.pos - middle / near.size())
		f.pressed["dodge"] = true
		return f
	var foe = _nearest(p.pos, w.enemies)
	if foe == null:
		if p.pos.distance_to(HOME) > HOME_NEAR:
			_steer(f, HOME - p.pos)
		return f
	var to: Vector2 = foe.pos - p.pos
	var d := to.length()
	if p.skill_cool == 0 and p.action == "" and _skill_now(sk, d):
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
	if d <= reach * IN_REACH + foe.T.radius:
		if absf(p.face.angle_to(to)) > TURN and p.action == "":
			_steer(f, to) # one step toward it turns the facing
		else:
			f.held["attack"] = true
		return f
	if p.action != "attack" or p.act_t > main.lock:
		_steer(f, to)
	return f


func _skill_now(sk: Dictionary, d: float) -> bool:
	if sk.kind == "rush":
		var length: float = Skill.reach_of(sk)
		return d >= length * RUSH_FROM and d <= length + sk.radius
	return d <= sk.reach * SKILL_NEAR


## The middle of a warning it stands in, or null.
func _threat(w, p):
	for e in w.enemies:
		if e.state == "attack" and e.t < e.T.telegraph and e.frozen == 0:
			if p.pos.distance_to(e.mark) <= e.T.smash_radius + p.P.radius + CLEAR_OF:
				return e.mark
	return null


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
