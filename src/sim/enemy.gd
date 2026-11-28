## A dokkaebi (Config.DOKKAEBI): walks up to the swordsman and swings its club, after a ground warning. state is
## "walk", "attack" (t steps into the swing; the club lands at telegraph on the circle around mark) or "flee" (low on
## hp, it runs for a while, then comes back). stagger counts down the steps a blow keeps it reeling.
extends RefCounted

const Config := preload("res://src/sim/config.gd")
const D := Config.DOKKAEBI

var pos: Vector2
var vel := Vector2.ZERO
var face := Vector2.DOWN
var hp: int = D.hp
var state := "walk"
var t := 0
var cool := 0 # steps until it may swing again
var stagger := 0
var knock := Vector2.ZERO
var mark := Vector2.ZERO # where the club comes down, while attacking
var dead := false
var id := 0 # the order it came in this run, for a stable look and for tests
var walk_steps := 0


func _init(at: Vector2, id_: int) -> void:
	pos = at
	id = id_


func step(world) -> void:
	cool = maxi(0, cool - 1)
	var to: Vector2 = world.player.pos - pos
	if stagger > 0:
		stagger -= 1
		vel = knock * (float(stagger) / D.stagger)
	else:
		match state:
			"attack":
				t += 1
				vel = Vector2.ZERO
				if t == D.telegraph:
					world.smash(self)
				if t >= D.attack:
					state = "walk"
					cool = D.cooldown
			"flee":
				t += 1
				vel = -to.normalized() * D.flee_speed
				if t >= D.flee:
					state = "walk"
			_:
				if world.player.dead():
					vel = Vector2.ZERO
				elif to.length() <= D.reach:
					vel = Vector2.ZERO
					if cool == 0:
						state = "attack"
						t = 0
						face = to.normalized()
						mark = pos + face * D.smash_ahead
						world.tell("telegraph", { "pos": mark, "radius": D.smash_radius, "steps": D.telegraph })
				else:
					vel = to.normalized() * D.speed
		if vel != Vector2.ZERO and state != "attack":
			face = vel.normalized()
			walk_steps += 1
	pos = (pos + (vel + world.apart(self)) * Config.STEP).clamp(Config.FIELD.position, Config.FIELD.end)


## Takes a blow of damage from from_pos pushed at push px/s. A blow breaks its swing; one that leaves it at flee_at
## hp or less sends it running once it stops reeling. Returns true when the blow killed it.
func hurt(damage: int, from_pos: Vector2, push: float) -> bool:
	hp -= damage
	if hp <= 0:
		dead = true
		return true
	stagger = D.stagger
	knock = (pos - from_pos).normalized() * push
	if hp <= D.flee_at and state != "flee":
		state = "flee"
	elif state == "attack":
		state = "walk"
	t = 0
	return false
