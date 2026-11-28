## An enemy of one of Config.ENEMIES' kinds: walks up to him and swings, after a ground warning. state is "walk",
## "attack" (t steps into the swing; the blow lands at telegraph on the circle around mark) or "flee" (low on hp, it
## runs for a while, then comes back). stagger counts down the steps a blow keeps it reeling: only a blow before the
## warning shows; once the warning shows the attack goes through (docs/CONCEPT.md, 자는 동안 정한 것).
## The spirits leave effects on it (World.strike): burning stacks, slowed, frozen, rooted.
## A dummy (for the variety tool and tests) stands still and never swings; its effects still run.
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
var cool := 0 # steps until it may swing again
var stagger := 0
var scared := false # it will run once the swing it is in is over
var knock := Vector2.ZERO
var mark := Vector2.ZERO # where the blow comes down, while attacking
var dead := false
var dummy := false
var id := 0 # the order it came in this run, for a stable look and for tests
var walk_steps := 0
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


func _init(at: Vector2, id_: int, kind_ := "dokkaebi") -> void:
	pos = at
	id = id_
	kind = kind_
	T = Config.ENEMIES[kind]
	hp = T.hp
	max_hp = T.hp


func step(world) -> void:
	_effects(world)
	if dead:
		return
	cool = maxi(0, cool - 1)
	if dummy or frozen > 0:
		vel = Vector2.ZERO
		return
	var to: Vector2 = world.player.pos - pos
	var speed: float = T.speed * (1.0 - slow)
	if stagger > 0:
		stagger -= 1
		vel = knock * (float(stagger) / T.stagger)
	else:
		match state:
			"attack":
				t += 1
				vel = Vector2.ZERO
				if t == T.telegraph:
					world.smash(self)
				if t >= T.attack:
					state = "flee" if scared else "walk"
					scared = false
					t = 0
					cool = T.cooldown
			"flee":
				t += 1
				vel = -to.normalized() * T.flee_speed * (1.0 - slow)
				if t >= T.flee:
					state = "walk"
			_:
				if world.player.dead():
					vel = Vector2.ZERO
				elif to.length() <= T.reach:
					vel = Vector2.ZERO
					if cool == 0:
						state = "attack"
						t = 0
						face = to.normalized()
						mark = pos + face * T.smash_ahead
						world.tell("telegraph", { "pos": mark, "radius": T.smash_radius, "steps": T.telegraph })
				else:
					vel = to.normalized() * speed
		if vel != Vector2.ZERO and state != "attack":
			face = vel.normalized()
			walk_steps += 1
	if root > 0:
		vel = Vector2.ZERO
	pos = (pos + (vel + world.apart(self)) * Config.STEP).clamp(Config.FIELD.position, Config.FIELD.end)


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


## Takes damage from from_pos pushed at push px/s. A blow before the warning shows staggers it and breaks off what
## it was about; during a swing it goes on, unmoved. One that leaves it at flee_at hp or less sends it running (after
## the swing, if it is in one). Returns true when the blow killed it.
func hurt(damage: float, from_pos: Vector2, push: float, staggers := true) -> bool:
	if dead:
		return false
	hp -= damage
	if hp <= 0.0 and not dummy:
		dead = true
		return true
	if dummy:
		hp = max_hp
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
