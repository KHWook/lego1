## 부드러운 움직임 (src/art/motion.gd), as scenes: a body is drawn between its last two steps by the frame's blend; a
## body that jumped is not slid; a tick without a step leaves nothing between; a shot flies between its steps; the
## shown facing holds past the line between two views; the view leans a little and never far; 이무기's segments slide
## where the path's points alone would hop; a hit body is pressed and comes back; a walking body bobs by a pixel.
## And the world does not know: one watched by a Motion and a painter's frames ends the same as one not watched.
extends RefCounted

const World := preload("res://src/sim/world.gd")
const InputFrame := preload("res://src/sim/input_frame.gd")
const Config := preload("res://src/sim/config.gd")
const Build := preload("res://src/sim/build.gd")
const Bot := preload("res://src/bot.gd")
const Motion := preload("res://src/art/motion.gd")
const Painter := preload("res://src/art/painter.gd")
const Effects := preload("res://src/art/effects.gd")
const Sprites := preload("res://src/art/sprites.gd")

const EPS := 0.001
const NEVER := { "at": INF, "pos": Vector2.ZERO, "kind": "dokkaebi", "elite": false }


static func scenes() -> Array:
	return [_between, _jump, _held, _shot, _facing, _view, _imugi, _bend, _squash, _bob, _sparks, _view_rule, _view_fix, _unseen]


static func run() -> Array:
	var out := []
	for scene in scenes():
		out.append_array(scene.call())
	return out


static func _frame(held: Array = []) -> InputFrame:
	var f := InputFrame.new()
	for a in held:
		f.held[a] = true
	return f


## A world with nothing coming, and an enemy of kind at e_at from him (none for "").
static func _scene(kind := "", e_at := Vector2.ZERO, place := "sutgamagol") -> World:
	var w := World.new(1, Build.basic(), true, { "place": place })
	w.plan = [NEVER.duplicate()]
	w.boss_due = false
	w.enemies = []
	w.props = []
	if kind != "":
		var e = w._come(kind, w.player.pos + e_at, 1.0)
		e.boss = Config.ENEMIES[kind].get("boss", false)
	return w


## Walking right, a frame halfway into the next step shows him halfway between his last two places: a 120 Hz screen
## gets a new place every frame, where it used to get each place twice.
static func _between() -> Array:
	var out := []
	var w := _scene()
	var m := Motion.new()
	var before: Vector2
	for i in 10:
		before = w.player.pos
		w.step(_frame(["right"]))
		m.capture(w)
	var after: Vector2 = w.player.pos
	if after.x - before.x < 1.0:
		out.append("between: he did not walk (%s to %s)" % [before, after])
	for b in [0.0, 0.25, 0.5, 1.0]:
		m.blend = b
		if m.pos(w.player).distance_to(before.lerp(after, b)) > EPS:
			out.append("between: at blend %.2f he is drawn at %s, not %s" % [b, m.pos(w.player), before.lerp(after, b)])
	m.blend = 0.5
	if m.pos(w.player).round() == after.round() and m.pos(w.player).round() == before.round():
		out.append("between: the two frames of one step show the same pixel")
	return out


## A body put somewhere else in one step (a new segment, rising from the water) is shown there, not slid across.
static func _jump() -> Array:
	var out := []
	var w := _scene("dokkaebi", Vector2(200, 0))
	var m := Motion.new()
	w.step(_frame())
	m.capture(w)
	var e = w.enemies[0]
	e.pos += Vector2(-150.0, 60.0)
	w.step(_frame())
	m.capture(w)
	m.blend = 0.5
	if m.pos(e).distance_to(e.pos) > Motion.SNAP / 4.0:
		out.append("jump: a body moved 160 px in a step is drawn at %s on its way, not at %s" % [m.pos(e), e.pos])
	var late = w._come("dokkaebi", w.player.pos + Vector2(0, 120), 1.0)
	if m.pos(late) != late.pos:
		out.append("jump: a body not yet seen is drawn at %s, not where it is" % m.pos(late))
	return out


## A tick on which the world did not step (paused, the card screen's menu, --shot): every frame shows the same.
static func _held() -> Array:
	var out := []
	var w := _scene()
	var m := Motion.new()
	for i in 5:
		w.step(_frame(["down"]))
		m.capture(w)
	m.hold()
	for b in [0.0, 0.4, 0.9]:
		m.blend = b
		if m.pos(w.player) != w.player.pos:
			out.append("held: with the world still, blend %.1f draws him at %s, not %s" % [b, m.pos(w.player), w.player.pos])
		if m.lag() != 0.0 or m.view() != m.view_now:
			out.append("held: with the world still, the picture lags %.2f of a step" % m.lag())
	return out


## An arrow in flight is between its steps too (it goes 6 px a step: at 120 Hz that is 3 px a frame).
static func _shot() -> Array:
	var out := []
	var w := World.new(1, Build.basic("archer"))
	w.plan = [NEVER.duplicate()]
	w.enemies = []
	var m := Motion.new()
	var from := Vector2.ZERO
	for i in 60:
		if not w.shots.is_empty():
			from = w.shots[0].pos
		w.step(_frame(["attack"]))
		m.capture(w)
		if w.shots.size() > 0 and from != Vector2.ZERO and is_same(m.shots[0][0], w.shots[0]) and m.shots[0][1] != m.shots[0][2]:
			break
	if w.shots.is_empty():
		return ["shot: the archer shot nothing in 60 steps"]
	var sh: Dictionary = w.shots[0]
	m.blend = 0.5
	var mid: Vector2 = m.shot_pos(sh)
	if mid.distance_to(from.lerp(sh.pos, 0.5)) > EPS or mid == sh.pos:
		out.append("shot: halfway into the step the arrow is drawn at %s, not between %s and %s" % [mid, from, sh.pos])
	return out


## A facing that wavers on the line between two views shows one view, where the nearest-view rule alone flicks; a
## real turn shows at once.
static func _facing() -> Array:
	var out := []
	var line := TAU / 16.0 # between right and down-right
	var plain := {}
	var shown := -1
	var held := {}
	for i in 40:
		var face := Vector2.from_angle(line + (0.05 if i % 2 == 0 else -0.05))
		plain[Painter.way(face)] = true
		shown = Motion.held_way(shown, face, 8)
		held[shown] = true
	if plain.size() != 2:
		out.append("facing: the wavering facing was meant to cross the line (%d views)" % plain.size())
	if held.size() != 1:
		out.append("facing: a facing wavering 3 degrees each side of the line showed %d views, not 1" % held.size())
	if Motion.held_way(0, Vector2.from_angle(TAU / 8.0), 8) != 1:
		out.append("facing: a turn of 45 degrees did not show at once")
	if Motion.held_way(0, Vector2.LEFT, 4) != 2 or Motion.held_way(-1, Vector2.UP, 4) != 3:
		out.append("facing: of 4 ways, left is not 2 or up is not 3")
	var w := _scene("gama", Vector2(100, 0)) # the painter draws by the held way: the same frame through the waver
	var m := Motion.new()
	var e = w.enemies[0]
	var names := {}
	for i in 20:
		e.face = Vector2.from_angle(line + (0.05 if i % 2 == 0 else -0.05))
		m.capture(w)
		names[Painter.enemy_frame(e, 0, m.face(e, 8)).name] = true
	if names.size() != 1:
		out.append("facing: the 가마 도깨비 wavering on the line was drawn in %d views" % names.size())
	return out


## The view leans the way he walks, eases there and back, and with a boss far off to one side still stays inside the
## ground painted beyond the screen (Painter.SHAKE_MARGIN, with the hardest shake on top).
static func _view() -> Array:
	var out := []
	var w := _scene()
	var m := Motion.new()
	var first := 0.0
	for i in 120:
		w.step(_frame(["right"]))
		m.capture(w)
		if i == 0:
			first = m.view_now.x
	if first <= 0.0 or first > 1.0:
		out.append("view: the first step of a walk moved the view %.2f px (it should ease)" % first)
	if absf(m.view_now.x - Motion.LOOK) > 0.1 or absf(m.view_now.y) > EPS:
		out.append("view: after 2 s walking right the view leans %s, not (%.0f, 0)" % [m.view_now, Motion.LOOK])
	for i in 180:
		w.step(_frame())
		m.capture(w)
	if m.view_now.length() > 0.1:
		out.append("view: 3 s after he stopped the view still leans %s" % m.view_now)
	var b := _scene("hwama", Vector2(400, 200))
	var most := 0.0
	for i in 200:
		b.step(_frame(["right"]))
		m.capture(b)
		most = maxf(most, m.view_now.length())
	var room: float = Painter.SHAKE_MARGIN - Effects.SHAKE.hurt
	if most > Motion.LOOK + Motion.BOSS_MOST + EPS or most > room:
		out.append("view: it leaned %.1f px; the ground beyond the screen leaves %.1f under the hardest shake" % [most, room])
	if most <= Motion.LOOK:
		out.append("view: a boss off to one side did not pull it (%.1f px)" % most)
	return out


## 이무기 chasing: at the path's points alone a segment stands still, then hops a whole point (3 px) when one is laid;
## laid between the points it goes about as far each step as the head does. Its hits stay on the points.
static func _imugi() -> Array:
	var out := []
	var w := _scene("imugi", Vector2(380, 0), "mulangae")
	var e = w.enemies[0]
	e.cool = 9999 # walking only
	var hop := 0.0
	var slide := 0.0
	var head := 0.0
	var still := 0
	var last_point: Vector2 = e.trail[e.T.spacing]
	var last_place: Vector2 = Motion.path(e)[1]
	var last_head: Vector2 = e.pos
	for i in 150:
		w.step(_frame())
		var point: Vector2 = e.trail[e.T.spacing]
		var place: Vector2 = Motion.path(e)[1]
		hop = maxf(hop, point.distance_to(last_point))
		slide = maxf(slide, place.distance_to(last_place))
		head = maxf(head, e.pos.distance_to(last_head))
		if point == last_point:
			still += 1
		if place.distance_to(point) > e.T.trail_px * 1.5 + 0.5: # one gap of the path, which is trail_px or a little more
			out.append("imugi: a segment is drawn %.1f px from where it is hit" % place.distance_to(point))
			break
		last_point = point
		last_place = place
		last_head = e.pos
	if still < 10 or hop < e.T.trail_px - 0.5:
		out.append("imugi: the scene was meant to show the hop (still %d steps, hop %.1f px)" % [still, hop])
	if slide > head * 1.5 + 0.2:
		out.append("imugi: a segment slid %.2f px in a step where the head went %.2f at most" % [slide, head])
	var m := Motion.new()
	m.capture(w)
	w.step(_frame())
	m.capture(w)
	m.blend = 0.5
	var mid: Array = m.imugi(e)
	if mid.size() != e.T.segments + 1 or mid[0].distance_to(m.pos(e)) > EPS:
		out.append("imugi: between two steps its body is %d places, its head not where it is drawn" % mid.size())
	return out


## A segment whose turn wavers about the bend's line stays as it was: bent past 0.16, straight again only under 0.1.
static func _bend() -> Array:
	var out := []
	var w := _scene("imugi", Vector2(300, 0), "mulangae")
	var e = w.enemies[0]
	var m := Motion.new()
	var got := []
	for turn in [0.12, 0.17, 0.13, -0.13, 0.09, 0.13]:
		got.append(m.bent(e, 3, turn, Painter.IMU_BEND, Painter.IMU_STRAIGHT))
	if got != [false, true, true, true, false, false]:
		out.append("bend: turns of 0.12 0.17 0.13 -0.13 0.09 0.13 showed bent %s" % [got])
	return out


## A body that loses hp is pressed flat a little (wider, shorter) for a few steps and comes back; hit-stop holds it;
## a boss is pressed less; coming out of a roll presses him as he lands. None of it moves or resizes the body.
static func _squash() -> Array:
	var out := []
	var w := _scene("dokkaebi", Vector2(120, 0))
	var m := Motion.new()
	var e = w.enemies[0]
	e.cool = 9999
	m.capture(w)
	if m.squash(e) != Vector2.ONE:
		out.append("squash: an unhurt body is drawn %s" % m.squash(e))
	var radius: float = e.radius
	e.hurt(1.0, w.player.pos, 0.0)
	w.step(_frame())
	m.capture(w)
	var s: Vector2 = m.squash(e)
	if s.x <= 1.0 or s.y >= 1.0 or absf(s.x - 1.0 - Motion.SQUASH_BY) > EPS:
		out.append("squash: the step it is hit it is drawn %s, not %.2f wider and shorter" % [s, Motion.SQUASH_BY])
	w.freeze = 3
	for i in 3:
		w.step(_frame())
		m.capture(w)
	if m.squash(e) != s:
		out.append("squash: hit-stop did not hold it (%s, was %s)" % [m.squash(e), s])
	for i in Motion.SQUASH:
		w.step(_frame())
		m.capture(w)
	if m.squash(e) != Vector2.ONE or e.radius != radius:
		out.append("squash: %d steps on it is drawn %s, its radius %.1f (was %.1f)" % [Motion.SQUASH, m.squash(e), e.radius, radius])
	var b := _scene("hwama", Vector2(200, 0))
	var bm := Motion.new()
	bm.capture(b)
	b.enemies[0].hurt(1.0, b.player.pos, 0.0)
	bm.capture(b)
	if absf(bm.squash(b.enemies[0]).x - 1.0 - Motion.SQUASH_BY * Motion.BIG_SHARE) > EPS:
		out.append("squash: a boss hit is drawn %s" % bm.squash(b.enemies[0]))
	var r := _scene()
	var rm := Motion.new()
	var roll := _frame(["right"])
	roll.pressed["dodge"] = true
	r.step(roll)
	rm.capture(r)
	var landed := false
	for i in Config.ROLL.steps + 2:
		r.step(_frame())
		rm.capture(r)
		if r.player.action == "roll" and rm.squash(r.player) != Vector2.ONE:
			out.append("squash: he is pressed in the middle of his roll")
			break
		landed = landed or (r.player.action != "roll" and rm.squash(r.player) != Vector2.ONE)
	if not landed:
		out.append("squash: he was not pressed coming out of the roll")
	return out


## A walking body rises a pixel between its footfalls, twice a stride, and stands on the ground at each; one standing
## does not; a floating one drifts a pixel up and down.
static func _bob() -> Array:
	var out := []
	var w := _scene()
	var lifts := {}
	var rises := 0
	var was := 0.0
	for i in 41:
		w.step(_frame(["right"]))
		var lift: float = Painter.body_frame(w.player, w.steps).lift
		lifts[lift] = true
		if lift < 0.0 and was == 0.0:
			rises += 1
		was = lift
	if not (lifts.has(0.0) and lifts.has(-Motion.BOB)) or lifts.size() != 2 or rises != 2:
		out.append("bob: over one stride his lifts were %s, rising %d times (want 0 and -%d, twice)" % [lifts.keys(), rises, int(Motion.BOB)])
	var still := _scene()
	still.step(_frame())
	if Painter.body_frame(still.player, still.steps).lift != 0.0:
		out.append("bob: standing still he is lifted")
	var fw := _scene("bul", Vector2(200, 0))
	var drifts := {}
	for i in 120:
		drifts[Painter.enemy_frame(fw.enemies[0], i).lift] = true
	if drifts.size() != 3:
		out.append("bob: a 도깨비불 drifted over %s, not -1 0 1" % [drifts.keys()])
	return out


## A spark is drawn back along its way by the picture's lag, and not at all back while hit-stop holds it in the air.
static func _sparks() -> Array:
	var out := []
	var fx := Effects.new()
	fx.particles.append({ "pos": Vector2(100, 100), "vel": Vector2(120, 0), "life": 1.0, "left": 1.0, "size": 2.0, "drag": 1.0, "color": Color.WHITE })
	var w := _scene()
	w.step(_frame())
	fx.step(w)
	if not fx.moved or fx.particles[0].pos.x != 102.0:
		out.append("sparks: a step moved the spark to %s (moved %s)" % [fx.particles[0].pos, fx.moved])
	w.freeze = 2
	w.step(_frame())
	fx.step(w)
	if fx.moved or fx.particles[0].pos.x != 102.0:
		out.append("sparks: hit-stop did not hold the spark (%s, moved %s)" % [fx.particles[0].pos, fx.moved])
	return out


## 시점 규칙 (docs/CONCEPT.md): crawling, 이무기's head is the one seen from above, turned the way it goes (whatever
## way that is: no side view on the ground); it rears into the side, front or back head only for its jet and as it
## bursts from the water, coming up and settling over a few steps and not in one; its coil does not rear it, and the
## coil's ring is drawn from water, not from its body's segments.
static func _view_rule() -> Array:
	var out := []
	var w := _scene("imugi", Vector2(380, 40), "mulangae")
	var e = w.enemies[0]
	e.cool = 9999
	for i in 90:
		w.step(_frame())
		var body: Array = Painter.imugi_body(e, w.steps)
		var h := Painter.imugi_head(e, body[0] - body[1], e.face)
		if h.rear != 0.0 or h.top != "imu_head_top":
			out.append("view: crawling, its head is %s reared %.1f" % [h.top, h.rear])
			break
		if i > 30 and absf(angle_difference(h.turn, (body[0] - body[1]).angle())) > 0.01:
			out.append("view: its head is turned %.2f, its neck runs %.2f" % [h.turn, (body[0] - body[1]).angle()])
			break
	var turns := {}
	for k in 16:
		turns[snappedf(Painter.imugi_head(e, Vector2.from_angle(TAU * k / 16.0), e.face).turn, 0.01)] = true
	if turns.size() != 16:
		out.append("view: going 16 ways its head from above turned only %d ways" % turns.size())
	for id in ["jet", "dive"]:
		var s := _scene("imugi", Vector2(200, 0), "mulangae")
		var b = s.enemies[0]
		var a: Dictionary = b.T.attacks.filter(func(r): return r.id == id)[0]
		var dir: Vector2 = (s.player.pos - b.pos).normalized()
		b.begin(a, dir, s.warns_for(b, a, dir))
		var rears := {} # the attack's step -> how far it is reared (hit-stop holds a step for several of the world's)
		var last := 0
		for i in 300:
			s.step(_frame())
			if b.state != "attack":
				break
			rears[b.t] = Painter.imugi_rear(b)
			last = b.t
		var from: int = a.telegraph if id == "dive" else Painter.IMU_REAR
		if rears.get(from, 0.0) != 1.0 or rears.get(a.steps - Painter.IMU_REAR - 1, 0.0) != 1.0:
			out.append("view: in its %s it is reared %.2f at step %d" % [id, rears.get(from, 0.0), from])
		var jump := 0.0
		for t in rears:
			if id == "dive" and t < a.telegraph and rears[t] != 0.0:
				out.append("view: it reared before it came out of the water (step %d)" % t)
				break
			if rears.has(t - 1) and not (id == "dive" and t == a.telegraph): # out of the water it bursts up at once
				jump = maxf(jump, absf(rears[t] - rears[t - 1]))
		if jump > 1.0 / Painter.IMU_REAR + EPS or rears[last] > 1.0 / Painter.IMU_REAR + EPS:
			out.append("view: in its %s its head changed by %.2f in one step, ending reared %.2f" % [id, jump, rears[last]])
		var up := Painter.imugi_head(b, Vector2.RIGHT, Vector2.RIGHT)
		if not up.raised.begins_with("imu_head_side") or Painter.imugi_head(b, Vector2.RIGHT, Vector2.DOWN).raised.begins_with("imu_head_side"):
			out.append("view: reared facing right it shows %s" % up.raised)
	var c := _scene("imugi", Vector2(120, 0), "mulangae")
	var ce = c.enemies[0]
	var coil: Dictionary = ce.T.attacks.filter(func(r): return r.id == "coil")[0]
	ce.begin(coil, Vector2.LEFT, c.warns_for(ce, coil, Vector2.LEFT))
	for i in coil.steps - 1:
		c.step(_frame())
		if Painter.imugi_rear(ce) != 0.0:
			out.append("view: its coil reared it")
			break
	for i in 30:
		if not Painter.VIEW_ART.has(Painter.coil_frame(i * 5, i)) or Painter.coil_frame(i * 5, i).begins_with("imu_seg"):
			out.append("view: the coil's ring is drawn with %s" % Painter.coil_frame(i * 5, i))
			break
	return out


## 시점 점검의 나머지: 이무기's shadow under the water lies the way it goes (from where it went under to where it will
## rise), whichever way that is; a ball rolling up or down the screen is the one seen from the front, across it the
## side one, and on the diagonal it keeps what it showed; a frame none of whose parts has a front-seen twin stays as
## it is; a round warning keeps its true circle.
static func _view_fix() -> Array:
	var out := []
	var w := _scene("imugi", Vector2(200, 0), "mulangae")
	var e = w.enemies[0]
	var turns := {}
	for k in 8:
		e.warns = [{ "shape": "circle", "pos": e.pos + Vector2.from_angle(TAU * k / 8.0) * 150.0, "radius": 60.0 }]
		var turn: float = Painter.dive_turn(e)
		turns[snappedf(turn, 0.01)] = true
		if absf(angle_difference(turn, TAU * k / 8.0)) > 0.01:
			out.append("fix: diving toward %.2f its shadow lies at %.2f" % [TAU * k / 8.0, turn])
	if turns.size() != 8:
		out.append("fix: diving 8 ways its shadow lay only %d ways" % turns.size())
	if not Painter.rolls_upright(Vector2.DOWN, false) or not Painter.rolls_upright(Vector2.UP, false) or Painter.rolls_upright(Vector2.RIGHT, true) or Painter.rolls_upright(Vector2.LEFT, true):
		out.append("fix: a ball rolling up or down is not the front one, or one rolling across is")
	var shown := false
	var kinds := {}
	for i in 40:
		shown = Painter.rolls_upright(Vector2.from_angle(PI / 4.0 + (0.05 if i % 2 == 0 else -0.05)), shown)
		kinds[shown] = true
	if kinds.size() != 1:
		out.append("fix: a roll wavering on the diagonal flicked between the two balls")
	if Painter.has_upright("dokkaebi_side_idle0") or Painter.upright_image("ar_arrow") != null:
		out.append("fix: a frame with no front-seen parts was given a front-seen twin")
	for name in ["gb3_side_roll3", "gsr_side_roll3"]:
		var twins: bool = Sprites.SPRITES.has(Sprites.frames()[name].layers.filter(func(l): return l[0] is String and l[0].contains("ball"))[0][0] + "_v")
		if Painter.has_upright(name) != twins:
			out.append("fix: %s has its ball's _v drawn (%s) but the painter's front frame says %s" % [name, twins, Painter.has_upright(name)])
		if Painter.frame_size(name + Painter.UPRIGHT) != Vector2(Sprites.image(name).get_size()):
			out.append("fix: %s seen from the front has no size (the fire and ice over its body are sized by it)" % name)
		if twins and Painter.upright_image(name).get_data() == Sprites.image(name).get_data():
			out.append("fix: %s seen from the front is the same picture" % name)
	return out


## The world does not know it is watched (D4): the bot's expedition with a Motion capturing every step and the
## painter's frames asked for ends exactly as the same expedition alone.
static func _unseen() -> Array:
	var out := []
	var ends := []
	for watched in [false, true]:
		var w := World.new(3, Build.basic())
		var bot := Bot.new()
		var m := Motion.new()
		for i in 2400:
			w.step(bot.frame(w))
			if watched:
				m.capture(w)
				m.blend = 0.5
				for b in Motion.bodies(w):
					m.pos(b)
					m.squash(b)
					if b != w.player and b != w.ally and Painter.ENEMY_ART.has(b.T.art):
						Painter.enemy_frame(b, w.steps, m.face(b, 8))
				for sh in w.shots:
					m.shot_pos(sh)
				Painter.body_frame(w.player, w.steps, m.face(w.player, 8))
		ends.append([w.steps, w.ticks, w.phase, w.segment, w.player.pos, w.player.hp, w.enemies.size(), w.rng.state(),
			w.enemies.map(func(e): return [e.kind, e.pos, e.hp])])
	if ends[0] != ends[1]:
		out.append("unseen: the watched world ended %s, the other %s" % [ends[1].slice(0, 7), ends[0].slice(0, 7)])
	return out
