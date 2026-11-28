## The one he plays, seen from above: one of Config.CHARACTERS, with two skills assembled from his build
## (src/sim/skill.gd): skills[0] the main attack (attack), skills[1] the skill. He walks in 8 directions with the
## keys, or any of Config.STICK_DIRECTIONS with a stick. action is what he is doing: "" (walking or standing),
## "attack", "skill", "roll", "hurt" or "dead"; act_t counts the steps he has been at it, which is also how far into its
## motion the painter is. What a skill does is run by its kind, from its numbers alone.
extends RefCounted

const Config := preload("res://src/sim/config.gd")
const Skill := preload("res://src/sim/skill.gd")

var P: Dictionary # its numbers (Config.PLAYER)
var character := "swordsman"
var skills: Array = [] # [main attack, skill]: Skill.assemble results
var pos: Vector2
var vel := Vector2.ZERO
var face := Vector2.DOWN # the way he last walked, or the way his last skill went
var aim := Vector2.DOWN # where the current skill goes: any angle (World.aim)
var hp: int
var action := ""
var act_t := 0
var invuln := 0 # steps until a hit can land again
var skill_cool := 0 # steps until the skill is ready
var roll_cool := 0 # steps until the roll is ready
var struck := {} # sweep or dash index -> the enemies it has hit: each once
var walked := 0.0 # pixels walked so far
var walk_steps := 0 # steps spent walking: the painter steps its feet by it
var knock := Vector2.ZERO # where a hit pushes him, px/s, while hurt
var haste := 0.0 # how much quicker he walks while haste_left lasts (the wood spirit)
var haste_left := 0
var speed_bonus := 0.0 # from the gear option 발걸음, both slots added


func _init(build: Dictionary, stats: Dictionary = Config.PLAYER) -> void:
	P = stats
	pos = P.start
	hp = P.hp
	character = build.character
	skills = [Skill.assemble(character, "main", build.slots[0]), Skill.assemble(character, "skill", build.slots[1])]
	speed_bonus = skills[0].step + skills[1].step


func dead() -> bool:
	return action == "dead"


## The skill he is using now, or null.
func current():
	if action == "attack":
		return skills[0]
	if action == "skill":
		return skills[1]
	return null


## Whether a hit can land on him now: not while invulnerable, rushing or early in a roll.
func open() -> bool:
	if dead() or invuln > 0:
		return false
	if action == "skill" and skills[1].kind == "rush" and Skill.rush_phase(skills[1], act_t)[0] == "move":
		return false
	return not (action == "roll" and act_t < Config.ROLL.invuln)


func step(world, inp) -> void:
	invuln = maxi(0, invuln - 1)
	skill_cool = maxi(0, skill_cool - 1)
	roll_cool = maxi(0, roll_cool - 1)
	haste_left = maxi(0, haste_left - 1)
	if action == "dead":
		act_t += 1
		vel = Vector2.ZERO
		return
	if action == "hurt":
		act_t += 1
		vel = knock * (1.0 - float(act_t) / P.hurt)
		if act_t >= P.hurt:
			action = ""
		_move()
		return
	var dir := heading(inp)
	var main: Dictionary = skills[0]
	var sk: Dictionary = skills[1]
	if inp.is_pressed("dodge") and roll_cool == 0 and action != "roll" and not (action == "skill" and sk.kind == "rush"):
		_start("roll")
		aim = dir if dir != Vector2.ZERO else face
		face = aim
		roll_cool = Config.ROLL.cooldown
		world.tell("roll", { "pos": pos, "dir": aim })
	elif inp.is_pressed("skill") and skill_cool == 0 and (action == "" or action == "attack" and act_t >= main.lock):
		_start("skill")
		aim = world.aim(pos, dir if dir != Vector2.ZERO else face, sk.aim_range)
		face = aim
		skill_cool = sk.cooldown
	elif (inp.is_held("attack") or inp.is_pressed("attack")) and (action == "" or action == "attack" and act_t >= main.ready):
		_start("attack")
		aim = world.aim(pos, dir if dir != Vector2.ZERO else face, main.aim_range)
		face = aim
		world.tell("swing", { "pos": pos, "dir": aim })
	match action:
		"roll":
			act_t += 1
			var sliding: bool = act_t > Config.ROLL.slide_from and act_t <= Config.ROLL.slide_until
			vel = aim * Config.ROLL.speed if sliding else Vector2.ZERO
			if act_t >= Config.ROLL.steps:
				action = ""
		"attack", "skill":
			act_t += 1
			var s: Dictionary = current()
			vel = Vector2.ZERO
			_use(world, s, dir)
			var walks_out: bool = action == "attack" and act_t > s.lock and dir != Vector2.ZERO
			if act_t >= s.steps or walks_out:
				action = "" # the motion is over, or he walks out of its follow-through
	if action == "":
		vel = dir * P.speed * (1.0 + speed_bonus) * (1.0 + (haste if haste_left > 0 else 0.0))
		if dir != Vector2.ZERO:
			face = dir
			walk_steps += 1
	_move()
	if action == "skill" and sk.kind == "rush" and vel != Vector2.ZERO:
		world.rush(self, sk, Skill.rush_phase(sk, act_t)[1])


## What a skill does on this step of its motion, by its kind.
func _use(world, s: Dictionary, dir: Vector2) -> void:
	match s.kind:
		"melee":
			for i in s.sweeps.size():
				var sw: Dictionary = s.sweeps[i]
				if act_t > sw.from and act_t <= sw.until:
					world.sweep(self, s, i)
		"rush":
			var ph: Array = Skill.rush_phase(s, act_t)
			if ph[0] == "move":
				vel = aim * s.speed
				var first: int = s.windup + ph[1] * (s.move + s.gap) + 1
				if act_t == first:
					struck[ph[1]] = []
					world.tell("dash", { "pos": pos, "dir": aim })
			elif ph[0] == "gap" and dir != Vector2.ZERO:
				aim = dir # between dashes he may turn
				face = aim
			var last_end: int = s.windup + s.dashes * s.move + (s.dashes - 1) * s.gap
			if act_t == last_end + 1 and s.burst > 0.0:
				world.burst(pos, s.burst, s.burst_damage, s, "rush")
		"shot":
			if act_t == s.fire:
				world.fire(self, s)
		"rain":
			if act_t == s.fire:
				world.rain(self, s)
		"seal":
			if act_t == s.fire:
				world.seal(self, s)


func _start(what: String) -> void:
	action = what
	act_t = 0
	struck = {}


func _move() -> void:
	var was := pos
	pos = (pos + vel * Config.STEP).clamp(Config.FIELD.position, Config.FIELD.end)
	if action == "":
		walked += pos.distance_to(was)


## Takes a hit from something at from_pos. False when it cannot land (open()). A hit breaks whatever he was doing.
func hurt(from_pos: Vector2) -> bool:
	if not open():
		return false
	hp -= 1
	invuln = P.invuln
	knock = (pos - from_pos).normalized() * P.knock
	_start("dead" if hp <= 0 else "hurt")
	return true


func heal(amount: int) -> void:
	if not dead():
		hp = mini(P.hp, hp + amount)


## The way an InputFrame steers: a pushed stick at full speed whichever way it points, else the direction keys (two
## at once go diagonally, opposite keys cancel). A unit vector, or zero when nothing steers.
static func heading(inp) -> Vector2:
	if inp.stick >= 0:
		return Vector2.from_angle(TAU * inp.stick / Config.STICK_DIRECTIONS)
	return Vector2(
		(1.0 if inp.is_held("right") else 0.0) - (1.0 if inp.is_held("left") else 0.0),
		(1.0 if inp.is_held("down") else 0.0) - (1.0 if inp.is_held("up") else 0.0)).normalized()
