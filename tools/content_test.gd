## Scenes for what stage 5 brought (R1): the yokai of 물안개 나루 and 쇠부리터 doing what their rows say, the
## places' tiers, the support character, the resonances and co-op resonances, and what the inn gained (release, the
## bag's filter and sort, the prep screen's resonance box).
extends RefCounted

const World := preload("res://src/sim/world.gd")
const Enemy := preload("res://src/sim/enemy.gd")
const InputFrame := preload("res://src/sim/input_frame.gd")
const Config := preload("res://src/sim/config.gd")
const Skill := preload("res://src/sim/skill.gd")
const Build := preload("res://src/sim/build.gd")
const Profile := preload("res://src/sim/profile.gd")
const Menu := preload("res://src/menu.gd")
const Sprites := preload("res://src/art/sprites.gd")

const NEVER := { "at": INF, "pos": Vector2.ZERO, "kind": "dokkaebi", "elite": false }


static func scenes() -> Array:
	return [_pull, _grow, _shell, _spit, _dive, _head_first, _snake, _still, _laid, _jet_coil, _segments_hit, _spin, _blow, _harden, _layers, _eat, _size,
		_tiers, _places, _ally, _ally_down, _ally_cards, _coops, _fire_trail, _blade, _net, _ice, _whirl, _fireballs,
		_resonance_home, _release, _bag_sort, _prep_status]


static func run() -> Array:
	var out := []
	for scene in scenes():
		out.append_array(scene.call())
	return out


static func _frame(held: Array = [], stick := -1, pressed: Array = []) -> InputFrame:
	var f := InputFrame.new()
	for a in held:
		f.held[a] = true
	for a in pressed:
		f.pressed[a] = true
	f.stick = stick
	return f


static func _scene(build: Dictionary, at: Array, kind := "dokkaebi", options: Dictionary = {}) -> World:
	var w := World.new(1, build, true, options)
	w.plan = [NEVER.duplicate()]
	w.boss_due = false
	w.enemies = []
	w.player.face = Vector2.RIGHT
	for i in at.size():
		w.enemies.append(Enemy.new(w.player.pos + at[i], i + 1, kind))
	return w


static func _run(w: World, steps: int, f: InputFrame = null) -> void:
	for i in steps:
		w.step(f if f != null else _frame())


## Starts e's attack id toward him now, as World.pick_attack would.
static func _start(w: World, e, id: String) -> Dictionary:
	var row: Dictionary = e.T.attacks.filter(func(a): return a.id == id)[0]
	var dir: Vector2 = (w.player.pos - e.pos).normalized()
	e.begin(row, dir, w.warns_for(e, row, dir))
	return row


static func _slot(gear := "", spirit := "", level := 1) -> Dictionary:
	var s := Skill.empty_slot()
	s.gear = gear
	s.spirit = spirit
	s.level = level
	return s


static func _b(character: String, main: Dictionary = {}, skill: Dictionary = {}) -> Dictionary:
	var b := Build.basic(character)
	if not main.is_empty():
		b.slots[0] = main
	if not skill.is_empty():
		b.slots[1] = skill
	return b


# --- 물안개 나루 -------------------------------------------------------------------------------------------------

## 물귀신's hand: caught in its line he is slowed and pulled toward it; a roll breaks the hold.
static func _pull() -> Array:
	var out := []
	var w := _scene(Build.basic(), [Vector2(120, 0)], "mul")
	var e = w.enemies[0]
	e.dummy = true
	var a := _start(w, e, "pull")
	e.dummy = false
	_run(w, a.telegraph)
	if w.player.grabbed_by != e:
		return ["pull: standing in 물귀신's line, he was not caught"]
	var was: Vector2 = w.player.pos
	_run(w, 10)
	if w.player.pos.x <= was.x + 1.0:
		out.append("pull: caught, he was not pulled toward it")
	_run(w, 20)
	w.step(_frame([], -1, ["dodge"]))
	_run(w, 2)
	if w.player.grab_left != 0:
		out.append("pull: a roll did not break the hold")
	var side := _scene(Build.basic(), [Vector2(120, 0)], "mul")
	var a2 := _start(side, side.enemies[0], "pull")
	side.player.pos += Vector2(0, 60)
	_run(side, a2.telegraph)
	if side.player.grabbed_by != null:
		out.append("pull: out of its line, he was caught anyway")
	return out


## 그슨대 grows a stage every grow steps, three in all: bigger, faster, with more hp and a wider blow.
static func _grow() -> Array:
	var out := []
	var w := _scene(Build.basic(), [Vector2(300, 0)], "gsd")
	var e = w.enemies[0]
	e.dummy = true
	var T: Dictionary = Config.ENEMIES.gsd
	var hp0: float = e.max_hp
	_run(w, T.grow + 1)
	if e.stage != 2 or e.radius != T.stages[1].radius:
		out.append("gsd: after %d steps it is stage %d, radius %.0f" % [T.grow, e.stage, e.radius])
	_run(w, T.grow * 3)
	if e.stage != 3:
		out.append("gsd: it did not stop at stage 3 (stage %d)" % e.stage)
	if not is_equal_approx(e.max_hp, hp0 * T.stages[2].hp):
		out.append("gsd: its hp at stage 3 is %.1f, not %.1f" % [e.max_hp, hp0 * T.stages[2].hp])
	var row: Dictionary = T.attacks[0]
	if w.warns_for(e, row, Vector2.RIGHT)[0].radius != T.stages[2].blow:
		out.append("gsd: its blow at stage 3 is not the stage's")
	return out


## 자라 장군's shell: a front blow that is not pierce does shell_damage of itself; from behind, or pierce, all of it;
## while it guards, nothing.
static func _shell() -> Array:
	var out := []
	var T: Dictionary = Config.ENEMIES.jara
	var e := Enemy.new(Vector2(100, 100), 1, "jara")
	e.face = Vector2.LEFT
	if e.shell(Vector2(50, 100), false) != T.shell_damage:
		out.append("jara: a front blow got past the shell")
	if e.shell(Vector2(150, 100), false) != 1.0:
		out.append("jara: a blow from behind was stopped")
	if e.shell(Vector2(100, 50), false) != 1.0:
		out.append("jara: a blow from the side was stopped")
	if e.shell(Vector2(50, 100), true) != 1.0:
		out.append("jara: a front pierce blow was stopped")
	e.begin(T.attacks[0], Vector2.LEFT, [])
	if e.shell(Vector2(150, 100), false) != 0.0:
		out.append("jara: guarding, a blow got through")
	var w := _scene(Build.basic(), [Vector2(30, 0)], "jara")
	var j = w.enemies[0]
	j.face = Vector2.LEFT
	w.strike(j, 1.0, w.player.skills[0], w.player.pos, 0.0, "hit")
	if not is_equal_approx(j.hp, T.hp - T.shell_damage):
		out.append("jara: a front cut took %.2f, not %.2f" % [T.hp - j.hp, T.shell_damage])
	return out


## 자라 장군's spit: in its line he is hurt and pushed away.
static func _spit() -> Array:
	var w := _scene(Build.basic(), [Vector2(120, 0)], "jara")
	var e = w.enemies[0]
	var a := _start(w, e, "spit")
	_run(w, a.telegraph)
	var out := []
	if w.player.hp != Config.PLAYER.hp - 1:
		out.append("spit: in its line he was not hurt")
	if w.player.shove.x >= 0.0:
		out.append("spit: he was not pushed away from it")
	return out


## 이무기's dive: it goes under (cannot be hit) where it was, a shadow on him, and comes up there.
static func _dive() -> Array:
	var out := []
	var w := _scene(Build.basic(), [Vector2(200, 0)], "imugi")
	var e = w.enemies[0]
	var a := _start(w, e, "dive")
	var mark: Vector2 = e.warns[0].pos
	_run(w, a.pre)
	if not e.hidden or not e.parts().is_empty():
		out.append("dive: under the water it could still be hit")
	_run(w, a.telegraph - a.pre)
	if e.hidden or e.pos != mark:
		out.append("dive: it did not come up on its shadow")
	if w.player.hp != Config.PLAYER.hp - 1:
		out.append("dive: standing on the shadow he was not hit")
	return out


## 이무기의 움직임: going after him its head snakes side to side, so its body lies in an S (segments on both sides of
## the line it goes along, by more than a segment's width apart).
static func _snake() -> Array:
	var w := _scene(Build.basic(), [Vector2(420, 0)], "imugi")
	var e = w.enemies[0]
	e.cool = 1 << 20
	w.player.invuln = 1 << 20
	_run(w, 240)
	var body: Array = e.parts().map(func(p): return p[0])
	var line: Vector2 = (body[0] - body[-1]).normalized()
	var side := line.orthogonal()
	var lo := INF
	var hi := -INF
	for p in body:
		lo = minf(lo, (p - body[-1]).dot(side))
		hi = maxf(hi, (p - body[-1]).dot(side))
	if lo > -6.0 or hi < 6.0:
		return ["imugi: going after him its body lay straight, not snaking (%.1f .. %.1f px aside)" % [lo, hi]]
	return []


## Standing still its body stays laid out behind it (the trail moves only as the head does), not heaped on its head.
static func _still() -> Array:
	var w := _scene(Build.basic(), [Vector2(150, 0)], "imugi")
	var e = w.enemies[0]
	e.dummy = true
	var before: Vector2 = e.parts()[-1][0]
	_run(w, 120)
	var tail: Vector2 = e.parts()[-1][0]
	if tail != before or tail.distance_to(e.pos) < e.T.segments * e.T.spacing * e.T.trail_px * 0.9:
		return ["imugi: standing still its body heaped onto its head (tail %.0f px from it)" % tail.distance_to(e.pos)]
	return []


## Laid out by the field's edge (it came in at the top, or rose beside a wall) its body turns along the edge: every
## point of its path is on the field and a step from the one before, none heaped on another.
static func _laid() -> Array:
	var out := []
	var w := _scene(Build.basic(), [Vector2(150, 0)], "imugi")
	var e = w.enemies[0]
	for row in [[Vector2(480, 60), Vector2.DOWN], [Vector2(900, 500), Vector2.LEFT], [Vector2(30, 52), Vector2(1, 1)], [Vector2(480, 300), Vector2.RIGHT]]:
		e.pos = row[0]
		e.lay(row[1])
		var short := 0
		for i in range(1, e.trail.size()):
			if e.trail[i].distance_to(e.trail[i - 1]) < e.T.trail_px * 0.9:
				short += 1
			if not Config.FIELD.grow(0.01).has_point(e.trail[i]):
				out.append("laid: at %s its body leaves the field (%s)" % [row[0], e.trail[i]])
				break
		if short > 2 or e.trail.size() != e.T.segments * e.T.spacing + 1:
			out.append("laid: at %s heading %s, %d of its path's %d points are heaped" % [row[0], row[1], short, e.trail.size()])
	return out


## The dive goes head first: halfway down the head is under and the tail still out; coming up the head is out first
## and the tail last; the hits are only on what is out.
static func _head_first() -> Array:
	var out := []
	var w := _scene(Build.basic(), [Vector2(200, 0)], "imugi")
	var e = w.enemies[0]
	var a := _start(w, e, "dive")
	var all: int = e.T.segments + 1
	_run(w, a.pre / 2)
	var down: Array = e.parts()
	if down.is_empty() or down.size() >= all or down[0][0] == e.pos:
		out.append("dive: halfway down its head was not under first (%d of %d out)" % [down.size(), all])
	_run(w, a.telegraph - a.pre / 2 + 1)
	var up: Array = e.parts()
	if up.is_empty() or up[0][0] != e.pos or up.size() >= all:
		out.append("dive: coming up its head was not out first (%d of %d out)" % [up.size(), all])
	_run(w, a.steps - a.telegraph + 30) # (his being hit holds the fight a moment)
	if e.parts().size() != all:
		out.append("dive: risen, its whole body was not out (%d of %d)" % [e.parts().size(), all])
	return out


## 이무기's jet down its line, and its coil: a ring round him that stays and hurts while crossed.
static func _jet_coil() -> Array:
	var out := []
	var w := _scene(Build.basic(), [Vector2(200, 0)], "imugi")
	var a := _start(w, w.enemies[0], "jet")
	_run(w, a.telegraph)
	if w.player.hp != Config.PLAYER.hp - 1:
		out.append("jet: in its line he was not hit")
	var c := _scene(Build.basic(), [Vector2(150, 0)], "imugi")
	var row := _start(c, c.enemies[0], "coil")
	_run(c, row.telegraph)
	if c.player.hp != Config.PLAYER.hp:
		out.append("coil: in the middle of the ring he was hit")
	if c.hazards.filter(func(h): return h.what == "coil").size() != 1:
		return out + ["coil: no ring stayed on the ground"]
	c.enemies = []
	c.player.invuln = 0
	var to_band: float = Config.ENEMIES.imugi.attacks[2].radius * 0.9
	c.player.pos += Vector2(0, to_band)
	_run(c, 2)
	if c.player.hp == Config.PLAYER.hp:
		out.append("coil: on the ring's band he was not hurt")
	return out


## 이무기's body: a blow on a segment behind its head hurts it.
static func _segments_hit() -> Array:
	var w := _scene(Build.basic(), [Vector2(150, 0)], "imugi")
	var e = w.enemies[0]
	e.dummy = true
	for i in e.trail.size():
		e.trail[i] = e.pos + Vector2(0, -2.0 * i)
	var tail: Array = e.parts()[-1]
	if e.near(tail[0], 1.0) == false or tail[0].distance_to(e.pos) < 40.0:
		return ["imugi: its segments do not trail behind the head"]
	if not e.near(tail[0] + Vector2(tail[1] + 2.0, 0), 3.0):
		return ["imugi: a blow touching its tail missed"]
	return []


# --- 쇠부리터 ---------------------------------------------------------------------------------------------------

## 쇠도깨비's spin: scrap flies out along count lines round it.
static func _spin() -> Array:
	var out := []
	var T: Dictionary = Config.ENEMIES.soe
	var w := _scene(Build.basic(), [Vector2(-100, 0)], "soe")
	var a := _start(w, w.enemies[0], "spin")
	if w.enemies[0].warns.size() != T.attacks[0].count:
		out.append("spin: %d lines, not %d" % [w.enemies[0].warns.size(), T.attacks[0].count])
	_run(w, a.telegraph)
	if w.player.hp != Config.PLAYER.hp - 1:
		out.append("spin: on a line he was not hit")
	return out


## 풀무 귀신's gust: in its cone he is blown back, unhurt.
static func _blow() -> Array:
	var w := _scene(Build.basic(), [Vector2(100, 0)], "pul")
	var a := _start(w, w.enemies[0], "blow")
	_run(w, a.telegraph)
	var out := []
	if w.player.hp != Config.PLAYER.hp:
		out.append("blow: the gust hurt him")
	if w.player.shove.x >= -10.0:
		out.append("blow: he was not blown away from it")
	return out


## 풀무 귀신 hardens the enemies near it: for harden steps they take hard of what they took.
static func _harden() -> Array:
	var out := []
	var w := _scene(Build.basic(), [Vector2(150, 0), Vector2(150, 40), Vector2(-250, 0)], "pul")
	w.enemies[1] = Enemy.new(w.player.pos + Vector2(150, 40), 2, "dokkaebi")
	w.enemies[2] = Enemy.new(w.player.pos + Vector2(-250, 0), 3, "dokkaebi")
	w.enemies[1].dummy = true
	w.enemies[2].dummy = true
	var a := _start(w, w.enemies[0], "harden")
	_run(w, a.telegraph)
	if w.enemies[1].hard_now() != Config.ENEMIES.dokkaebi.hard * a.hard:
		out.append("harden: one beside it was not hardened")
	if w.enemies[2].hard_now() != Config.ENEMIES.dokkaebi.hard:
		out.append("harden: one far off was hardened")
	w.enemies[0].dummy = true
	var left: int = w.enemies[1].hardened
	_run(w, left + 1)
	if w.enemies[1].hardened > 0:
		out.append("harden: it did not wear off")
	return out


## 거대 불가사리's armour: while a layer is on, a cut does layer_take of itself, fire or pierce all; a broken layer
## drops scraps; he picks one up by walking over it.
static func _layers() -> Array:
	var out := []
	var T: Dictionary = Config.ENEMIES.gb
	var w := _scene(Build.basic(), [Vector2(40, 0)], "gb")
	var e = w.enemies[0]
	e.dummy = true
	var s: Dictionary = w.player.skills[0].duplicate()
	s.spirit = ""
	w.strike(e, 2.0, s, w.player.pos, 0.0, "hit")
	if not is_equal_approx(e.layer_hp, T.layer_hp - 2.0 * T.layer_take) or e.hp != e.max_hp:
		out.append("gb: a plain cut on its armour did %.2f to it, not %.2f" % [T.layer_hp - e.layer_hp, 2.0 * T.layer_take])
	var p: Dictionary = s.duplicate()
	p.pierce = true
	e.layer_hp = T.layer_hp
	w.strike(e, 2.0, p, w.player.pos, 0.0, "hit")
	if not is_equal_approx(e.layer_hp, T.layer_hp - 2.0):
		out.append("gb: a pierce blow on its armour did %.2f, not all of it" % (T.layer_hp - e.layer_hp))
	w.strike(e, T.layer_hp * 3.0, p, w.player.pos, 0.0, "hit")
	if e.layers != T.layers - 1 or w.scraps.size() != T.scraps:
		out.append("gb: a broken layer left %d layers and %d scraps" % [e.layers, w.scraps.size()])
	var n := w.scraps.size()
	w.player.pos = w.scraps[0]
	_run(w, 12)
	if w.scraps.size() != n - 1:
		out.append("gb: walking over a scrap, he did not pick it up")
	return out


## 거대 불가사리 eats a scrap within eat_reach to grow a layer back.
static func _eat() -> Array:
	var w := _scene(Build.basic(), [Vector2(200, 0)], "gb")
	var e = w.enemies[0]
	e.layers = 1
	w.scraps = [e.pos + Vector2(10, 0)]
	var a := _start(w, e, "eat")
	_run(w, a.telegraph)
	if e.layers != 2 or not w.scraps.is_empty():
		return ["gb: eating a scrap beside it left %d layers, %d scraps" % [e.layers, w.scraps.size()]]
	return []


## 불가사리's body is sized from its drawing (art A6 redraws it at 40 px).
static func _size() -> Array:
	var T: Dictionary = Config.ENEMIES.bulgasari
	var want: float = T.radius * Sprites.image(T.size_from).get_width() / 32.0
	if not is_equal_approx(Enemy.size_radius(T), want):
		return ["gsr: its radius is %.1f, not %.1f from its %d px drawing" % [Enemy.size_radius(T), want, Sprites.image(T.size_from).get_width()]]
	return []


# --- Places ----------------------------------------------------------------------------------------------------

## The tiers: a harder place's enemies come with more hp and closer together.
static func _tiers() -> Array:
	var out := []
	var one := World.new(3, Build.basic(), true, { "place": "sutgamagol" })
	var two := World.new(3, Build.basic(), true, { "place": "mulangae" })
	var three := World.new(3, Build.basic(), true, { "place": "soebu" })
	if [one.tier().hp, two.tier().hp, three.tier().hp] != [Config.TIERS[1].hp, Config.TIERS[2].hp, Config.TIERS[3].hp]:
		out.append("tiers: the places are not tiers 1, 2, 3")
	for w in [one, three]:
		w.enemies = []
		w.plan = [{ "at": 0.0, "pos": Vector2(100, 100), "kind": "dokkaebi", "elite": false }]
		w._spawn()
	var e1 = one.enemies[0]
	var e3 = three.enemies[0]
	if not is_equal_approx(e3.max_hp, e1.max_hp * Config.TIERS[3].hp / Config.TIERS[1].hp):
		out.append("tiers: a tier 3 enemy has %.1f hp to tier 1's %.1f" % [e3.max_hp, e1.max_hp])
	var p1: Array = World.new(3, Build.basic(), true, { "place": "sutgamagol" }).plan
	var p3: Array = World.new(3, Build.basic(), true, { "place": "soebu" }).plan
	if p3.size() < 2 or p1.size() < 2 or (p3[-1].at - p3[0].at) / (p3.size() - 1) >= (p1[-1].at - p1[0].at) / (p1.size() - 1):
		out.append("tiers: tier 3's wave is not closer together")
	return out


## Each new place: its segments end in its boss, its elite comes, and it can be picked.
static func _places() -> Array:
	var out := []
	for place in ["mulangae", "soebu"]:
		var segs: Array = Config.EXPEDITIONS[place]
		if segs.size() != 5 or segs[4].boss == "":
			out.append("%s: not five segments ending in a boss" % place)
		if not Config.PLACE_LIST[place].open:
			out.append("%s: it cannot be picked" % place)
	if Config.EXPEDITIONS.mulangae[4].boss != "imugi" or Config.EXPEDITIONS.soebu[4].boss != "gb":
		out.append("places: the bosses are not 이무기 and 거대 불가사리")
	return out


# --- The support character -------------------------------------------------------------------------------------

static func _with_ally(main := "swordsman", support := "archer", at: Array = [], kind := "dokkaebi") -> World:
	return _scene(Build.basic(main), at, kind, { "support": { "character": support, "slot": {} } })


## It follows him, goes for what is near and attacks it by itself.
static func _ally() -> Array:
	var out := []
	var w := _with_ally()
	if w.ally == null or w.ally.character != "archer" or w.ally.max_hp != Config.SUPPORT.hp:
		return ["ally: no support character with its hp"]
	_run(w, 200, _frame([], 0))
	if w.ally.pos.distance_to(w.player.pos) > Config.SUPPORT.follow + 30.0:
		out.append("ally: it did not keep up with him")
	var f := _with_ally("swordsman", "archer", [Vector2(160, 0)])
	f.enemies[0].dummy = true
	_run(f, 240)
	if f.enemies[0].hp >= f.enemies[0].max_hp and f.dealt == 0.0:
		out.append("ally: it did not attack an enemy near him")
	if f.player.skills[1].is_empty() == false and f.ally.skills.size() > 1 and f.ally.skills[1].get("which", "") == "skill":
		pass
	return out


## Falling, it lies 15 s, then gets up beside him with its hp back.
static func _ally_down() -> Array:
	var out := []
	var w := _with_ally()
	for i in Config.SUPPORT.hp:
		w.ally.invuln = 0
		w._hurt_ally(w.ally.pos + Vector2(10, 0))
	if w.ally_down != Config.SUPPORT.down:
		return ["ally: falling, it lies %d steps, not %d" % [w.ally_down, Config.SUPPORT.down]]
	_run(w, Config.SUPPORT.down - 1)
	if w.ally_down != 1:
		out.append("ally: it got up early")
	_run(w, 1)
	if w.ally_down != 0 or w.ally.hp != Config.SUPPORT.hp:
		out.append("ally: it did not get up after 15 s with its hp back")
	return out


## The support cards: offered only with a support character; 든든한 동료 7 s, 손발 맞추기 quicker, 따라 하기 attacks.
static func _ally_cards() -> Array:
	var out := []
	var alone := _scene(Build.basic(), [])
	var w := _with_ally()
	for id in ["in_step", "copycat", "steady_friend"]:
		if alone.can_offer(id):
			out.append("ally cards: %s offered without a support character" % id)
		if not w.can_offer(id):
			out.append("ally cards: %s not offered with one" % id)
	var was: int = w.ally.skills[0].steps
	w.take("in_step")
	if w.ally.skills[0].steps >= was:
		out.append("ally cards: 손발 맞추기 did not quicken its attack")
	w.take("steady_friend")
	for i in Config.SUPPORT.hp:
		w.ally.invuln = 0
		w._hurt_ally(w.ally.pos + Vector2(10, 0))
	if w.ally_down != roundi(7.0 / Config.STEP):
		out.append("ally cards: with 든든한 동료 it lies %d steps, not 7 s" % w.ally_down)
	var c := _with_ally()
	c.take("copycat")
	c.started(c.player, c.player.skills[1])
	if not c.ally.copy_now:
		out.append("ally cards: 따라 하기 did not make it attack with his skill")
	return out


## The co-op resonances: set off by the support's first attack; 엄호 (it goes for what he cut), 호위 (it keeps close).
static func _coops() -> Array:
	var out := []
	for k in Config.COOPS:
		var pair: PackedStringArray = k.split("/")
		var w := _with_ally(pair[0], pair[1])
		if w.coop().is_empty():
			out.append("coop %s: not set" % k)
		w.started(w.ally, w.ally.skills[0])
		if not w.resonated.has("coop:" + k):
			out.append("coop %s: the support's attack did not set it off" % k)
	var none := _with_ally("archer", "swordsman")
	if not none.coop().is_empty():
		out.append("coop: archer + swordsman has one")
	var g := _with_ally("dosa", "swordsman")
	if g.ally.skills[0].push <= Config.CHARACTERS.swordsman.main.get("push", 0.0) and Config.CHARACTERS.swordsman.main.has("push"):
		out.append("coop 호위: the swordsman does not push harder")
	return out


# --- Resonances ------------------------------------------------------------------------------------------------

## A build with the resonance key's parts in the slot it names.
static func _res_build(key: String) -> Dictionary:
	var parts: PackedStringArray = key.split("/")
	var slot := _slot(parts[1], parts[2])
	if Config.RESONANCES[key].get("slot", "main") == "skill":
		return _b(parts[0], {}, slot)
	return _b(parts[0], slot)


## 들불: a sweep leaves a burning patch that hurts enemies over time.
static func _fire_trail() -> Array:
	var w := _scene(_res_build("swordsman/fan/fire"), [])
	if w.player.skills[0].resonance != "swordsman/fan/fire":
		return ["fire_trail: the resonance was not set on the main attack"]
	_run(w, 30, _frame(["attack"]))
	if w.zones.filter(func(z): return z.what == "fire_trail").is_empty():
		return ["fire_trail: a sweep left no burning patch"]
	if not w.resonated.has("swordsman/fan/fire"):
		return ["fire_trail: it was not counted as set off"]
	return []


## 솔바람 검: a sweep flies on as a piercing blade that hits what is out of reach.
static func _blade() -> Array:
	var w := _scene(_res_build("swordsman/bell/wood"), [Vector2(150, 0)])
	w.enemies[0].dummy = true
	_run(w, 50, _frame(["attack"]))
	if w.dealt == 0.0:
		return ["blade: an enemy 150 px off was not hit by the wind blade"]
	return []


## 쇠그물: the metal between two arrows of a volley cuts an enemy between them.
static func _net() -> Array:
	var with := _scene(_res_build("archer/norigae/metal"), [Vector2(120, 0)])
	var without := _scene(_res_build("archer/norigae/metal"), [Vector2(120, 0)], "dokkaebi", { "no_resonance": true })
	for w in [with, without]:
		w.enemies[0].dummy = true
		_run(w, 60, _frame(["attack"]))
	if with.dealt <= without.dealt:
		return ["net: 쇠그물 did no more than the plain arrows (%.2f to %.2f)" % [with.dealt, without.dealt]]
	return []


## 얼음살: an enemy the arrow goes through freezes.
static func _ice() -> Array:
	var w := _scene(_res_build("archer/knife/water"), [Vector2(80, 0), Vector2(160, 0)])
	for e in w.enemies:
		e.dummy = true
	for i in 60:
		w.step(_frame(["attack"]))
		if w.enemies[0].frozen > 0:
			return []
	return ["ice: an enemy the arrow went through did not freeze"]


## 소용돌이: the dosa's seal draws enemies toward its middle.
static func _whirl() -> Array:
	var w := _scene(_res_build("dosa/fan/water"), [Vector2(100, 30)])
	var e = w.enemies[0]
	e.dummy = true
	if w.player.skills[1].get("pull", 0.0) <= 0.0:
		return ["whirl: the resonance is not on the skill slot"]
	w.step(_frame([], -1, ["skill"]))
	_run(w, 25)
	var z: Array = w.zones.filter(func(z): return z.spec.has("pull"))
	if z.is_empty():
		return ["whirl: the skill laid no seal"]
	e.pos = z[0].pos + Vector2(z[0].radius * 0.7, 0.0)
	var d0: float = e.pos.distance_to(z[0].pos)
	_run(w, 30)
	if e.pos.distance_to(z[0].pos) >= d0 - 1.0:
		return ["whirl: the seal did not draw the enemy in"]
	return []


## 불비: the dosa's main attack drops several fireballs in place of a seal.
static func _fireballs() -> Array:
	var w := _scene(_res_build("dosa/norigae/fire"), [Vector2(120, 0)])
	var s: Dictionary = w.player.skills[0]
	if s.kind != "rain" or not s.get("fireball", false):
		return ["fireballs: 불비 did not turn the main attack into falling fire"]
	_run(w, 40, _frame(["attack"]))
	if w.rains.size() + w.zones.size() == 0 and w.dealt == 0.0:
		return ["fireballs: nothing fell"]
	return []


## Brought home, a resonance set off the first time gives 인연 50 and goes in the codex; the second time nothing.
static func _resonance_home() -> Array:
	var out := []
	var p := Profile.new(1)
	var w := World.new(1, p.build(), true, p.world_options())
	w.resonated = { "swordsman/fan/fire": true }
	w.phase = "dead"
	var r: Dictionary = p.return_from(w)
	if r.parts.resonance != Config.INYEON.resonance or not p.codex.resonance.has("swordsman/fan/fire"):
		out.append("resonance: the first one brought home gave %d 인연" % r.parts.resonance)
	var w2 := World.new(2, p.build(), true, p.world_options())
	w2.resonated = { "swordsman/fan/fire": true }
	w2.phase = "dead"
	if p.return_from(w2).parts.resonance != 0:
		out.append("resonance: the same one again gave 인연")
	return out


# --- The inn ---------------------------------------------------------------------------------------------------

## A spirit is released for 인연 3; one in a slot is not.
static func _release() -> Array:
	var out := []
	var p := Profile.new(1)
	var a: Dictionary = p.add({ "type": "spirit", "kind": "fire", "level": 1, "trait": "" })
	var b: Dictionary = p.add({ "type": "spirit", "kind": "water", "level": 1, "trait": "" })
	p.loadout.slots[0].spirit = b.id
	var had: int = p.inyeon
	if not p.release(a.id) or p.item(a.id) != null or p.inyeon != had + Config.LOOT.release:
		out.append("release: a spirit was not released for %d" % Config.LOOT.release)
	if p.can_release(b.id) or p.release(b.id):
		out.append("release: a spirit in a slot was released")
	return out


## The bag's filter (spirits, gear, a kind) and sort (new, kind, level).
static func _bag_sort() -> Array:
	var out := []
	var m := Menu.new()
	var p := Profile.new(1)
	p.add({ "type": "spirit", "kind": "fire", "level": 1, "trait": "" })
	p.add({ "type": "gear", "kind": "fan", "option": "", "grade": 0.2 })
	p.add({ "type": "spirit", "kind": "water", "level": 2, "trait": "" })
	m.profile = p
	m.bag_filter = "spirit"
	if m.shown_bag().size() != 2 or m.shown_bag().any(func(it): return it.type != "spirit"):
		out.append("bag: the spirit filter shows %d" % m.shown_bag().size())
	m.bag_kind = "water"
	if m.shown_bag().size() != 1 or m.shown_bag()[0].kind != "water":
		out.append("bag: the kind filter did not leave the water spirit")
	m.bag_filter = "all"
	m.bag_kind = ""
	m.bag_sort = "level"
	if m.shown_bag()[0].kind != "water":
		out.append("bag: sorted by level, the Lv2 spirit is not first")
	m.bag_sort = "new"
	if m.shown_bag()[0].id != p.bag.back().id:
		out.append("bag: sorted new, the newest is not first")
	m.free()
	return out


## The prep screen's resonance box: complete, 재료 n/3, and the co-op.
static func _prep_status() -> Array:
	var out := []
	var p := Profile.new(1)
	var fan: Dictionary = p.add({ "type": "gear", "kind": "fan", "option": "", "grade": 0.5 })
	var fire: Dictionary = p.add({ "type": "spirit", "kind": "fire", "level": 1, "trait": "" })
	p.loadout.character = "swordsman"
	p.loadout.slots[0].gear = fan.id
	var st: Array = p.resonance_status()
	if st[0].key != "swordsman/fan/fire" or st[0].have != 2 or st[0].done:
		out.append("prep: two of 들불's parts do not show 재료 2/3")
	p.loadout.slots[0].spirit = fire.id
	st = p.resonance_status()
	if not st[0].done:
		out.append("prep: all of 들불's parts do not show it complete")
	p.loadout.support = "archer"
	if not p.resonance_status().back().key.begins_with("coop:"):
		out.append("prep: the swordsman with the archer shows no co-op")
	return out
