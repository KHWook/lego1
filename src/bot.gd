## A simple deterministic player for the replay test, `./verify --balance` and `--bot` demo runs. It fights the
## segment's wave: it steps out of a club's warning (rolling when it can), rolls out of a crowd, rushes (the dash) at
## a dokkaebi a little way off, turns to the nearest one and slashes it when it is in reach, and walks up to it
## otherwise. With nothing on the field it walks back toward the middle.
## It reads the world and returns the InputFrame a player would produce; it never changes the world.
extends RefCounted

const InputFrame := preload("res://src/sim/input_frame.gd")
const Config := preload("res://src/sim/config.gd")

const CLEAR_OF := 6.0 # how far past a warning's edge counts as out of it
const CROWD := 3 # this many dokkaebi close by is a crowd to roll out of
const CROWD_NEAR := 56.0 # how close counts for a crowd
const IN_REACH := 0.85 # it slashes a dokkaebi this share of the slash's reach (plus the body) away or closer
const TURN := deg_to_rad(35.0) # it turns before slashing a dokkaebi further than this from its facing
const RUSH_FROM := 80.0 # it rushes at a dokkaebi between these distances
const RUSH_TO := 150.0
const HOME := Vector2(480.0, 300.0)
const HOME_NEAR := 40.0


func frame(w) -> InputFrame:
	var f := InputFrame.new()
	if w.phase != "fight":
		return f
	var p = w.player
	var threat = _threat(w, p)
	if threat != null:
		var away: Vector2 = p.pos - threat
		if away == Vector2.ZERO:
			away = Vector2.RIGHT
		_steer(f, away)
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
	if d >= RUSH_FROM and d <= RUSH_TO and p.dash_cool == 0 and p.action == "":
		_steer(f, to)
		f.pressed["skill"] = true
		return f
	if d <= Config.SLASH.reach * IN_REACH + Config.DOKKAEBI.radius:
		if absf(p.face.angle_to(to)) > TURN and p.action == "":
			_steer(f, to) # one step toward it turns the facing
		else:
			f.held["attack"] = true
		return f
	if p.action != "attack" or p.act_t > Config.SLASH.lock:
		_steer(f, to)
	return f


## The middle of a club's warning it stands in, or null.
func _threat(w, p):
	for e in w.enemies:
		if e.state == "attack" and e.t < Config.DOKKAEBI.telegraph and e.stagger == 0:
			if p.pos.distance_to(e.mark) <= Config.DOKKAEBI.smash_radius + p.P.radius + CLEAR_OF:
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
