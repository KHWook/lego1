## The simulation: one expedition (docs/CONCEPT.md, 원정의 구조). Pure data (S1): no nodes, no engine input, no clock.
## Same seed + same inputs = same game, step for step (tools/replay_test.gd holds us to it).
##
## phase: "fight", "pick" (time stands still while a card is chosen: on killing the segment's elite and at its end),
## "choice" (the first boss is down: pick_1 goes home, "won"; pick_2 goes deeper, into 저승 어귀: deep, three more
## segments and 저승차사), then "won" (the last boss is down) or "dead" (he fell). Time goes on in both endings, so the motions finish.
## segment counts from 0 to segs().size() - 1 (the place's, Config.EXPEDITIONS); each draws its wave from the seed when
## it begins, its place's tier on top (Config.TIERS): plan holds
## { at, pos, kind } for each enemy to come, the elite among them; the last segment's boss comes when its wave has.
## freeze is hit-stop (Config.FREEZE): while it counts down, a step only keeps the presses for the step after.
## What his skills leave in the field: shots, rains, seals and thorn patches (zones). What the enemies leave: coals in
## flight (coals) and burning patches (hazards) that hurt him while he stands in them. Every blow of his goes through
## strike(): the cards, the gear option, the spirit's damage and effect, the place's affinity, 상극, hardness.
## cards: the cards he holds, id -> level (Config.CARDS); offer: the cards on the table while picking.
##
## events is how the world tells whoever shows it what happened in the last step. The rules only add to it and
## never read it (E1). Kinds: "swing" and "roll" { pos, dir } when he starts one, "dash" { pos, dir } when a rush sets
## off, "shot" { pos, dir } when a shot flies; "hit" { pos, dir, what, element } for a blow that lands on an enemy and
## "kill" { pos, dir, element } for one that kills; "burst" { pos, radius, element } where something bursts,
## "rain" { pos, radius } where a rain lands, "seal" { pos } where a seal is laid, "chain" { from, to } for a metal
## chain, "freeze" { pos } and "thaw" { pos }; "telegraph" { pos, steps, enemy } when an enemy begins an attack (its
## blow lands after steps), "smash" { pos, radius } where an enemy's blow lands, "throw" { from, to } when a coal
## leaves a hand, "fire" { pos } where a patch starts burning; "hurt" { pos, dir } when he is hit, "healed"
## { pos, amount }; "spawn" { pos, kind }, "elite" { pos } and "boss" { pos } when such an enemy comes; "offer"
## { why } when cards are put on the table, "took" { id } when one is taken; "segment" { index } when one begins;
## "shield" { pos } when 부적 방패 takes a hit;
## "drop" { pos, type, kind } when something falls (World.loot); "fell" { pos } when he falls and "won" {} when the boss
## is down; "choice" {} when the first boss is down and "deeper" {} when he goes on; "scatter" { pos } when a 혼 is
## struck and "revive" { pos, kind } when one gets up again; "mark" { pos } when 저승차사 writes his name and
## "grab" { pos, from } when a hand or a chain takes hold of him, "chasa_chain" { pos } when 저승차사 throws its chain and
## "mark_land" { pos } when its name lands on him.
extends RefCounted

const Config := preload("res://src/sim/config.gd")
const SimRng := preload("res://src/sim/rng.gd")
const Player := preload("res://src/sim/player.gd")
const Enemy := preload("res://src/sim/enemy.gd")
const Build := preload("res://src/sim/build.gd")
const InputFrame := preload("res://src/sim/input_frame.gd")
const W := Config.WAVE
const P := Config.PICKS
const Profile := preload("res://src/sim/profile.gd")
const Field := preload("res://src/sim/field.gd")
const Ally := preload("res://src/sim/ally.gd")
const Skill := preload("res://src/sim/skill.gd")
const GUARD_REACH := 70.0 # 금강: how far round him the block throws enemies back
const GUARD_PUSH := 260.0
const SCRAP_SPREAD := 95.0 # how far from 거대 불가사리 the scraps of a broken layer fall (past its eating reach: it must walk to them; art-11.md made it bigger)
const SCRAP_PICK := 16.0 # how close he walks to a scrap to pick it up
const FLY_STEPS := 14 # steps a spray, a jet, a gust or a 쇠도깨비's scraps show flying
const SCATTER_STEPS := 11 # a struck 혼 shows scattering (hon_scatter: 3 + 3 + 5)

var seed_value: int
var build: Dictionary
var cards_on := true # false: no cards are offered (the balance tool's run without cards)
var options: Dictionary # from the profile (Profile.world_options): drop_seed, cap, cards_open, place
var drop_rng # the drops' own stream (from the profile's drop seed), apart from the fight's rng
var loot: Array = [] # what has fallen this expedition (Profile.draw_item), carried home by Profile.return_from
var passed := 0 # segments passed, for 인연
var deep := false # gone on into 저승 어귀 after the first boss (Config.DEEP)
var deep_passed := 0 # of its segments passed (its boss among them), for 인연 x Config.INYEON.deep
var bosses := 0 # bosses downed: the place's, then 저승차사
var marks: Array = [] # 저승차사's names written: { left, damage, radius }; each lands on him when left runs out
var _deep_segs: Array = []
var props: Array = [] # the segment's objects (맵 상호작용: Config.OBJECTS, Field.layout): bodies blows strike, not enemies
var used := {} # object kind -> how often it answered a blow (or was stood on), for --balance
var shards := 0 # 혼불 조각 from 장독, for 인연 (Config.SHARD)
var shrine_used := false # the 성황당 돌탑 has given its blessing this expedition
var puddles: Array = [] # the 물독's water on the ground: { pos, radius, left, douse }
var boss_at := -1.0 # time the boss came, and fell (for --balance's kill times)
var boss_down := -1.0
var boss_times := {} # boss kind -> seconds from its coming to its fall
var met := {} # the kinds downed this expedition (the codex's yokai)
var ally = null # the support character (a Player driven by src/sim/ally.gd), or null
var ally_down := 0 # steps until it gets up again
var resonated := {} # the resonances (and co-op resonances) set off this expedition, for 인연 and the codex
var volleys := 0 # shots fired together share a number (쇠그물 joins them)
var netted := {} # "volley/enemy id": what 쇠그물 has already cut
var rng
var phase := "fight"
var segment := 0
var seg_time := 0.0 # seconds into this segment's wave; stands still during hit-stop and picking
var time := 0.0 # seconds into the expedition, the same way
var steps := 0 # every step, frozen ones too
var ticks := 0 # steps that ran (not frozen, not picking): what rains, seals and coals count by
var schedule: Array = [] # [{ "at": time, "fn": Callable }]: things that happen later (D3)
var player
var enemies: Array = []
var plan: Array = [] # enemies still to come this segment: { at, pos, kind, elite }, soonest first
var boss_due := false # the last segment's boss is yet to come
var came := 0 # how many have come, the whole expedition
var kills := 0
var dealt := 0.0 # all the damage his skills have done (the variety tool reads it)
var held := 0.0 # enemy-seconds his effects have held enemies (frozen, rooted, reeling, slowed by its share)
var vigor_kills := [0, 0] # kills toward each slot's next 생기 heal
var forest_kills := 0 # kills toward the next heal of the trait 숲기운
var freeze := 0
var kept := {} # presses made during hit-stop, for the next step that runs
var shots: Array = [] # { pos, dir, speed, left, radius, spec, hit, done, mult }
var rains: Array = [] # { pos, radius, at (ticks), spec }
var zones: Array = [] # seals, thorn patches, rolled ground: { pos, shape, radius, length, width, dir, left, tick, next, damage, spec, what }
var coals: Array = [] # thrown coals: { from, to, at (ticks it lands), flight, radius, damage, burn }
var hazards: Array = [] # burning patches: { shape, pos, dir, radius, inner, length, width, left, what }
var scraps: Array = [] # 거대 불가사리's armour on the ground (positions): it eats them to grow a layer back
var flying: Array = [] # what is drawn flying for a moment (쇠도깨비's scraps): { from, dir, length, left, total }
var cards := {} # id -> level
var filled := {} # filler id -> how many taken (Config.FILLERS)
var offer: Array = []
var offer_why := "" # "elite" or "segment"
var rerolls: int = P.rerolls
var taken: Array = [] # card ids taken, in order (fillers too), for the result screen
var events: Array = [] # what happened in the last step; see the top of this file


func _init(seed_value_: int = 1, build_: Dictionary = {}, cards_on_ := true, options_: Dictionary = {}) -> void:
	options = { "drop_seed": seed_value_, "cap": Config.STARTING.spirit_cap, "cards_open": [], "place": Config.PLACE,
		"support": {}, "no_resonance": false }
	options.merge(options_, true)
	seed_value = seed_value_
	build = build_ if not build_.is_empty() else Build.basic()
	cards_on = cards_on_
	reset()


func reset() -> void:
	rng = SimRng.new(seed_value)
	phase = "fight"
	time = 0.0
	steps = 0
	ticks = 0
	schedule = []
	events = []
	came = 0
	kills = 0
	dealt = 0.0
	held = 0.0
	vigor_kills = [0, 0]
	forest_kills = 0
	freeze = 0
	kept = {}
	cards = {}
	filled = {}
	offer = []
	rerolls = P.rerolls
	taken = []
	loot = []
	passed = 0
	drop_rng = SimRng.new(options.drop_seed)
	resonated = {}
	player = Player.new(build, Config.PLAYER)
	if options.no_resonance:
		player.resonances = {}
		player.refit({}, {})
	ally = null
	ally_down = 0
	if not options.support.is_empty():
		var ab := Build.basic(options.support.character)
		ab.slots[0].merge(options.support.get("slot", {}), true)
		ally = Player.new(ab, Config.PLAYER)
		ally.is_ally = true
		ally.pos = player.pos + Config.SUPPORT.start
		_fit_ally()
	begin_segment(0)


## The segments of this expedition's place (Config.EXPEDITIONS).
func segs() -> Array:
	if deep:
		return deep_segs()
	return Config.EXPEDITIONS[options.place]


## 저승 어귀's segments for this place (Config.DEEP): the place's last segment's yokai with 어둑시니 among them, its
## elite.
func deep_segs() -> Array:
	if _deep_segs.is_empty():
		var last: Dictionary = Config.EXPEDITIONS[options.place].back()
		for row in Config.DEEP:
			var seg: Dictionary = row.duplicate(true)
			var mix := {}
			for k in last.mix:
				mix[k] = last.mix[k] * (1.0 - row.eod)
			mix["eod"] = row.eod
			seg["mix"] = mix
			seg["elite"] = last.elite
			_deep_segs.append(seg)
	return _deep_segs


## The place whose ground he stands on: 저승 어귀's once deep.
func ground_place() -> String:
	return "jeo" if deep else options.place


## What this expedition's place's tier does to its waves (Config.TIERS).
func tier() -> Dictionary:
	return Config.TIERS[Config.PLACES[ground_place()].tier]


## Starts segment i: the field cleared of what was left, its wave drawn from the seed.
func begin_segment(i: int) -> void:
	segment = i
	seg_time = 0.0
	enemies = []
	shots = []
	rains = []
	zones = []
	coals = []
	hazards = []
	scraps = []
	flying = []
	var seg: Dictionary = segs()[i]
	plan = wave_plan(seg)
	props = []
	var placed: Array = Field.layout(ground_place(), seed_value, i + (100 if deep else 0))
	for k in placed.size():
		if placed[k].kind == "shrine" and shrine_used:
			continue
		var o := Enemy.new(placed[k].pos, 1000 + k, placed[k].kind)
		o.state = "ready"
		props.append(o)
	if seg.boss != "": # 보스전의 지형: the boss's ground in the middle (Field.arena)
		var arena: Array = Field.arena(ground_place(), seed_value + (100 if deep else 0))
		for k in arena.size():
			var a := Enemy.new(arena[k].pos, 1100 + k, arena[k].kind)
			a.state = "ready"
			a.solid = arena[k].solid
			props.append(a)
	puddles = []
	boss_due = seg.boss != ""
	phase = "fight"
	tell("segment", { "index": i })


## The wave a segment brings: when, where and what each enemy is (Config.EXPEDITIONS, WAVE), its elite among them.
func wave_plan(seg: Dictionary) -> Array:
	var out := []
	var at: float = W.first
	while at < seg.length:
		var kind := _kind(seg.mix)
		var pos := _edge_point()
		var count: int = W.pack if kind == "bul" else 1
		for k in count:
			out.append({ "at": at, "pos": (pos + Vector2.from_angle(TAU * k / count) * W.pack_spread * (1 if count > 1 else 0)).clamp(Config.FIELD.position, Config.FIELD.end), "kind": kind, "elite": false })
		var gap: float = lerpf(seg.gap[0], seg.gap[1], at / seg.length) * tier().gap
		at += gap * rng.range_f(1.0 - W.jitter, 1.0 + W.jitter)
	if seg.elite != "":
		out.append({ "at": seg.length * W.elite_at, "pos": _edge_point(), "kind": seg.elite, "elite": true })
		out.sort_custom(func(a, b): return a.at < b.at)
	return out


## A kind drawn from a mix, by its weights.
func _kind(mix: Dictionary) -> String:
	var total := 0.0
	for k in mix:
		total += mix[k]
	var roll: float = rng.next() * total
	for k in mix:
		roll -= mix[k]
		if roll < 0.0:
			return k
	return mix.keys().back()


## A point just inside one of the field's four edges, drawn from the rng.
func _edge_point() -> Vector2:
	var f := Config.FIELD.grow(-W.edge)
	var along: float = rng.next()
	match rng.index(4):
		0:
			return Vector2(lerpf(f.position.x, f.end.x, along), f.position.y)
		1:
			return Vector2(lerpf(f.position.x, f.end.x, along), f.end.y)
		2:
			return Vector2(f.position.x, lerpf(f.position.y, f.end.y, along))
	return Vector2(f.end.x, lerpf(f.position.y, f.end.y, along))


## Run fn after delay seconds. Never use engine timers in the simulation.
func later(delay: float, fn: Callable) -> void:
	schedule.append({ "at": time + delay, "fn": fn })


func tell(kind: String, what: Dictionary) -> void:
	what["kind"] = kind
	events.append(what)


func step(inp) -> void:
	steps += 1
	events = []
	if freeze > 0:
		freeze -= 1
		kept.merge(inp.pressed)
		return
	if not kept.is_empty():
		var f := InputFrame.new()
		f.held = inp.held
		f.stick = inp.stick
		f.pressed = kept
		f.pressed.merge(inp.pressed)
		kept = {}
		inp = f
	if phase == "pick" or phase == "choice":
		_answer(inp)
		return
	ticks += 1
	time += Config.STEP
	if not schedule.is_empty():
		var due := schedule.filter(func(s): return s.at <= time)
		schedule = schedule.filter(func(s): return s.at > time)
		for s in due:
			s.fn.call()
	if phase != "fight":
		if player.dead():
			player.act_t += 1
		return
	seg_time += Config.STEP
	_spawn()
	player.step(self, inp)
	_ally_step()
	_shots()
	_rains()
	_zones()
	_coals()
	for e in enemies:
		if not e.dead:
			e.step(self)
			_bump(e)
			held += _held(e) * Config.STEP
	_hazards()
	_props()
	_marks()
	_hons()
	_scraps()
	_flying()
	enemies = enemies.filter(func(e): return not e.dead)
	if player.dead():
		phase = "dead"
		tell("fell", { "pos": player.pos })
	elif phase == "fight" and plan.is_empty() and not boss_due and enemies.is_empty():
		_segment_over()


## How held an enemy is this step, from 0 to about 1 (the variety tool sums it): frozen or rooted 1; reeling, by how
## hard it was pushed against a plain slash's push (wood pushes harder); slowed, by the share it is slowed.
func _held(e) -> float:
	if e.frozen > 0 or e.root > 0:
		return 1.0
	var reel: float = e.knock.length() / Config.CHARACTERS.swordsman.main.push if e.stagger > 0 else 0.0
	return maxf(reel, e.slow)


func _spawn() -> void:
	var seg: Dictionary = segs()[segment]
	while not plan.is_empty() and plan[0].at <= seg_time and (enemies.size() < seg.alive + tier().alive or plan[0].elite):
		var p: Dictionary = plan.pop_front()
		_come(p.kind, p.pos, seg.hp * tier().hp, p.elite)
	if plan.is_empty() and boss_due:
		boss_due = false
		var b = _come(seg.boss, Vector2(Config.FIELD.get_center().x, Config.FIELD.position.y + maxf(20.0, Config.ENEMIES[seg.boss].get("top", 0.0))), tier().hp, false)
		b.boss = true
		tell("boss", { "pos": b.pos })
		boss_at = time


func _come(kind: String, at: Vector2, hp_mult: float, elite := false):
	came += 1
	var e := Enemy.new(at, came, kind, hp_mult)
	e.elite = elite
	e.underworld = deep and not ["eod", "chasa", "hon"].has(kind) # 저승 물든: faded, and leaves a 혼
	enemies.append(e)
	tell("elite" if elite else "spawn", { "pos": at, "kind": kind })
	return e


## The segment is over: the last one ends the expedition (its boss is down); another brings the herb pouch's heal
## and the card offer, and the next segment once a card is taken.
func _segment_over() -> void:
	if deep:
		deep_passed += 1
	else:
		passed += 1
	_drop(Config.LOOT.drops.segment, player.pos)
	if segment >= segs().size() - 1:
		phase = "won"
		tell("won", {})
		return
	if card("herb_pouch") > 0:
		var amount: int = maxi(1, roundi(player.max_hp * value("herb_pouch")))
		player.heal(amount)
		tell("healed", { "pos": player.pos, "amount": amount })
	if not _offer("segment"):
		begin_segment(segment + 1)


# --- His skills -----------------------------------------------------------------------------------------------

## Where a skill from from facing face goes (docs/CONCEPT.md, 조작): toward the nearest enemy (else object) within range_px and
## Config.AIM.cone of the facing, turned at most Config.AIM.bend from it; the facing itself when there is none.
func aim(from: Vector2, face: Vector2, range_px: float) -> Vector2:
	var best = null
	var best_d := INF
	for e in enemies:
		var to: Vector2 = e.pos - from
		var d := to.length()
		if d < best_d and d <= range_px and d > 0.0 and absf(face.angle_to(to)) <= Config.AIM.cone:
			best = e
			best_d = d
	if best == null: # no enemy in reach: the nearest object that answers a blow (맵 상호작용; enemies always first)
		for o in props:
			var to: Vector2 = o.pos - from
			var d := to.length()
			if o.state == "ready" and o.T.react != "shrine" and d < best_d and d <= range_px and d > 0.0 and absf(face.angle_to(to)) <= Config.AIM.cone:
				best = o
				best_d = d
	if best == null:
		return face
	var turn := clampf(face.angle_to(best.pos - from), -Config.AIM.bend, Config.AIM.bend)
	return face.rotated(turn)


## Whether an enemy's body (radius r at at) is inside the cut of a sweep reaching reach px either side of dir.
static func in_arc(from: Vector2, dir: Vector2, reach: float, half_arc: float, at: Vector2, r: float) -> bool:
	var to: Vector2 = at - from
	var d := to.length()
	if d > reach + r:
		return false
	if d <= r:
		return true
	return absf(dir.angle_to(to)) <= half_arc + asin(minf(1.0, r / d))


## Sweep i of a melee skill cuts, this step: every enemy in it that it has not hit yet (key: which pass of it).
func sweep(p, s: Dictionary, i: int, key = null) -> void:
	var sw: Dictionary = s.sweeps[i]
	var dir: Vector2 = p.aim.rotated(sw.angle)
	var k = key if key != null else i
	if not p.struck.has(k):
		p.struck[k] = []
	for e in targets():
		var c = e.closest(p.pos)
		if not e.dead and c != null and not p.struck[k].has(e) and in_arc(p.pos, dir, sw.reach, sw.half_arc, c[0], c[1]):
			p.struck[k].append(e)
			p.last_struck = e
			strike(e, s.damage * sw.share * p.blow_mult(s), s, p.pos, s.push, "slash")


## Dash i of a rush cuts, this step: every enemy within its radius that it has not hit yet.
func rush(p, s: Dictionary, i: int) -> void:
	if not p.struck.has(i):
		p.struck[i] = []
	for e in targets():
		if not e.dead and not p.struck[i].has(e) and e.near(p.pos, s.radius):
			p.struck[i].append(e)
			p.last_struck = e
			strike(e, s.damage, s, p.pos - p.aim * s.radius, s.push, "dash")


## A circle cut: every enemy within radius of at, for damage, except those in spared.
func burst(at: Vector2, radius: float, damage: float, s: Dictionary, what: String, spared: Array = []) -> void:
	tell("burst", { "pos": at, "radius": radius, "element": s.get("spirit", "") })
	for e in targets():
		if not e.dead and not spared.has(e) and e.near(at, radius):
			strike(e, damage, s, at, s.get("push", 0.0), what)


## The card 끝에서 터짐: a burst at the last enemy a piercing skill went through.
func pierce_end(p, s: Dictionary, last) -> void:
	if card("pierce_burst") > 0 and s.pierce and last != null and not last.dead:
		burst(last.pos, Config.CARDS.pierce_burst.radius, s.damage * value("pierce_burst"), s, "burst", [])


## The card 발도 연계: a free wide cut where a rush ends.
func free_cut(p) -> void:
	var s: Dictionary = p.skills[0]
	tell("burst", { "pos": p.pos, "radius": Config.CARDS.iai_chain.reach, "element": s.get("spirit", "") })
	for e in targets():
		if not e.dead and e.near(p.pos, Config.CARDS.iai_chain.reach):
			strike(e, s.damage * value("iai_chain"), s, p.pos, s.push, "slash")


## A shot skill fires: count shots, spread apart, along his aim.
func fire(p, s: Dictionary) -> void:
	var mult: float = p.blow_mult(s)
	volleys += 1
	for i in s.count:
		var dir: Vector2 = p.aim.rotated((i - (s.count - 1) / 2.0) * s.spread)
		shots.append({ "pos": p.pos + Vector2(0.0, -12.0), "dir": dir, "speed": s.speed, "left": s.range,
			"radius": s.radius, "spec": s, "hit": [], "done": false, "mult": mult, "from": p.pos, "volley": volleys, "who": p })
		tell("shot", { "pos": p.pos, "dir": dir })


func _shots() -> void:
	for sh in shots:
		var s: Dictionary = sh.spec
		var go: float = minf(sh.speed * Config.STEP, sh.left)
		sh.pos += sh.dir * go
		sh.left -= go
		var ground: Vector2 = sh.pos + Vector2(0.0, 12.0) # where on the ground it flies over
		if props.any(func(o): return o.solid and o.near(ground, sh.radius)): # 보스전의 지형: it ends on what is solid (striking it)
			sh.done = true
		var boost: float = 1.5 if card("charm_stack") > 0 and zones.any(func(z): return z.what == "seal" and in_zone(z, ground, 0.0)) else 1.0
		for e in targets():
			if e.dead or sh.hit.has(e) or not e.near(ground, sh.radius):
				continue
			sh.hit.append(e)
			var amount: float = s.damage * sh.mult * _range_bonus(s, sh.from, e.pos)
			strike(e, amount, s, ground - sh.dir * 8.0, s.push, "shot")
			if card("one_more") > 0 and s.character == "archer" and not sh.get("extra", false):
				var next = _nearest(e.pos, Config.CARDS.one_more.range, [e])
				if next != null:
					tell("chain", { "from": e.pos, "to": next.pos })
					strike(next, amount * value("one_more"), s, e.pos, s.push, "shot")
			if s.has("ice_pierce") and s.pierce: # 얼음살: what it goes through freezes (an elite or a boss only slows)
				if e.armored():
					e.slow = maxf(e.slow, Config.ARMOR_ICE_SLOW)
					e.slow_left = maxi(e.slow_left, s.ice_pierce.freeze)
				elif not e.dead:
					e.frozen = maxi(e.frozen, s.ice_pierce.freeze)
			var c := coop()
			if c.has("mark") and sh.get("who") == player and s.character == "archer" and not e.dead and ticks - int(e.get_meta("marked", -99999)) >= c.mark.again:
				e.set_meta("marked", ticks) # 표적 부적: a small seal under what the arrow hit
				var sp: Dictionary = s.duplicate()
				sp.push = 0.0
				zones.append({ "pos": e.pos, "shape": "circle", "radius": c.mark.radius, "length": 0.0, "width": 0.0, "dir": Vector2.RIGHT,
					"left": c.mark.steps, "tick": c.mark.tick, "next": 1, "damage": c.mark.damage, "spec": sp, "what": "seal" })
			if s.pierce and s.get("touch_burst", 0.0) > 0.0:
				burst(ground, s.touch_burst, s.damage * boost, s, "burst", [e])
			if not s.pierce:
				if s.burst > 0.0:
					burst(ground, s.burst, s.burst_damage * boost, s, "burst", [e])
				sh.done = true
				break
		if not sh.done and (sh.left <= 0.0 or not Config.FIELD.grow(16.0).has_point(ground)):
			sh.done = true
			if s.pierce and s.end_burst > 0.0:
				burst(ground, s.end_burst, s.end_damage * boost, s, "burst")
			elif not s.pierce and s.burst > 0.0:
				burst(ground, s.burst, s.burst_damage * boost, s, "burst")
			if s.pierce and not sh.hit.is_empty():
				pierce_end(player, s, sh.hit.back())
				if s.has("ice_pierce"):
					burst(sh.hit.back().pos, s.ice_pierce.radius, s.damage * s.ice_pierce.share, s, "burst", [])
	_net()
	shots = shots.filter(func(sh): return not sh.done)


## The card 거리 재기: more damage the farther the target was from where the arrow left.
func _range_bonus(s: Dictionary, from: Vector2, at: Vector2) -> float:
	if card("range") == 0 or s.character != "archer":
		return 1.0
	var c: Dictionary = Config.CARDS.range
	return 1.0 + value("range") * clampf((from.distance_to(at) - c.near) / (c.far - c.near), 0.0, 1.0)


## The points a rain or a seal falls on: the nearest enemies within reach, as many as count (a seal's three are a
## triangle round the nearest); short of enemies, ahead of him along the aim.
func _targets(p, s: Dictionary) -> Array:
	var near: Array = enemies.filter(func(e): return e.pos.distance_to(p.pos) <= s.reach)
	near.sort_custom(func(a, b): return a.pos.distance_to(p.pos) < b.pos.distance_to(p.pos))
	var centre: Vector2 = near[0].pos if not near.is_empty() else p.pos + p.aim * s.ahead
	if s.count == 1:
		return [centre]
	if s.kind == "seal":
		var out := []
		for i in s.count:
			out.append(centre + Vector2.from_angle(p.aim.angle() + TAU * i / s.count) * s.radius * 1.2)
		return out
	var pts := []
	for i in s.count:
		pts.append(near[i].pos if i < near.size() else centre + p.aim.rotated(TAU * i / s.count) * s.radius * 1.5)
	return pts


## A rain skill looses: marks where it will land, delay steps from now.
func rain(p, s: Dictionary) -> void:
	for at in _targets(p, s):
		rains.append({ "pos": at, "radius": s.radius, "at": ticks + s.delay, "spec": s })


func _rains() -> void:
	for r in rains:
		if ticks >= r.at:
			var s: Dictionary = r.spec
			tell("rain", { "pos": r.pos, "radius": r.radius })
			for e in targets():
				if not e.dead and e.near(r.pos, r.radius):
					strike(e, s.damage, s, r.pos, s.push, "rain")
			if s.thorns > 0:
				zones.append({ "pos": r.pos, "shape": "circle", "radius": r.radius, "length": 0.0, "width": 0.0,
					"dir": Vector2.RIGHT, "left": s.thorns, "tick": s.tick, "next": s.tick, "damage": s.thorn_damage,
					"spec": s, "what": "thorns" })
	rains = rains.filter(func(r): return ticks < r.at)


## A seal skill lays its seals.
func seal(p, s: Dictionary) -> void:
	var pts: Array = [p.pos] if s.shape == "band" else _targets(p, s)
	for at in pts:
		zones.append({ "pos": at, "shape": s.shape, "radius": s.radius, "length": s.length, "width": s.width,
			"dir": p.aim, "left": s.duration, "tick": s.tick, "next": 1, "damage": s.damage, "spec": s, "what": "seal" })
		tell("seal", { "pos": at })


## The card 구른 자리: a patch where he rolled, of his main attack's spirit.
func rolled(p) -> void:
	var c: Dictionary = Config.CARDS.rolled_ground
	var s: Dictionary = p.skills[0].duplicate()
	s.push = 0.0
	zones.append({ "pos": p.pos, "shape": "circle", "radius": c.radius, "length": 0.0, "width": 0.0, "dir": Vector2.RIGHT,
		"left": c.duration, "tick": c.tick, "next": 1, "damage": value("rolled_ground"), "spec": s, "what": "rolled" })


## Whether a point (with r of slack) is in a zone, a warning or a hazard shape: "circle" (radius), "ring" (between
## inner x radius and radius), "line" (length by width from pos along dir), "cone" (radius, 90 degrees along dir).
static func in_shape(z: Dictionary, at: Vector2, r: float) -> bool:
	match z.shape:
		"band", "line":
			var local: Vector2 = (at - z.pos).rotated(-z.dir.angle())
			return local.x >= -r and local.x <= z.length + r and absf(local.y) <= z.width / 2.0 + r
		"ring":
			var d: float = at.distance_to(z.pos)
			return d <= z.radius + r and d >= z.radius * z.inner - r
		"cone":
			var to: Vector2 = at - z.pos
			return to.length() <= z.radius + r and absf(z.dir.angle_to(to)) <= PI / 4.0
	return at.distance_to(z.pos) <= z.radius + r


static func in_zone(z: Dictionary, at: Vector2, r: float) -> bool:
	return in_shape(z, at, r)


func _zones() -> void:
	for z in zones:
		z.left -= 1
		z.next -= 1
		if z.next <= 0:
			z.next = z.tick
			for e in targets():
				if not e.dead and e.parts().any(func(pt): return in_zone(z, pt[0], pt[1])):
					strike(e, z.damage, z.spec, z.pos, 0.0, z.what, false)
		if z.spec.has("pull"): # 소용돌이: the seal draws enemies to its middle
			for e in enemies:
				if not e.dead and not e.armored() and in_zone(z, e.pos, e.radius):
					e.pos = e.pos.move_toward(z.pos, z.spec.pull * Config.STEP)
	zones = zones.filter(func(z): return z.left > 0)


## A blow lands on e: amount, from a skill s, from from_pos, pushing push px/s. The gear option and the spirit's
## damage, the place's affinity, 상극, hardness (pierce ignores it), the card 수 (a frozen one shatters), then the
## spirit's effect and what a kill brings. stops: whether it makes hit-stop and staggers (damage over time does
## neither). chained: a metal chain's blow, which chains no further.
func strike(e, amount: float, s: Dictionary, from_pos: Vector2, push: float, what: String, stops := true, chained := false) -> void:
	if e.dead:
		return
	if e.T.has("react"): # an object answers the blow its own way (World._struck)
		_struck(e, s, stops)
		return
	var d: float = amount * (1.0 + s.get("sharp", 0.0))
	if s.get("finish", 0.0) > 0.0 and e.hp <= e.max_hp * Config.OPTIONS.finish.below:
		d *= 1.0 + s.finish
	if s.get("crit", 0.0) > 0.0 and rng.chance(s.crit):
		d *= Config.OPTIONS.vital.crit
	var spirit: String = s.get("spirit", "")
	if spirit != "":
		var element: String = Config.SPIRITS[spirit].element
		var place: Dictionary = Config.PLACES[options.place]
		if element == place.strong and e.T.element != "":
			d *= place.resist
		elif element == place.weak and e.T.element != "":
			d *= place.suffer
		if s.trait == "hunter" and Config.BEATS.get(element, "") == e.T.element:
			d *= Config.TRAITS.hunter.damage
	if card("first_strike") > 0 and e.hp >= e.max_hp:
		d *= 1.0 + value("first_strike")
	if card("counter_element") > 0 and spirit != "" and Config.BEATS.get(Config.SPIRITS[spirit].element, "") == e.T.element:
		d *= 1.0 + value("counter_element")
	if not s.get("pierce", false):
		d *= e.hard_now()
	d *= e.shell(from_pos, s.get("pierce", false))
	if e.layers > 0: # 거대 불가사리's armour takes it first: fire and pierce whole, the rest by layer_take
		_armour(e, d * (1.0 if spirit == "fire" or s.get("pierce", false) else e.T.layer_take), from_pos, what, stops, spirit)
		return
	if card("water") > 0 and e.frozen > 0 and spirit == "water":
		d *= value("water")
		e.frozen = 0
		tell("thaw", { "pos": e.pos })
	if spirit == "wood" and s.trait != "root":
		push += Config.SPIRITS.wood.push * s.strength
		if card("wood") > 0:
			e.set_meta("bump", s)
	var dir: Vector2 = (e.pos - from_pos).normalized()
	dealt += minf(d, maxf(e.hp, 0.0)) if not e.dummy else d
	var killed: bool = e.hurt(d, from_pos, push, stops)
	if spirit != "" and not killed:
		_affect(e, s)
	if spirit == "metal" and not chained:
		_chain(e, d, s)
	if spirit == "wood":
		player.haste = Config.SPIRITS.wood.haste * s.strength
		player.haste_left = Config.SPIRITS.wood.haste_time
	if killed:
		_killed(e, dir, s)
		if stops:
			freeze = maxi(freeze, Config.FREEZE.kill)
	else:
		tell("hit", { "pos": e.pos, "dir": dir, "what": what, "element": spirit, "form": s.get("form", "") })
		if stops:
			freeze = maxi(freeze, Config.FREEZE.hit)


## The spirit's effect on an enemy a blow from s landed on.
func _affect(e, s: Dictionary) -> void:
	var sp: Dictionary = Config.SPIRITS[s.spirit]
	var lasting: float = Config.TRAITS.lasting.time if s.trait == "lasting" else 1.0
	e.spreads = e.spreads or s.trait == "spread"
	e.effect_spec = s
	match s.spirit:
		"fire":
			var most: int = sp.stacks + (Config.TRAITS.charcoal.stacks if s.trait == "charcoal" else 0)
			e.burn_stacks = mini(most, e.burn_stacks + 1)
			e.burn_dps = maxf(e.burn_dps, sp.dps * s.strength)
			e.burn_left = roundi(sp.time * lasting)
			e.embers = e.embers or s.trait == "ember"
			if card("fire") > 0 and e.burn_stacks >= Config.CARDS.fire.stacks:
				e.burn_stacks = 0
				burst(e.pos, Config.CARDS.fire.radius, value("fire"), { "push": 0.0 }, "burst")
		"water":
			var was_slow: bool = e.slow_left > 0
			var deep: float = Config.TRAITS.deep.slow if s.trait == "deep" else 1.0
			e.slow = minf(sp.slow_most, maxf(e.slow, sp.slow * s.strength * deep))
			e.slow_left = roundi(sp.time * lasting)
			e.frostbreak = e.frostbreak or s.trait == "frostbreak"
			if was_slow and e.frozen == 0:
				e.wet += 1
				if e.wet >= sp.freeze_hits - 1: # the blow that slowed it was the first
					e.wet = 0
					if e.armored(): # an elite or a boss only slows, hard (자는 동안 정한 것)
						e.slow = maxf(e.slow, Config.ARMOR_ICE_SLOW)
						e.slow_left = maxi(e.slow_left, roundi(sp.freeze * lasting))
					else:
						e.frozen = roundi(sp.freeze * lasting)
						if e.state == "attack":
							e.state = "walk"
							e.shown = [0, -1]
							e.warns = []
						tell("freeze", { "pos": e.pos })
		"wood":
			if s.trait == "root":
				e.root = roundi(Config.TRAITS.root.root * lasting)


## A metal chain: share of the blow jumps to the nearest other enemy within range, jumps times.
func _chain(from_e, amount: float, s: Dictionary) -> void:
	var sp: Dictionary = Config.SPIRITS.metal
	var jumps: int = sp.jumps + (Config.TRAITS.clang.jumps if s.trait == "clang" else 0)
	var share: float = value("metal") if card("metal") > 0 else sp.share * s.strength
	var at = from_e
	var done := [from_e]
	for j in jumps:
		var next = _nearest(at.pos, sp.range, done)
		if next == null:
			return
		tell("chain", { "from": at.pos, "to": next.pos })
		if s.trait == "magnet":
			next.pos += (at.pos - next.pos).normalized() * minf(Config.TRAITS.magnet.pull, next.pos.distance_to(at.pos))
		done.append(next)
		strike(next, amount * share, s, at.pos, 0.0, "chain", false, true)
		at = next


func _nearest(from: Vector2, within: float, skip: Array):
	var best = null
	var best_d := within
	for e in enemies:
		if e.dead or skip.has(e):
			continue
		var d: float = e.pos.distance_to(from)
		if d <= best_d:
			best = e
			best_d = d
	return best


## The card 목: a reeling enemy his wood spirit knocked that runs into the field's edge or another enemy is hurt.
func _bump(e) -> void:
	if not e.has_meta("bump") or e.dead:
		return
	if e.stagger == 0 or e.knock.length() < Config.CARDS.wood.speed:
		e.remove_meta("bump")
		return
	var walled: bool = not Config.FIELD.grow(-1.0).has_point(e.pos)
	var other = _nearest(e.pos, e.radius * 2.0, [e])
	if walled or other != null:
		var s: Dictionary = e.get_meta("bump")
		e.remove_meta("bump")
		strike(e, value("wood"), s, e.pos - e.knock.normalized(), 0.0, "bump", false)


## An enemy fell to a blow or to its burn: told, counted, and what the kill brings (생기, 숲기운, 불씨터짐, 번짐, the
## card 터지는 원한); the elite brings a card offer, the boss the end.
func _killed(e, dir: Vector2, s: Dictionary) -> void:
	if e.kind == "hon": # struck: it scatters, and is no kill
		tell("scatter", { "pos": e.pos })
		flying.append({ "from": e.pos, "dir": Vector2.UP, "length": 0.0, "left": SCATTER_STEPS, "total": SCATTER_STEPS, "what": "hon" })
		return
	kills += 1
	met[e.kind] = true
	tell("kill", { "pos": e.pos, "dir": dir, "element": s.get("spirit", "") })
	var heal := 0
	for i in 2:
		var every: int = player.skills[i].vigor
		if every > 0:
			vigor_kills[i] += 1
			if vigor_kills[i] >= every:
				vigor_kills[i] = 0
				heal += 1
	if s.get("spirit", "") == "wood" and s.trait == "forest":
		forest_kills += 1
		if forest_kills >= Config.TRAITS.forest.kills:
			forest_kills = 0
			heal += 1
	if heal > 0 and player.hp < player.max_hp:
		player.heal(heal)
		tell("healed", { "pos": player.pos, "amount": heal })
	if e.embers and e.burning():
		burst(e.pos, Config.TRAITS.ember.radius, Config.TRAITS.ember.damage, { "push": 0.0 }, "ember", [e])
	if e.spreads and e.effect_spec != null:
		var next = _nearest(e.pos, Config.TRAITS.spread.range, [e])
		if next != null:
			next.burn_stacks = maxi(next.burn_stacks, e.burn_stacks)
			next.burn_dps = maxf(next.burn_dps, e.burn_dps)
			next.burn_left = maxi(next.burn_left, e.burn_left)
			next.slow = maxf(next.slow, e.slow)
			next.slow_left = maxi(next.slow_left, e.slow_left)
			next.spreads = true
			next.effect_spec = e.effect_spec
	if card("grudge_burst") > 0:
		burst(e.pos, Config.CARDS.grudge_burst.radius, value("grudge_burst"), { "push": 0.0 }, "grudge", [e])
	if e.underworld and not e.elite and not e.boss and not e.revived:
		var h = _come("hon", e.pos, 1.0)
		h.revive_kind = e.kind
		h.revive_hp = e.max_hp * Config.ENEMIES.hon.revive_hp
	if e.boss:
		bosses += 1
		boss_down = time
		boss_times[e.kind] = time - boss_at
		if deep:
			deep_passed += 1
		else:
			passed += 1
		_drop(Config.LOOT.drops.boss, e.pos)
		for o in enemies:
			o.dead = true # the boss's fall clears the field (its 혼 too)
		marks = []
		if deep:
			phase = "won"
			tell("won", {})
		else:
			phase = "choice" # 돌아가기 or 더 깊이 가기 (docs/CONCEPT.md, 귀환)
			tell("choice", {})
	elif e.elite:
		_drop(Config.LOOT.drops.elite, e.pos)
		_offer("elite")


## A burn's damage for this step (Enemy._effects): no hit-stop, no stagger.
func burn(e, amount: float) -> void:
	if e.dead:
		return
	dealt += amount if e.dummy else minf(amount, maxf(e.hp, 0.0))
	if e.hurt(amount, e.pos, 0.0, false):
		_killed(e, Vector2.UP, e.effect_spec if e.effect_spec != null else {})


## A frozen enemy thaws: with 서리깨짐 it slows those round it.
func thaw(e) -> void:
	tell("thaw", { "pos": e.pos })
	if not e.frostbreak:
		return
	for o in enemies:
		if o != e and not o.dead and o.pos.distance_to(e.pos) <= Config.TRAITS.frostbreak.radius:
			o.slow = maxf(o.slow, e.slow)
			o.slow_left = maxi(o.slow_left, Config.SPIRITS.water.time)


# --- The enemies' attacks -------------------------------------------------------------------------------------

## Picks e's attack, if one fits now (within reach of him, off its cooldown, below its hp share): a random one among
## those, from the rng. Starts it and tells its warning. False when none fits.
func pick_attack(e) -> bool:
	var to: Vector2 = player.pos - e.pos
	var d := to.length()
	var fit: Array = e.T.attacks.filter(func(a): return (a.do != "dive" or _dive_ok(e)) and (not a.has("place") or a.place == options.place) and (a.do != "eat" or (e.layers < e.T.layers and _scrap_near(e) != null)) and d <= a.within and d >= a.get("beyond", 0.0) and e.cools.get(a.id, 0) == 0 and (a.get("below", 0.0) == 0.0 or e.hp <= e.max_hp * a.below))
	if fit.is_empty():
		return false
	var row: Dictionary = fit[rng.index(fit.size())] if fit.size() > 1 else fit[0]
	var dir: Vector2 = to.normalized() if to != Vector2.ZERO else e.face
	e.begin(row, dir, warns_for(e, row, dir))
	tell("telegraph", { "pos": e.pos, "steps": row.telegraph, "enemy": e.kind })
	return true


## The ground warning of an attack: its shapes (World.in_shape), sized and turned by the attack's numbers.
func warns_for(e, row: Dictionary, dir: Vector2) -> Array:
	match row.do:
		"pounce": # 어둑시니 lunges ahead of itself, wider as it grows
			var st: Dictionary = e.T.stages[e.stage - 1]
			return [{ "shape": "circle", "pos": e.pos + dir * (row.ahead + st.radius), "radius": st.blow }]
		"chain": # it ends at the first solid thing on its way (a 돌장승): the warning shows where to hide
			var line := { "shape": "line", "pos": e.pos, "dir": dir, "length": row.length, "width": row.width }
			for o in props:
				var along: float = (o.pos - e.pos).dot(dir)
				if o.solid and along > 0.0 and along < line.length and absf((o.pos - e.pos).dot(dir.orthogonal())) < o.radius + row.width / 2.0:
					line.length = along
					line["blocked"] = o.pos
			return [line]
		"write": # its warning is the mark over his head (World.marks), not a shape on the ground
			return []
		"smash":
			var r: float = e.T.stages[e.stage - 1].blow if e.T.has("stages") else row.radius
			return [{ "shape": "circle", "pos": e.pos + dir * row.ahead, "radius": r }]
		"pull", "spit", "jet":
			return [{ "shape": "line", "pos": e.pos, "dir": dir, "length": row.length, "width": row.width }]
		"dive": # it comes up under him, or (where there are pools) in the open pool nearest him
			var pool = _open_pool(player.pos)
			return [{ "shape": "circle", "pos": pool.pos if pool != null else player.pos, "radius": row.radius }]
		"coil":
			return [{ "shape": "ring", "pos": player.pos, "radius": row.radius, "inner": row.inner }]
		"blow":
			return [{ "shape": "cone", "pos": e.pos, "dir": dir, "radius": row.radius }]
		"spin":
			var lines := []
			for i in row.count:
				lines.append({ "shape": "line", "pos": e.pos, "dir": dir.rotated(TAU * i / row.count), "length": row.length, "width": row.width })
			return lines
		"burst":
			return [{ "shape": "circle", "pos": e.pos, "radius": row.radius }]
		"throw":
			return [{ "shape": "circle", "pos": player.pos, "radius": row.radius }]
		"ring":
			return [{ "shape": "ring", "pos": e.pos, "radius": row.radius, "inner": row.inner }]
		"charge":
			return [{ "shape": "line", "pos": e.pos, "dir": dir, "length": row.length, "width": row.width }]
		"pillars":
			var out := []
			for i in row.count:
				out.append({ "shape": "circle", "pos": (e.pos + Vector2.from_angle(dir.angle() + TAU * i / row.count) * row.ahead).clamp(Config.FIELD.position, Config.FIELD.end), "radius": row.radius })
			return out
	return []


## One step of e's attack: the blow lands when its warning is over (the charge rushes along its line from then).
func attack_step(e) -> void:
	var a: Dictionary = e.attack
	match a.do:
		"pounce":
			if e.t == a.telegraph:
				e.pos = (e.pos + e.aim * a.ahead).clamp(Config.FIELD.position, Config.FIELD.end)
				_lands(e, e.warns, a)
		"chain": # 저승차사's chain: caught, he is hurt and pulled to it until he rolls (Player.grab)
			if e.t == a.telegraph:
				flying.append({ "from": e.pos, "dir": e.aim, "length": a.length, "left": FLY_STEPS, "total": FLY_STEPS, "what": "chain" })
				tell("chasa_chain", { "pos": e.pos })
				var post = solid_hit(e.pos, player.pos, 2.0)
				var wl: Dictionary = e.warns[0]
				var behind: bool = wl.has("blocked") and (player.pos - wl.pos).dot(wl.dir) > wl.length and absf((player.pos - wl.pos).dot(wl.dir.orthogonal())) < wl.width / 2.0 + player.P.radius + 12.0
				if behind and not in_shape(wl, player.pos, player.P.radius): # behind the 장승 its line ends at: the chain winds round it
					used.wrap = used.get("wrap", 0) + 1
					tell("wrap", { "pos": e.warns[0].blocked })
				elif in_shape(e.warns[0], player.pos, player.P.radius) and post != null: # a solid thing between: the chain winds round it
					used.wrap = used.get("wrap", 0) + 1
					tell("wrap", { "pos": post.pos })
				elif in_shape(e.warns[0], player.pos, player.P.radius) and player.open():
					_hurt_him(e.pos, a.damage)
					player.grab(e, a)
					tell("grab", { "pos": player.pos, "from": e.pos })
		"write": # his name in its book: a mark over his head that lands later
			if e.t == a.telegraph:
				marks.append({ "left": a.mark, "total": a.mark, "damage": a.mark_damage, "radius": a.radius })
				tell("mark", { "pos": player.pos })
		"pull":
			if e.t == a.telegraph and in_shape(e.warns[0], player.pos, player.P.radius) and player.open():
				player.grab(e, a)
				if a.damage > 0:
					_hurt_him(e.pos)
				tell("grab", { "pos": player.pos, "from": e.pos })
		"spit":
			if e.t == a.telegraph:
				flying.append({ "from": e.pos, "dir": e.aim, "length": a.length, "left": FLY_STEPS, "total": FLY_STEPS, "what": "spray" })
				if in_shape(e.warns[0], player.pos, player.P.radius) and player.open():
					_hurt_him(e.pos)
					player.shove = e.aim * a.push
		"jet":
			if e.t == a.telegraph:
				flying.append({ "from": e.pos, "dir": e.aim, "length": a.length, "left": FLY_STEPS, "total": FLY_STEPS, "what": "jet" })
				_lands(e, e.warns, a)
		"dive": # head first under, its body after it; and up again head first, its body rising behind (이무기의 움직임)
			var total: int = e.T.segments + 1
			if e.t < a.pre:
				e.shown = [mini(total - 1, e.t * total / maxi(1, a.pre)), -1]
			if e.t == a.pre:
				e.hidden = true
				e.shown = [0, -1]
				tell("dive", { "pos": e.pos })
			if e.t > a.telegraph:
				var up: int = 1 + (e.t - a.telegraph) * (total - 1) / maxi(1, mini(e.T.sink, a.steps - a.telegraph - 1))
				e.shown = [0, -1 if up >= total else up]
			if e.t == a.telegraph:
				e.pos = e.warns[0].pos
				e.lay(e.aim)
				e.shown = [0, 1]
				e.hidden = false
				_lands(e, e.warns, a)
				tell("emerge", { "pos": e.pos })
		"coil":
			if e.t == a.telegraph:
				var h: Dictionary = e.warns[0].duplicate()
				h["left"] = a.trap
				h["what"] = "coil"
				hazards.append(h)
				_coil_catch(e, h)
				_lands(e, e.warns, a)
		"spin":
			if e.t == a.telegraph:
				for w in e.warns:
					flying.append({ "from": e.pos, "dir": w.dir, "length": w.length, "left": FLY_STEPS, "total": FLY_STEPS, "what": "scrap" })
				_lands(e, e.warns, a)
		"blow":
			if e.t == a.telegraph:
				flying.append({ "from": e.pos, "dir": e.aim, "length": a.radius, "left": FLY_STEPS, "total": FLY_STEPS, "what": "wind" })
				if in_shape(e.warns[0], player.pos, player.P.radius) and player.open():
					player.shove = (player.pos - e.pos).normalized() * a.push
					tell("blown", { "pos": player.pos })
		"harden":
			if e.t == a.telegraph:
				for o in enemies:
					if o != e and not o.dead and o.pos.distance_to(e.pos) <= a.radius:
						o.hardened = a.harden
						o.hardened_by = a.hard
				tell("harden", { "pos": e.pos, "radius": a.radius })
		"eat":
			if e.t == a.telegraph:
				var s = _scrap_near(e)
				if s != null:
					scraps.erase(s)
					e.layers = mini(e.T.layers, e.layers + 1)
					e.layer_hp = e.T.layer_hp
					tell("eat", { "pos": e.pos, "layers": e.layers })
		"smash", "ring":
			if e.t == a.telegraph:
				_lands(e, e.warns, a)
		"burst":
			if e.t == a.telegraph:
				_lands(e, e.warns, a)
				_burning(e.warns[0], a.burn)
				e.dead = true # it is spent: no kill of his
		"pillars":
			if e.t == a.telegraph:
				_lands(e, e.warns, a)
				for w in e.warns:
					_burning(w, a.burn if e.doused == 0 else 0) # doused, its pillars leave no fire
		"throw":
			if e.t == a.throw_at and not e.thrown:
				e.thrown = true
				coals.append({ "from": e.pos, "to": e.warns[0].pos, "at": ticks + a.flight, "flight": a.flight,
					"warn": e.warns[0], "damage": a.damage, "burn": a.burn })
				tell("throw", { "from": e.pos, "to": e.warns[0].pos })
		"charge":
			if e.t > a.telegraph and e.t <= a.telegraph + a.move:
				var line: Dictionary = e.warns[0]
				var from: Vector2 = e.pos
				e.pos = (e.pos + line.dir * line.length / a.move).clamp(Config.FIELD.position, Config.FIELD.end)
				var wall = solid_hit(from, e.pos, e.radius)
				if wall != null: # it ran into something solid: the rush ends there (World._crash)
					e.pos = solid_out(e.pos, e.radius)
					_crash(e, wall)
					if a.trail > 0 and e.doused == 0:
						hazards.append({ "shape": "line", "pos": line.pos, "dir": line.dir, "length": line.pos.distance_to(e.pos),
							"width": line.width * 0.4, "left": a.trail, "what": a.get("trail_what", "trail") })
					return
				if not e.get_meta("charged", false) and _segment_hits(from, e.pos, line.width / 2.0 + player.P.radius):
					e.set_meta("charged", true)
					_hurt_him(e.pos)
				if ally != null and ally_down == 0 and Geometry2D.get_closest_point_to_segment(ally.pos, from, e.pos).distance_to(ally.pos) <= line.width / 2.0 + ally.P.radius:
					_hurt_ally(e.pos)
				if e.t == a.telegraph + a.move:
					e.remove_meta("charged")
					if a.trail > 0 and e.doused == 0: # in the 물독's water it leaves no fire
						hazards.append({ "shape": "line", "pos": line.pos, "dir": line.dir, "length": line.pos.distance_to(e.pos),
							"width": line.width * 0.4, "left": a.trail, "what": a.get("trail_what", "trail") })
						tell("fire", { "pos": e.pos })
		"summon":
			if e.t == a.telegraph:
				for k in a.count:
					var at: Vector2 = (e.pos + Vector2.from_angle(TAU * k / a.count) * 60.0).clamp(Config.FIELD.position, Config.FIELD.end)
					for j in W.pack:
						_come("bul", (at + Vector2.from_angle(TAU * j / W.pack) * W.pack_spread).clamp(Config.FIELD.position, Config.FIELD.end), 1.0)


## Whether he stands within r of the segment a -> b (a charge's path this step).
func _segment_hits(a: Vector2, b: Vector2, r: float) -> bool:
	return Geometry2D.get_closest_point_to_segment(player.pos, a, b).distance_to(player.pos) <= r


## An attack's blow lands on its warning's shapes: he is hit if he stands in one.
func _lands(e, shapes: Array, a: Dictionary) -> void:
	for w in shapes:
		tell("smash", { "pos": w.pos, "radius": w.get("radius", 0.0) })
	if shapes.any(func(w): return in_shape(w, player.pos, player.P.radius)):
		_hurt_him(e.pos if e != null else player.pos, _blow(e, a))
	if ally != null and ally_down == 0 and shapes.any(func(w): return in_shape(w, ally.pos, ally.P.radius)):
		_hurt_ally(e.pos if e != null else ally.pos)


func _hurt_him(from: Vector2, amount := 1) -> void:
	if player.shield():
		tell("shield", { "pos": player.pos })
		if card("diamond_guard") > 0: # 금강: the block throws back the enemies round him
			for e in enemies:
				if not e.dead and e.pos.distance_to(player.pos) <= GUARD_REACH:
					e.hurt(0.0, player.pos, GUARD_PUSH)
		return
	var was: int = player.hp
	if player.hurt(from, amount):
		tell("hurt", { "pos": player.pos, "dir": (player.pos - from).normalized(), "amount": was - player.hp })
		freeze = maxi(freeze, Config.FREEZE.hurt)


## A patch that burns for steps where a blow of fire landed.
func _burning(w: Dictionary, steps_left: int) -> void:
	if steps_left <= 0:
		return
	var h: Dictionary = w.duplicate()
	h["left"] = steps_left
	h["what"] = "burn"
	h["radius"] = w.radius * 0.7
	hazards.append(h)
	tell("fire", { "pos": w.pos })


func _coals() -> void:
	for c in coals:
		if ticks >= c.at:
			tell("smash", { "pos": c.to, "radius": c.warn.radius })
			if in_shape(c.warn, player.pos, player.P.radius):
				_hurt_him(c.to)
			_burning(c.warn, c.burn)
	coals = coals.filter(func(c): return ticks < c.at)


## Burning patches hurt him while he stands in them, and burn out.
func _hazards() -> void:
	for h in hazards:
		h.left -= 1
		if in_shape(h, player.pos, player.P.radius * 0.5):
			_hurt_him(h.pos)
		if ally != null and ally_down == 0 and in_shape(h, ally.pos, ally.P.radius * 0.5):
			_hurt_ally(h.pos)
	hazards = hazards.filter(func(h): return h.left > 0)


## How fast e is pushed off the enemies standing too close to it, px/s.
func apart(e) -> Vector2:
	var push := Vector2.ZERO
	for o in enemies:
		if o == e or o.dead:
			continue
		var d: Vector2 = e.pos - o.pos
		var gap: float = maxf(e.T.apart, o.T.apart) - d.length()
		if gap > 0.0:
			push += (d.normalized() if d != Vector2.ZERO else Vector2.RIGHT.rotated(e.id)) * gap * e.T.apart_push
	return push


# --- Cards ----------------------------------------------------------------------------------------------------

## The level he holds a card at (0: not held).
func card(id: String) -> int:
	return cards.get(id, 0)


## A held card's number at its level (Config.CARDS values).
func value(id: String) -> float:
	var lv := card(id)
	return Config.CARDS[id].values[lv - 1] if lv > 0 else 0.0


static func max_level(id: String) -> int:
	return mini(P.max_level, Config.CARDS[id].text.size())


## Whether holding this card uses one of its side's slots: a combined card takes none.
static func takes_slot(id: String) -> bool:
	return not Config.CARDS[id].has("needs")


func slots_used(side: String) -> int:
	var used := 0
	for id in cards:
		if Config.CARDS[id].side == side and takes_slot(id):
			used += 1
	return used


## Whether a build card's condition holds: the build has that character, form (in either slot) or spirit.
func fits_build(id: String) -> bool:
	var only: Dictionary = Config.CARDS[id].get("only", {})
	if only.has("character"):
		return build.character == only.character
	if only.has("form"):
		return player.skills.any(func(s): return s.form == only.form)
	if only.has("spirit"):
		return build.slots.any(func(sl): return sl.spirit == only.spirit)
	return true


## Whether a card may come in an offer now: not ★ (locked until stage 4), not a support card (until stage 5), its
## build condition holds, both cards it combines are held, it has a level left, and it is held already, takes no
## slot, or its side has a slot free.
func can_offer(id: String) -> bool:
	var row: Dictionary = Config.CARDS[id]
	if (row.get("locked", false) and not options.cards_open.has(id)) or (row.side == "support" and (not P.support_open or ally == null)) or not fits_build(id):
		return false
	if not row.get("needs", []).all(func(part): return card(part) > 0):
		return false
	if card(id) >= max_level(id):
		return false
	return card(id) > 0 or not takes_slot(id) or slots_used(row.side) < P.slots[row.side]


## A filler may come when it gives something: rest only while he is hurt.
func can_fill(id: String) -> bool:
	return not Config.FILLERS[id].has("heal") or player.hp < player.max_hp


## A card's chance of being drawn, against 1.
static func weight(id: String) -> float:
	var row: Dictionary = Config.CARDS.get(id, {})
	if row.has("needs"):
		return P.combo_weight
	return P.rare_weight if row.get("rare", false) else 1.0


## Takes one card out of pool and returns it: one roll over the cards' weights.
func _draw(pool: Array) -> String:
	var total := 0.0
	for id in pool:
		total += weight(id)
	var roll: float = rng.next() * total
	for i in pool.size():
		roll -= weight(pool[i])
		if roll < 0.0:
			return pool.pop_at(i)
	return pool.pop_back()


## Puts Config.PICKS.offer cards on the table and stops the clock: cards that may come (can_offer), by weight, and
## where those run short, fillers. shown: the cards of the offer this replaces (a reroll), which come back only where
## there are not enough others. False (no offer) when cards are off.
func _offer(why: String, shown: Array = []) -> bool:
	if not cards_on:
		return false
	offer = []
	for table in [Config.CARDS.keys().filter(can_offer), Config.FILLERS.keys().filter(can_fill)]:
		for again in [false, true]:
			var pool: Array = table.filter(func(id): return shown.has(id) == again)
			while offer.size() < P.offer and not pool.is_empty():
				offer.append(_draw(pool))
	if offer.is_empty():
		return false
	offer_why = why
	phase = "pick"
	tell("offer", { "why": why })
	return true


## Whether a reroll would do anything now.
func can_reroll() -> bool:
	return phase == "pick" and offer_why != "shrine" and rerolls > 0 and Config.CARDS.keys().filter(can_offer).any(func(id): return not offer.has(id))


## While picking: a pick_N takes card N; reroll draws the offer again (when it can).
func _answer(inp) -> void:
	if phase == "choice":
		if inp.is_pressed("pick_1"):
			phase = "won"
			tell("won", {})
		elif inp.is_pressed("pick_2"):
			go_deep()
		return
	if inp.is_pressed("reroll") and can_reroll():
		rerolls -= 1
		_offer(offer_why, offer)
		return
	for i in offer.size():
		if inp.is_pressed("pick_%d" % (i + 1)):
			take(offer[i])
			return


## Takes an offered card (or filler): it joins his cards, his skills are put together again with it, and the fight
## goes on (after a segment's last offer, into the next segment).
func take(id: String) -> void:
	offer = []
	taken.append(id)
	tell("took", { "id": id })
	if Config.BLESSINGS.has(id): # the 성황당 돌탑's: kept like a filler, for the expedition
		filled[id] = filled.get(id, 0) + 1
	elif Config.FILLERS.has(id):
		var row: Dictionary = Config.FILLERS[id]
		filled[id] = filled.get(id, 0) + 1
		if row.has("heal"):
			player.heal(row.heal)
	else:
		cards[id] = card(id) + 1
	player.refit(cards, filled)
	if ally != null:
		_fit_ally()
	phase = "fight"
	if offer_why == "segment":
		begin_segment(segment + 1)


# --- Loot -------------------------------------------------------------------------------------------------------

## count things fall at at (Profile.draw_item, from the drops' own rng): into this expedition's loot, told "drop".
func _drop(count: int, at: Vector2) -> void:
	for i in count:
		var it := Profile.draw_item(drop_rng, options.place, options.cap, deep)
		loot.append(it)
		tell("drop", { "pos": at, "type": it.type, "kind": it.kind })


# --- The new places' rules (stage 5) ---------------------------------------------------------------------------

## A blow on 거대 불가사리's armour: the outer layer takes it; a layer that breaks drops scraps round it (it can eat
## them back: World.attack_step "eat") and shows its next.
func _armour(e, amount: float, from_pos: Vector2, what: String, stops: bool, spirit: String) -> void:
	e.layer_hp -= amount
	dealt += amount
	tell("hit", { "pos": e.pos, "dir": (e.pos - from_pos).normalized(), "what": what, "element": spirit })
	if stops:
		freeze = maxi(freeze, Config.FREEZE.hit)
	if e.layer_hp > 0.0:
		return
	e.layers -= 1
	e.layer_hp = e.T.layer_hp
	tell("shards", { "pos": e.pos, "layers": e.layers })
	for i in e.T.scraps:
		scraps.append((e.pos + Vector2.from_angle(TAU * i / e.T.scraps + e.layers) * SCRAP_SPREAD).clamp(Config.FIELD.position, Config.FIELD.end))


## Scraps on the ground: he picks one up by walking over it (so the boss cannot eat it).
func _scraps() -> void:
	scraps = scraps.filter(func(at): return at.distance_to(player.pos) > SCRAP_PICK)


## The scrap within 거대 불가사리's reach to eat, or null.
func _scrap_near(e):
	for s in scraps:
		if s.distance_to(e.pos) <= e.T.get("eat_reach", 0.0):
			return s
	return null


## The flying pictures' clocks.
func _flying() -> void:
	for f in flying:
		f.left -= 1
	flying = flying.filter(func(f): return f.left > 0)


# --- The support character, resonances (stage 5) ----------------------------------------------------------------

## The co-op resonance of his character and the support's (Config.COOPS), or {}.
func coop() -> Dictionary:
	if ally == null:
		return {}
	return Config.COOPS.get("%s/%s" % [build.character, ally.character], {})


## The support character's skill and hp as the cards and the co-op have them: 손발 맞추기 quickens it, 호위 pushes harder.
func _fit_ally() -> void:
	ally.refit({}, {})
	ally.max_hp = Config.SUPPORT.hp
	ally.hp = mini(ally.hp, ally.max_hp) if ally.hp > 0 else ally.max_hp
	if card("in_step") > 0:
		Skill.retime(ally.skills[0], 1.0 / (1.0 + value("in_step")))
	var c := coop()
	if c.has("guard"):
		ally.skills[0].push *= c.guard.push


## The support character's step: down, it counts to getting up (15 s, 든든한 동료 7 s) beside him; up, it fights.
func _ally_step() -> void:
	if ally == null:
		return
	if ally_down > 0:
		ally_down -= 1
		ally.act_t += 1
		if ally_down == 0:
			ally.action = ""
			ally.hp = ally.max_hp
			ally.invuln = ally.P.invuln
			ally.pos = (player.pos + Config.SUPPORT.start).clamp(Config.FIELD.position, Config.FIELD.end)
			tell("ally_up", { "pos": ally.pos })
		return
	ally.step(self, Ally.frame(self, ally))


## A blow of an enemy's lands where the support character stands: it is hurt, and falls at 0.
func _hurt_ally(from: Vector2) -> void:
	if ally == null or ally_down > 0 or not ally.hurt(from):
		return
	tell("ally_hurt", { "pos": ally.pos })
	if ally.dead():
		ally_down = roundi(value("steady_friend") / Config.STEP) if card("steady_friend") > 0 else Config.SUPPORT.down
		tell("ally_fell", { "pos": ally.pos })


## Someone (he or the support) starts a skill: a resonance set off is counted; his skill makes the support attack
## too (따라 하기); the support's first attack sets off the co-op.
func started(who, s: Dictionary) -> void:
	if who == player and s.get("resonance", "") != "":
		resonated[s.resonance] = true
	if who == player and s.which == "skill" and ally != null and card("copycat") > 0:
		ally.copy_now = true
	if who == ally and not coop().is_empty():
		resonated["coop:%s/%s" % [build.character, ally.character]] = true


## 들불: a burning patch where a sweep cut.
func fire_trail(p, s: Dictionary, i: int) -> void:
	var ft: Dictionary = s.fire_trail
	var sw: Dictionary = s.sweeps[i]
	zones.append({ "pos": p.pos + p.aim.rotated(sw.angle) * sw.reach * 0.6, "shape": "circle", "radius": ft.radius, "length": 0.0,
		"width": 0.0, "dir": Vector2.RIGHT, "left": ft.steps, "tick": ft.tick, "next": 1, "damage": ft.damage, "spec": s, "what": "fire_trail" })


## 솔바람 검: a sweep also flies on as a piercing wind blade.
func blade(p, s: Dictionary, i: int) -> void:
	var b: Dictionary = s.blade
	var spec: Dictionary = s.duplicate()
	spec.merge({ "kind": "shot", "pierce": true, "damage": s.damage * b.share, "burst": 0.0, "burst_damage": 0.0,
		"end_burst": 0.0, "end_damage": 0.0, "touch_burst": 0.0, "blade": {} }, true)
	shots.append({ "pos": p.pos + Vector2(0.0, -12.0), "dir": p.aim.rotated(s.sweeps[i].angle), "speed": b.speed, "left": b.range,
		"radius": b.radius, "spec": spec, "hit": [], "done": false, "mult": 1.0, "from": p.pos, "volley": -1 })


## 쇠그물: two shots of one volley still flying are joined by metal; an enemy on the line between them is cut once.
func _net() -> void:
	for i in shots.size() - 1:
		var a: Dictionary = shots[i]
		var b: Dictionary = shots[i + 1]
		if a.done or b.done or a.volley != b.volley or not a.spec.has("net"):
			continue
		for e in enemies.duplicate():
			var key := "%d/%d" % [a.volley, e.id]
			if e.dead or netted.has(key):
				continue
			var c = e.closest(a.pos)
			if c == null:
				continue
			var on: Vector2 = Geometry2D.get_closest_point_to_segment(c[0], a.pos + Vector2(0.0, 12.0), b.pos + Vector2(0.0, 12.0))
			if on.distance_to(c[0]) <= c[1] + a.spec.net.width:
				netted[key] = true
				tell("chain", { "from": a.pos, "to": b.pos })
				strike(e, a.spec.damage * a.spec.net.share, a.spec, on, 0.0, "net", false)


# --- 저승 어귀 (stage 6) ----------------------------------------------------------------------------------------

## 더 깊이 가기: on from the first boss into 저승 어귀's three segments (Config.DEEP), the bag at stake.
func go_deep() -> void:
	deep = true
	_deep_segs = []
	tell("deeper", {})
	begin_segment(0)


## How hard an enemy's blow lands: by its stage where its stages say (어둑시니), else its attack's damage (at least 1).
static func _blow(e, a: Dictionary = {}) -> int:
	if e != null and e.T.has("stages") and e.T.stages[e.stage - 1].has("damage"):
		return e.T.stages[e.stage - 1].damage
	return maxi(1, a.get("damage", 1))


## 저승차사's names count down over his head; one lands where he is when it runs out, unless he is unhurtable then.
func _marks() -> void:
	if not marks.is_empty() and lit_near(player.pos): # in a lit 돌장승's light his name is wiped from the book
		marks = []
		used.erase_mark = used.get("erase_mark", 0) + 1
		tell("erased", { "pos": player.pos })
	for m in marks:
		m.left -= 1
		if m.left == 0:
			tell("smash", { "pos": player.pos, "radius": m.radius })
			tell("mark_land", { "pos": player.pos })
			_hurt_him(player.pos, m.damage)
	marks = marks.filter(func(m): return m.left > 0)


## A 혼 left lying revive steps gets up as what it was, with revive_hp (Config.ENEMIES.hon).
func _hons() -> void:
	for e in enemies.duplicate():
		if e.kind == "hon" and not e.dead and e.age >= e.T.revive and not lit_near(e.pos):
			e.dead = true
			var r = _come(e.revive_kind, e.pos, 1.0)
			r.max_hp = e.revive_hp
			r.hp = e.revive_hp
			r.underworld = true
			r.revived = true
			tell("revive", { "pos": e.pos, "kind": e.revive_kind })


# --- 맵 상호작용 (Config.OBJECTS) -----------------------------------------------------------------------------

## What his blows can land on: the enemies, and the objects still standing.
func targets() -> Array:
	return enemies + props.filter(func(o): return o.state != "broken")


## An object's reaction, put together like a skill: its row, then the row of the element of the spirit that struck it
## (multipliers; set gives a number outright). element "" when no spirit struck it.
static func reaction(kind: String, element: String) -> Dictionary:
	var r: Dictionary = Config.OBJECTS[kind].duplicate(true)
	var over: Dictionary = r.spirit.get(element, {})
	for k in over:
		if k == "set":
			r.merge(over.set, true)
		else:
			r[k] *= over[k]
	return r


## A blow lands on an object: if it is ready (and the blow is not an object's own), it answers by its reaction.
func _struck(o, s: Dictionary, stops: bool) -> void:
	if o.state != "ready" or s.get("from_object", false) or o.T.react == "shrine" or o.T.react == "none": # 말뚝 and walls answer no blow
		return
	var spirit: String = s.get("spirit", "")
	var r := reaction(o.kind, Config.SPIRITS[spirit].element if spirit != "" else "")
	o.set_meta("r", r)
	used[o.kind] = used.get(o.kind, 0) + 1
	tell("object", { "pos": o.pos, "thing": o.kind, "element": spirit })
	if stops:
		freeze = maxi(freeze, Config.FREEZE.hit)
	o.state = "cool"
	o.t = r.cool
	match r.react:
		"break": # a 장독: a heal (some of the time, when he is hurt), else a 혼불 조각
			o.state = "broken"
			if player.hp < player.max_hp and rng.chance(r.heal_chance):
				player.heal(r.heal)
				tell("healed", { "pos": player.pos, "amount": r.heal })
			else:
				shards += 1
				tell("shard", { "pos": o.pos })
		"burst": # a warning first: it bursts when it runs out (World._props)
			o.state = "warn"
			o.t = r.warn
		"pool": # struck with water it freezes what stands in it (elites and bosses only slow, as ice does)
			if r.freeze > 0:
				o.state = "frozen" # and itself: no 이무기 dives in it a while
				o.t = r.ice
				used.ice = used.get("ice", 0) + 1
				for e in enemies:
					if not e.dead and e.pos.distance_to(o.pos) <= r.reach + e.radius:
						if e.armored():
							e.slow = maxf(e.slow, Config.ARMOR_ICE_SLOW)
							e.slow_left = maxi(e.slow_left, r.freeze)
						else:
							e.frozen = maxi(e.frozen, r.freeze)
						tell("freeze", { "pos": e.pos })
		"gust": # the enemies in front of it, away from him, are blown back
			var dir: Vector2 = (o.pos - player.pos).normalized() if o.pos != player.pos else Vector2.RIGHT
			flying.append({ "from": o.pos, "dir": dir, "length": r.reach, "left": FLY_STEPS, "total": FLY_STEPS, "what": "wind" })
			for e in enemies:
				if not e.dead and in_arc(o.pos, dir, r.reach, r.half_arc, e.pos, e.radius):
					e.hurt(0.0, o.pos, r.push)
			var was: int = scraps.size()
			scraps = scraps.filter(func(at): return not in_arc(o.pos, dir, r.reach, r.half_arc, at, 4.0)) # the floor's scraps blown away: none to eat
			if scraps.size() < was:
				used.blown = used.get("blown", 0) + was - scraps.size()
			tell("blown", { "pos": o.pos })
		"spill": # tipped over: a pool of molten iron that hurts only them
			zones.append({ "pos": o.pos, "shape": "circle", "radius": r.reach, "length": 0.0, "width": 0.0, "dir": Vector2.RIGHT,
				"left": r.left, "tick": r.tick, "next": 1, "damage": r.damage, "spec": OBJECT_BLOW, "what": "spill" })
			tell("fire", { "pos": o.pos })
		"douse": # the 물독 breaks: its water spreads; 화마 in it leaves no fire for a while
			o.state = "broken"
			puddles.append({ "pos": o.pos, "radius": r.splash, "left": r.puddle, "douse": r.douse })
			tell("douse", { "pos": o.pos, "radius": r.splash })
		"none":
			o.state = "ready"
		"lamp": # lit: while it burns no 혼 near it gets up and 어둑시니 shrinks
			o.state = "lit"
			o.t = r.lit


## A blow from an object (a burst, a molten pool): no spirit, no option; it never strikes an object again.
const OBJECT_BLOW := { "spirit": "", "trait": "", "pierce": false, "push": 0.0, "from_object": true }


## The objects' clocks: a warning that bursts, a lamp that burns out, a wait before one is ready again; the pool slows
## what stands in it; the 돌탑 counts the steps he stands on it.
func _props() -> void:
	for pd in puddles: # the 물독's water: what stands in it is doused
		pd.left -= 1
		for e in enemies:
			if not e.dead and e.pos.distance_to(pd.pos) <= pd.radius + e.radius:
				e.doused = maxi(e.doused, pd.douse)
	puddles = puddles.filter(func(pd): return pd.left > 0)
	for o in props:
		var r: Dictionary = o.get_meta("r", o.T)
		match o.state:
			"warn":
				o.t -= 1
				if o.t <= 0:
					tell("burst", { "pos": o.pos, "radius": r.reach, "element": "fire" })
					for e in enemies.duplicate():
						if not e.dead and e.near(o.pos, r.reach):
							strike(e, r.damage, OBJECT_BLOW, o.pos, 120.0, "object", false)
							if not e.dead:
								e.burn_stacks = maxi(e.burn_stacks, 1)
								e.burn_dps = maxf(e.burn_dps, r.burn_dps)
								e.burn_left = maxi(e.burn_left, r.burn)
					o.state = "cool"
					o.t = r.cool
			"lit":
				o.t -= 1
				for e in enemies:
					if e.kind == "eod" and not e.dead and e.pos.distance_to(o.pos) <= r.reach:
						e.gazed = maxf(0.0, e.gazed - r.shrink)
				if o.t <= 0:
					o.state = "cool"
					o.t = r.cool
			"frozen":
				o.t -= 1
				if o.t <= 0:
					o.state = "cool"
					o.t = o.T.cool
			"cool":
				o.t -= 1
				if o.t <= 0:
					o.state = "ready"
		o.coiled = maxi(0, o.coiled - 1)
		if o.T.react == "pool" and o.state != "frozen":
			for e in enemies:
				if not e.dead and e.pos.distance_to(o.pos) <= o.T.reach + e.radius:
					e.slow = maxf(e.slow, o.T.slow)
					e.slow_left = maxi(e.slow_left, 2)
		if o.T.react == "shrine" and o.state == "ready" and phase == "fight":
			o.t = o.t + 1 if player.pos.distance_to(o.pos) <= o.radius + player.P.radius else 0
			if o.t >= o.T.stand: # stood on long enough: three blessings to choose from (the cards' way)
				o.state = "broken"
				shrine_used = true
				used.shrine = used.get("shrine", 0) + 1
				offer = Config.BLESSINGS.keys()
				offer_why = "shrine"
				phase = "pick"
				tell("offer", { "why": "shrine" })


## Whether a lit 돌장승 is near enough to at that a 혼 there cannot get up.
func lit_near(at: Vector2) -> bool:
	return props.any(func(o): return o.state == "lit" and o.pos.distance_to(at) <= o.get_meta("r", o.T).reach)


# --- 보스전의 지형 (Config.ARENAS, CRASH, ARENA) ------------------------------------------------------------------

## at pushed out of everything solid (radius r of its own), or at as it is.
func solid_out(at: Vector2, r: float) -> Vector2:
	for o in props:
		if not o.solid:
			continue
		var d: Vector2 = at - o.pos
		var most: float = o.radius + r
		if d.length() < most:
			at = o.pos + (d.normalized() if d != Vector2.ZERO else Vector2.RIGHT) * most
	return at


## The solid thing a body of radius r moving from a to b runs into, or null.
func solid_hit(a: Vector2, b: Vector2, r: float):
	for o in props:
		if o.solid and Geometry2D.get_closest_point_to_segment(o.pos, a, b).distance_to(o.pos) < o.radius + r:
			return o
	return null


## A rush ran into something solid (Config.CRASH, by who rushed and what it hit): it reels, loses its armour layers,
## and the thing does its part.
func _crash(e, o) -> void:
	var row: Dictionary = Config.CRASH.get(e.kind, Config.CRASH["*"])
	var r: Dictionary = row.get(o.kind, row.get("*", Config.CRASH["*"]["*"]))
	e.state = "walk"
	e.t = 0
	e.warns = []
	e.cool = e.T.cooldown
	e.remove_meta("charged")
	e.stunned = r.stun
	for i in r.get("layer", 0):
		if e.layers > 0: # 거대 불가사리 rammed a wall: a layer falls off, its scraps round it
			_armour(e, e.layer_hp, o.pos, "crash", true, "")
	match r.get("prop", ""):
		"cool":
			o.state = "cool"
			o.t = maxi(o.T.cool, 1)
		"crack":
			o.cracks += 1
	used.crash = used.get("crash", 0) + 1
	tell("crash", { "pos": e.pos, "kind": o.kind })
	tell("smash", { "pos": e.pos, "radius": e.radius })


## 이무기's coil round him: caught round a 말뚝 on its ring, its body is wound there and it is bound a while.
func _coil_catch(e, ring: Dictionary) -> void:
	var mid: float = ring.radius * (1.0 + ring.inner) / 2.0
	for o in props:
		if o.kind == "post" and absf(o.pos.distance_to(ring.pos) - mid) <= Config.ARENA.coil_catch + o.radius:
			e.stunned = Config.ARENA.coil_stun
			o.coiled = Config.ARENA.coil_stun
			used.coil = used.get("coil", 0) + 1
			tell("coiled", { "pos": o.pos })
			return


## Pools not frozen, the one nearest at, or null (none where there are no pools at all: then it dives anywhere).
func _open_pool(at: Vector2):
	var best = null
	for o in props:
		if o.kind == "pool" and o.state != "frozen" and (best == null or o.pos.distance_to(at) < best.pos.distance_to(at)):
			best = o
	return best


## Whether 이무기 may dive now: anywhere where there are no pools; where there are, only from inside an open one.
func _dive_ok(e) -> bool:
	if not props.any(func(o): return o.kind == "pool"):
		return true
	var pool = _open_pool(e.pos)
	return pool != null and e.pos.distance_to(pool.pos) <= pool.T.reach + e.radius


## Where an enemy walks to: him, or (이무기 with its dive ready, where there are pools) the open pool nearest it.
func goal(e) -> Vector2:
	if e.T.attacks.any(func(a): return a.do == "dive") and e.cools.get("dive", 0) == 0 and props.any(func(o): return o.kind == "pool"):
		var pool = _open_pool(e.pos)
		if pool != null and e.pos.distance_to(pool.pos) > pool.T.reach * 0.5:
			return pool.pos
	return player.pos
