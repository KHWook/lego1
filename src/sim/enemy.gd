## An enemy of one of Config.ENEMIES' kinds. It moves by its kind's move (walk up, keep off, float in) and uses one
## of its attacks when one fits (World.pick_attack): state "attack" with attack (its row) and t steps into it; the
## ground warning (warns: the shapes World.warns_for drew when it began) shows until telegraph, when the blow lands.
## state "flee": low on hp, it runs for a while, then comes back. stagger counts down the steps a blow keeps a plain
## one reeling: only a blow before the warning shows; once the warning shows the attack goes through
## (docs/CONCEPT.md, 자는 동안 정한 것). An elite or a boss (armor) never staggers, and ice only slows it.
## The spirits leave effects on it (World.strike): burning stacks, slowed, frozen, rooted.
## A dummy (for the variety tool and tests) stands still and never attacks; its effects still run.
extends RefCounted

const Config := preload("res://src/sim/config.gd")
const Sprites := preload("res://src/art/sprites.gd")

const SIZE_BASE := 32.0 # the drawing width a row's radius is given for
static var _sizes := {} # drawing -> its width, read once

var kind := "dokkaebi"
var T: Dictionary # its numbers (Config.ENEMIES[kind])
var pos: Vector2
var vel := Vector2.ZERO
var face := Vector2.DOWN
var hp: float
var max_hp: float
var state := "walk"
var t := 0
var attack: Dictionary = {} # the attack it is in, while state is "attack"
var aim := Vector2.DOWN # the way that attack goes, fixed when it began
var warns: Array = [] # its warning's shapes on the ground (World.warns_for), while it attacks
var cool := 0 # steps until it may attack again
var cools := {} # attack id -> steps until that attack may come again
var stagger := 0
var scared := false # it will run once the attack it is in is over
var knock := Vector2.ZERO
var dead := false
var dummy := false
var elite := false # the segment's elite: drawn with the elite marker, and its death brings a card offer
var boss := false
var id := 0 # the order it came in this run, for a stable look and for tests
var walk_steps := 0
var thrown := false # a throw's coal has left its hand
# The spirits' effects on it (World.strike), each with its own clock in steps.
var burn_stacks := 0
var burn_dps := 0.0
var burn_left := 0
var slow := 0.0
var slow_left := 0
var wet := 0 # water blows landed while slowed, toward freezing
var frozen := 0
var root := 0
var spreads := false # its effects pass on when it dies (the trait 번짐)
var frostbreak := false # it slows those round it when it thaws (서리깨짐)
var embers := false # it bursts when it dies burning (불씨터짐)
var effect_spec = null # the skill whose spirit left its effects, for passing them on
var radius: float # its body's (size_radius; a 그슨대's grows)
var stage := 1 # a 그슨대's stage (its row's stages), from 1
var age := 0 # steps it has been on the field
var hidden := false # 이무기 under the water: it cannot be hit
var trail: Array = [] # 이무기: where its head has been, newest first, for its segments
var wave := 0.0 # 이무기: how far along its snaking it is (radians), by the way it has gone
var shown := [0, -1] # 이무기: the parts seen, from (head first while it sinks) to (exclusive; -1 all, head first while it rises)
var layers := 0 # 거대 불가사리: armour layers left
var layer_hp := 0.0 # what the outer one can still take
var hardened := 0 # steps a 풀무 귀신's hardening still lasts
var hardened_by := 1.0
var grabbed := false # 물귀신: its hand holds him (World.player.grab)
var underworld := false # 저승 물든 (저승 어귀): drawn faded; it leaves a 혼 when it dies (World._killed)
var revived := false # got up from its 혼: it leaves none again
var revive_kind := "" # a 혼: what it gets up as, and with what hp
var revive_hp := 0.0
var gazed := 0.0 # 어둑시니: steps of being looked at, toward its next stage
var solid := false # an object (World.props) that stops bodies and shots: 보스전의 지형
var stunned := 0 # steps it reels after running into something solid (or caught round a 말뚝): no move, no attack, no super armour
var doused := 0 # 화마 in the 물독's water: steps it leaves no fire
var cracks := 0 # a 용광로 벽: how often it has been run into
var coiled := 0 # a 말뚝: steps 이무기's body stays wound round it


func _init(at: Vector2, id_: int, kind_ := "dokkaebi", hp_mult := 1.0) -> void:
	pos = at
	id = id_
	kind = kind_
	T = Config.ENEMIES[kind] if Config.ENEMIES.has(kind) else Config.OBJECTS[kind] # an object (맵 상호작용) is a body too: World.props
	hp = T.get("hp", 1.0) * hp_mult
	max_hp = hp
	radius = size_radius(T)
	layers = T.get("layers", 0)
	layer_hp = T.get("layer_hp", 0.0)
	if T.has("segments"):
		lay(face)


## Its body's radius: from its drawing's size where its row says so (size_from: the 불가사리, which art redraws
## bigger), else its row's. A 40 px drawing gives 16 px; the row's radius is for a 32 px one.
static func size_radius(row: Dictionary) -> float:
	if not row.has("size_from"):
		return row.radius
	if not _sizes.has(row.size_from):
		_sizes[row.size_from] = Sprites.image(row.size_from).get_width()
	return row.radius * _sizes[row.size_from] / SIZE_BASE


## Where it can be hit: [position, radius] for each part of its body. One for most; 이무기's head and segments
## (following the head's path); none while it is under the water.
func parts() -> Array:
	if hidden:
		return []
	var out := [[pos, radius]]
	if T.has("segments"):
		for i in T.segments:
			var share: float = float(i) / maxi(1, T.segments - 1)
			out.append([trail[mini(trail.size() - 1, (i + 1) * T.spacing)], lerpf(T.segment_radius[0], T.segment_radius[1], share)])
		return out.slice(shown[0], out.size() if shown[1] < 0 else shown[1]) # sinking or rising head first
	return out


## 이무기's body laid out behind it, away from dir (as it comes, and as it rises from the water): straight, and where
## that would leave the field, turned along the field's edge (toward the side with more room), so a long body by an
## edge lies along it and is not heaped on one spot.
func lay(dir: Vector2) -> void:
	var back: Vector2 = -dir.normalized() if dir != Vector2.ZERO else Vector2.UP
	var at: Vector2 = pos.clamp(Config.FIELD.position, Config.FIELD.end)
	trail = [at]
	for i in T.segments * T.spacing:
		var to: Vector2 = at + back * T.trail_px
		if not Config.FIELD.has_point(to) and to.clamp(Config.FIELD.position, Config.FIELD.end).distance_to(at) < T.trail_px * 0.9:
			var along := Vector2(0.0, 1.0) if to.x < Config.FIELD.position.x or to.x > Config.FIELD.end.x else Vector2(1.0, 0.0)
			back = along if (Config.FIELD.get_center() - at).dot(along) >= 0.0 else -along
			to = at + back * T.trail_px
		at = to.clamp(Config.FIELD.position, Config.FIELD.end)
		trail.append(at)


## Whether something radius r at at touches any part of it.
func near(at: Vector2, r: float) -> bool:
	return parts().any(func(pt): return pt[0].distance_to(at) <= pt[1] + r)


## The part of it nearest at: [position, radius], or null while it cannot be hit.
func closest(at: Vector2):
	var best = null
	for pt in parts():
		if best == null or pt[0].distance_to(at) - pt[1] < best[0].distance_to(at) - best[1]:
			best = pt
	return best


## How much of a blow its hardness lets through now: its row's, halved again while a 풀무 귀신 has hardened it.
func hard_now() -> float:
	return T.hard * (hardened_by if hardened > 0 else 1.0)


## The share of a blow from from_pos that gets past its shell (자라 장군): a front blow that is not pierce does
## shell_damage of itself, and while it guards nothing gets through. 1 for any other.
func shell(from_pos: Vector2, pierce: bool) -> float:
	if not T.has("shell") or pierce:
		return 1.0
	if state == "attack" and attack.do == "guard":
		return 0.0
	return T.shell_damage if absf(face.angle_to(from_pos - pos)) <= T.shell else 1.0


func armored() -> bool:
	return T.armor and stunned == 0


func step(world) -> void:
	_effects(world)
	if dead:
		return
	age += 1
	hardened = maxi(0, hardened - 1)
	if T.has("gaze"):
		_gaze(world)
	elif T.has("stages"):
		_grow()
	cool = maxi(0, cool - 1)
	for k in cools:
		cools[k] = maxi(0, cools[k] - 1)
	doused = maxi(0, doused - 1)
	if stunned > 0: # it ran into something solid: it reels in place (World._crash)
		stunned -= 1
		vel = Vector2.ZERO
		stagger = maxi(0, stagger - 1)
		return
	if dummy or frozen > 0:
		vel = Vector2.ZERO
		stagger = maxi(0, stagger - 1)
		return
	var to: Vector2 = world.player.pos - pos
	var speed: float = (T.stages[stage - 1].speed if T.has("stages") else T.speed) * (1.0 - slow)
	if stagger > 0:
		stagger -= 1
		vel = knock * (float(stagger) / maxi(1, T.stagger))
	else:
		match state:
			"attack":
				t += 1
				vel = Vector2.ZERO
				world.attack_step(self)
				if t >= attack.steps and not dead:
					state = "flee" if scared else "walk"
					shown = [0, -1]
					scared = false
					t = 0
					warns = []
					cool = T.cooldown
			"flee":
				t += 1
				vel = -to.normalized() * T.flee_speed * (1.0 - slow)
				if t >= T.flee:
					state = "walk"
			_:
				vel = Vector2.ZERO
				if not world.player.dead() and world.phase == "fight":
					if cool == 0 and world.pick_attack(self):
						pass
					else:
						var goal: Vector2 = world.goal(self) # 이무기 heads for a pool to dive in (보스전의 지형); the rest for him
						if goal != world.player.pos:
							vel = ((goal - pos).normalized() if pos.distance_to(goal) > 8.0 else Vector2.ZERO) * speed
						else:
							vel = _move(to) * speed
		if T.has("snake") and vel != Vector2.ZERO and state != "attack": # it snakes: sideways, a wave every wave_px it goes
			wave += vel.length() * Config.STEP / T.snake.wave_px * TAU
			face = vel.normalized()
			vel += face.orthogonal() * vel.length() * T.snake.amp * cos(wave)
			walk_steps += 1
		elif vel != Vector2.ZERO and state != "attack":
			face = vel.normalized()
			walk_steps += 1
	if root > 0:
		vel = Vector2.ZERO
	pos = (pos + (vel + world.apart(self)) * Config.STEP).clamp(Config.FIELD.position, Config.FIELD.end)
	if not hidden:
		pos = world.solid_out(pos, radius) # it does not walk through what is solid
	if T.has("top"): # a tall boss stands clear of the top edge, so its head stays on screen
		pos.y = maxf(pos.y, Config.FIELD.position.y + T.top)
	if not trail.is_empty() and pos.distance_to(trail[0]) >= T.trail_px: # a point of its path every trail_px it goes
		trail.push_front(pos)
		trail.pop_back()


## The way it moves toward (or keeps off from) him, as a unit vector or zero.
func _move(to: Vector2) -> Vector2:
	var d := to.length()
	match T.move:
		"keep":
			if d > T.keep + 30.0:
				return to.normalized()
			if d < T.keep - 30.0:
				return -to.normalized()
			return Vector2.ZERO
		_:
			return to.normalized() if d > T.reach else Vector2.ZERO


## Starts an attack (World.pick_attack chose it): its warning shapes come from the world.
func begin(row: Dictionary, toward: Vector2, shapes: Array) -> void:
	state = "attack"
	attack = row
	t = 0
	thrown = false
	aim = toward
	face = toward
	warns = shapes
	cools[row.id] = row.cooldown


## Whether its attack's warning still shows (before the blow lands).
func warning() -> bool:
	return state == "attack" and t < attack.telegraph and stagger == 0 and frozen == 0


## The clocks of the spirits' effects, and the burn's damage.
func _effects(world) -> void:
	root = maxi(0, root - 1)
	if slow_left > 0:
		slow_left -= 1
		if slow_left == 0:
			slow = 0.0
			wet = 0
	if frozen > 0:
		frozen -= 1
		if frozen == 0:
			world.thaw(self)
	if burn_left > 0:
		burn_left -= 1
		world.burn(self, burn_dps * burn_stacks * Config.STEP)
		if burn_left == 0:
			burn_stacks = 0


## Takes damage from from_pos pushed at push px/s. A blow before the warning shows staggers a plain one and breaks
## off what it was about; during an attack it goes on, unmoved; an elite or a boss is never moved. One that leaves a
## plain one at flee_at hp or less sends it running (after its attack, if it is in one). True when it killed.
func hurt(damage: float, from_pos: Vector2, push: float, staggers := true) -> bool:
	if dead:
		return false
	hp -= damage
	if hp <= 0.0 and not dummy:
		dead = true
		return true
	if dummy:
		hp = max_hp
	if armored():
		return false
	var low: bool = hp <= T.flee_at and T.flee > 0
	if state == "attack":
		scared = scared or low
		return false
	if not staggers:
		return false
	stagger = T.stagger
	knock = (pos - from_pos).normalized() * push
	if low and state != "flee":
		state = "flee"
		t = 0
	return false


func burning() -> bool:
	return burn_left > 0 and burn_stacks > 0


## A 그슨대 grows a stage every grow steps (to its last): bigger, faster, its hp grown by as much as a stage's adds.
func _grow() -> void:
	var due: int = mini(T.stages.size(), 1 + age / T.grow)
	while stage < due:
		var was: Dictionary = T.stages[stage - 1]
		stage += 1
		var now: Dictionary = T.stages[stage - 1]
		var per: float = max_hp / was.hp
		hp += per * (now.hp - was.hp)
		max_hp = per * now.hp
		radius = now.radius


## 어둑시니 grows a stage for every grow steps it stands within gaze radians of his facing (the way he looks), to its
## fourth, and shrinks back one for every shrink steps it does not. Its hp keeps its share through each change.
func _gaze(world) -> void:
	var to: Vector2 = pos - world.player.pos
	var seen: bool = to != Vector2.ZERO and absf(world.player.face.angle_to(to)) <= T.gaze
	var most: float = T.grow * (T.stages.size() - 1) + T.grow - 1
	gazed = clampf(gazed + (1.0 if seen else -float(T.grow) / T.shrink), 0.0, most)
	_restage(clampi(1 + int(gazed / T.grow), 1, T.stages.size()))


## Becomes stage s (어둑시니): its radius, and its hp at the same share of the stage's.
func _restage(s: int) -> void:
	if s == stage:
		return
	var share: float = hp / max_hp
	var base: float = max_hp / T.stages[stage - 1].hp
	stage = s
	max_hp = base * T.stages[stage - 1].hp
	hp = share * max_hp
	radius = T.stages[stage - 1].radius
