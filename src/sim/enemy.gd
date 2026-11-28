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


func _init(at: Vector2, id_: int, kind_ := "dokkaebi", hp_mult := 1.0) -> void:
	pos = at
	id = id_
	kind = kind_
	T = Config.ENEMIES[kind]
	hp = T.hp * hp_mult
	max_hp = hp


func armored() -> bool:
	return T.armor


func step(world) -> void:
	_effects(world)
	if dead:
		return
	cool = maxi(0, cool - 1)
	for k in cools:
		cools[k] = maxi(0, cools[k] - 1)
	if dummy or frozen > 0:
		vel = Vector2.ZERO
		stagger = maxi(0, stagger - 1)
		return
	var to: Vector2 = world.player.pos - pos
	var speed: float = T.speed * (1.0 - slow)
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
						vel = _move(to) * speed
		if vel != Vector2.ZERO and state != "attack":
			face = vel.normalized()
			walk_steps += 1
	if root > 0:
		vel = Vector2.ZERO
	pos = (pos + (vel + world.apart(self)) * Config.STEP).clamp(Config.FIELD.position, Config.FIELD.end)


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
