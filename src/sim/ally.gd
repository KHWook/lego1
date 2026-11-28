## How the support character fights by itself (docs/CONCEPT.md, 보조 캐릭터): only its main attack, from era-game's
## bot (src/bot.gd) cut down. It steps out of an enemy's warning, keeps within Config.SUPPORT.follow px of him (closer
## with the co-op 호위), goes for the nearest enemy within look px of him (with 엄호, what he cut last first), and
## attacks it once it is in reach and faced. It is a Player driven by these frames (World.ally); pure data (S1).
extends RefCounted

const Config := preload("res://src/sim/config.gd")
const InputFrame := preload("res://src/sim/input_frame.gd")
const Skill := preload("res://src/sim/skill.gd")

const IN_REACH := 0.85 # it attacks an enemy this share of its reach (plus the body) away or closer
const TURN := Config.AIM.bend * 0.9 # it turns to an enemy further than this from its facing before attacking
const LEAD := 0.9 # a slow shot is loosed only at what it reaches in this many seconds
const CLEAR_OF := 6.0


## The InputFrame the support character gives this step.
static func frame(w, a) -> InputFrame:
	var f := InputFrame.new()
	var p = w.player
	for e in w.enemies:
		if e.warning():
			for z in e.warns:
				if w.in_shape(z, a.pos, a.P.radius + CLEAR_OF):
					var away: Vector2 = a.pos - z.pos
					if z.shape == "line":
						away = z.dir.orthogonal() * (1.0 if z.dir.orthogonal().dot(a.pos - z.pos) >= 0.0 else -1.0)
					_steer(f, away if away != Vector2.ZERO else Vector2.RIGHT)
					return f
	var coop: Dictionary = w.coop()
	var follow: float = coop.guard.near if coop.has("guard") else Config.SUPPORT.follow
	if a.pos.distance_to(p.pos) > follow and a.action != "attack":
		_steer(f, p.pos - a.pos)
		return f
	var foe = null
	if coop.get("cover", false) and p.last_struck != null and not p.last_struck.dead:
		foe = p.last_struck
	if foe == null:
		var best := INF
		for e in w.enemies:
			var d: float = e.pos.distance_to(a.pos)
			if not e.dead and not e.hidden and e.pos.distance_to(p.pos) <= Config.SUPPORT.look and d < best:
				foe = e
				best = d
	if a.copy_now:
		a.copy_now = false
		f.pressed["attack"] = true
	if foe == null:
		return f
	var main: Dictionary = a.skills[0]
	var reach: float = Skill.reach_of(main)
	if main.kind == "shot":
		reach = minf(reach, main.speed * LEAD)
	var to: Vector2 = foe.pos - a.pos
	if to.length() <= reach * IN_REACH + foe.radius:
		if absf(a.face.angle_to(to)) > TURN and a.action == "":
			_steer(f, to)
		else:
			f.held["attack"] = true
	elif a.action != "attack" or a.act_t > main.lock:
		_steer(f, to)
	return f


static func _steer(f: InputFrame, dir: Vector2) -> void:
	f.stick = posmod(roundi(dir.angle() / (TAU / Config.STICK_DIRECTIONS)), Config.STICK_DIRECTIONS)
