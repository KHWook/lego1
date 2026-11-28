## The swordsman, seen from above, in his basic form (no gear, no spirit). He walks in 8 directions with the keys, or
## any of Config.STICK_DIRECTIONS with a stick. action is what he is doing: "" (walking or standing), "attack" (the
## half-circle slash, Config.SLASH), "dash" (발도 돌진, Config.DASH), "roll" (Config.ROLL), "hurt" or "dead"; act_t
## counts the steps he has been at it, which is also how far into its motion the painter is.
extends RefCounted

const Config := preload("res://src/sim/config.gd")

var P: Dictionary # its numbers (Config.PLAYER)
var pos: Vector2
var vel := Vector2.ZERO
var face := Vector2.DOWN # the way he last walked, or the way his last attack went
var aim := Vector2.DOWN # where the current slash or dash goes: any angle (World.aim)
var hp: int
var action := ""
var act_t := 0
var invuln := 0 # steps until a hit can land again
var dash_cool := 0 # steps until the dash is ready
var roll_cool := 0 # steps until the roll is ready
var struck: Array = [] # the enemies this slash or dash has hit: each once
var walked := 0.0 # pixels walked so far
var walk_steps := 0 # steps spent walking: the painter steps its feet by it
var knock := Vector2.ZERO # where a hit pushes him, px/s, while hurt


func _init(stats: Dictionary = Config.PLAYER) -> void:
	P = stats
	pos = P.start
	hp = P.hp


func dead() -> bool:
	return action == "dead"


## Whether a hit can land on him now: not while invulnerable, rushing or early in a roll.
func open() -> bool:
	if dead() or invuln > 0:
		return false
	if action == "dash" and act_t >= Config.DASH.windup and act_t < Config.DASH.windup + Config.DASH.move:
		return false
	return not (action == "roll" and act_t < Config.ROLL.invuln)


func step(world, inp) -> void:
	invuln = maxi(0, invuln - 1)
	dash_cool = maxi(0, dash_cool - 1)
	roll_cool = maxi(0, roll_cool - 1)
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
	if inp.is_pressed("dodge") and roll_cool == 0 and action != "dash" and action != "roll":
		_start("roll")
		aim = dir if dir != Vector2.ZERO else face
		face = aim
		roll_cool = Config.ROLL.cooldown
		world.tell("roll", { "pos": pos, "dir": aim })
	elif inp.is_pressed("skill") and dash_cool == 0 and (action == "" or action == "attack" and act_t >= Config.SLASH.hit_until):
		_start("dash")
		aim = world.aim(pos, dir if dir != Vector2.ZERO else face, Config.AIM.dash_range)
		face = aim
		dash_cool = Config.DASH.cooldown
	elif (inp.is_held("attack") or inp.is_pressed("attack")) and (action == "" or action == "attack" and act_t >= Config.SLASH.ready):
		_start("attack")
		aim = world.aim(pos, dir if dir != Vector2.ZERO else face, Config.AIM.range)
		face = aim
		world.tell("swing", { "pos": pos, "dir": aim })
	match action:
		"roll":
			act_t += 1
			var sliding: bool = act_t > Config.ROLL.slide_from and act_t <= Config.ROLL.slide_until
			vel = aim * Config.ROLL.speed if sliding else Vector2.ZERO
			if act_t >= Config.ROLL.steps:
				action = ""
		"dash":
			act_t += 1
			var rushing: bool = act_t > Config.DASH.windup and act_t <= Config.DASH.windup + Config.DASH.move
			vel = aim * Config.DASH.speed if rushing else Vector2.ZERO
			if act_t == Config.DASH.windup + 1:
				world.tell("dash", { "pos": pos, "dir": aim })
			if act_t >= Config.DASH.windup + Config.DASH.move + Config.DASH.recover:
				action = ""
		"attack":
			act_t += 1
			vel = Vector2.ZERO
			if act_t > Config.SLASH.hit_from and act_t <= Config.SLASH.hit_until:
				world.slash(self)
			if act_t >= Config.SLASH.steps or act_t > Config.SLASH.lock and dir != Vector2.ZERO:
				action = "" # the motion is over, or he walks out of its follow-through
	if action == "":
		vel = dir * P.speed
		if dir != Vector2.ZERO:
			face = dir
			walk_steps += 1
	_move()
	if action == "dash" and vel != Vector2.ZERO:
		world.rush(self)


func _start(what: String) -> void:
	action = what
	act_t = 0
	struck = []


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


## The way an InputFrame steers: a pushed stick at full speed whichever way it points, else the direction keys (two
## at once go diagonally, opposite keys cancel). A unit vector, or zero when nothing steers.
static func heading(inp) -> Vector2:
	if inp.stick >= 0:
		return Vector2.from_angle(TAU * inp.stick / Config.STICK_DIRECTIONS)
	return Vector2(
		(1.0 if inp.is_held("right") else 0.0) - (1.0 if inp.is_held("left") else 0.0),
		(1.0 if inp.is_held("down") else 0.0) - (1.0 if inp.is_held("up") else 0.0)).normalized()
