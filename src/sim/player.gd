## The one he plays, seen from above: one of Config.CHARACTERS, with two skills assembled from his build
## (src/sim/skill.gd): skills[0] the main attack (attack), skills[1] the skill. He walks in 8 directions with the
## keys, or any of Config.STICK_DIRECTIONS with a stick. action is what he is doing: "" (walking or standing),
## "attack", "skill", "roll", "hurt" or "dead"; act_t counts the steps he has been at it, which is also how far into its
## motion the painter is. What a skill does is run by its kind, from its numbers alone.
extends RefCounted

const Config := preload("res://src/sim/config.gd")
const Skill := preload("res://src/sim/skill.gd")

const FLURRY_AFTER := 8 # steps after a cut (or a shot) that 연격's second one comes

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
var speed_bonus := 0.0 # from the gear option 발걸음 (both slots), the card 가벼운 발 and the filler 짚신
var build: Dictionary
var cards := {} # the cards he holds (World.cards), id -> level
var max_hp: int
var roll_every: int = Config.ROLL.cooldown # the roll's cooldown, shortened by 구르기 달인
var charges := 1 # skill uses held (부적 비축 holds two)
var charges_most := 1
var riposte_left := 0 # steps the card 되받아치기 doubles his slash after a roll
var attacks_made := 0 # main attacks started, for 다섯 번째 강타 and 연격
var mighty := 1.0 # what this attack's blows are multiplied by (다섯 번째 강타)
var last_struck = null # the last enemy his skill cut (끝에서 터짐)


func _init(build_: Dictionary, stats: Dictionary = Config.PLAYER) -> void:
	P = stats
	pos = P.start
	build = build_
	character = build.character
	max_hp = P.hp
	hp = P.hp
	refit({}, {})


## Puts his skills together again with the cards he holds and the fillers he took (Skill.assemble), and what
## the cards change on him: speed, the roll, hp (the hp a bigger body gains comes with it), skill charges.
func refit(cards_: Dictionary, filled: Dictionary) -> void:
	cards = cards_
	skills = [Skill.assemble(character, "main", build.slots[0], Config.RESONANCES, cards, filled),
		Skill.assemble(character, "skill", build.slots[1], Config.RESONANCES, cards, filled)]
	speed_bonus = skills[0].step + skills[1].step + _value("light_foot") + Config.FILLERS.sandals.speed * filled.get("sandals", 0)
	roll_every = roundi(Config.ROLL.cooldown * (1.0 - _value("roll_master")))
	var most: int = roundi(P.hp * (1.0 + _value("sturdy")))
	hp += maxi(0, most - max_hp)
	max_hp = most
	charges_most = int(_value("charm_store")) if cards.has("charm_store") else 1
	charges = mini(charges, charges_most)


func _value(id: String) -> float:
	var lv: int = cards.get(id, 0)
	return Config.CARDS[id].values[lv - 1] if lv > 0 else 0.0


## What his attack's blows are multiplied by now: 다섯 번째 강타 on every fifth, 되받아치기 just after a roll.
func blow_mult(s: Dictionary) -> float:
	if s.which != "main":
		return 1.0
	return mighty * (_value("riposte") if riposte_left > 0 and cards.has("riposte") else 1.0)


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
	if charges < charges_most:
		skill_cool = maxi(0, skill_cool - 1)
		if skill_cool == 0:
			charges += 1
			if charges < charges_most:
				skill_cool = skills[1].cooldown
	riposte_left = maxi(0, riposte_left - 1)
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
		roll_cool = roll_every
		world.tell("roll", { "pos": pos, "dir": aim })
		if cards.has("riposte"):
			riposte_left = Config.CARDS.riposte.within
		if cards.has("rolled_ground"):
			world.rolled(self)
	elif inp.is_pressed("skill") and charges > 0 and (action == "" or action == "attack" and act_t >= main.lock):
		_start("skill")
		aim = world.aim(pos, dir if dir != Vector2.ZERO else face, sk.aim_range)
		face = aim
		if charges == charges_most:
			skill_cool = sk.cooldown
		charges -= 1
	elif (inp.is_held("attack") or inp.is_pressed("attack")) and (action == "" or action == "attack" and act_t >= main.ready):
		_start("attack")
		aim = world.aim(pos, dir if dir != Vector2.ZERO else face, main.aim_range)
		face = aim
		world.tell("swing", { "pos": pos, "dir": aim })
		attacks_made += 1
		var every: int = Config.CARDS.fifth_blow.every
		mighty = _value("fifth_blow") if cards.has("fifth_blow") and attacks_made % every == 0 else 1.0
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
				if _flurry(s) and act_t > sw.from + FLURRY_AFTER and act_t <= sw.until + FLURRY_AFTER:
					world.sweep(self, s, i, "again%d" % i) # 연격: the sweep comes again
				if act_t == sw.until and s.pierce:
					world.pierce_end(self, s, last_struck)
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
			if act_t == last_end + 1:
				if s.burst > 0.0:
					world.burst(pos, s.burst, s.burst_damage, s, "rush")
				if cards.has("iai_chain"):
					world.free_cut(self)
				if s.pierce:
					world.pierce_end(self, s, last_struck)
		"shot":
			if act_t == s.fire or (_flurry(s) and act_t == s.fire + FLURRY_AFTER):
				world.fire(self, s)
		"rain":
			if act_t == s.fire:
				world.rain(self, s)
		"seal":
			if act_t == s.fire:
				world.seal(self, s)


## Whether this main attack is the one 연격 doubles: every third, with the card held.
func _flurry(s: Dictionary) -> bool:
	return s.which == "main" and cards.has("flurry") and attacks_made % int(Config.CARDS.flurry.values[0]) == 0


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
		hp = mini(max_hp, hp + amount)


## The way an InputFrame steers: a pushed stick at full speed whichever way it points, else the direction keys (two
## at once go diagonally, opposite keys cancel). A unit vector, or zero when nothing steers.
static func heading(inp) -> Vector2:
	if inp.stick >= 0:
		return Vector2.from_angle(TAU * inp.stick / Config.STICK_DIRECTIONS)
	return Vector2(
		(1.0 if inp.is_held("right") else 0.0) - (1.0 if inp.is_held("left") else 0.0),
		(1.0 if inp.is_held("down") else 0.0) - (1.0 if inp.is_held("up") else 0.0)).normalized()
