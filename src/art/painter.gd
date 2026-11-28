## Decides what is painted where, by reading the world (D4): the ground, seals and thorn patches, the enemies'
## ground warnings and the rains' marks, shadows, then the enemies and him from the back of the field to the front,
## each in the view and frame its facing and motion call for, the slash's trails turned to the real aim, and the
## shots in flight. The pictures are src/art/sprites.gd's frames; a spirit tints what its skill draws.
## Bodies face 8 ways (docs/CONCEPT.md, 방향과 모션): the three characters from five drawn views (Sprites.MD_VIEWS),
## the side and diagonals drawn facing right and flipped for the left; an enemy from three (down, side, up).
## Motions step by each frame's own length (Sprites.*_TIMING: frame_at); a skill that a form makes slower or faster
## plays its motion stretched to fit. The basic skills' steps in Config are held to those lengths (A3, problems()).
extends RefCounted

const Sprites := preload("res://src/art/sprites.gd")
const Config := preload("res://src/sim/config.gd")
const Skill := preload("res://src/sim/skill.gd")

## The view for each of the 8 ways, counted clockwise on the screen from right (y is down), and whether it is
## flipped: right, down-right, down, down-left, left, up-left, up, up-right.
const WAYS := [
	["side", false], ["diag_down", false], ["down", false], ["diag_down", true],
	["side", true], ["diag_up", true], ["up", false], ["diag_up", false],
]
const TIMINGS := { "md_swordsman": Sprites.MD_TIMING, "ar": Sprites.AR_TIMING, "do": Sprites.DO_TIMING }
## The frame of each basic skill's motion where it fires or starts cutting (art-1.md, art-2.md): A3 holds the
## skill's step to the sum of the frames before it.
const FIRES := {
	"swordsman": { "main": 2, "skill": 1 }, "archer": { "main": 4, "skill": 2 }, "dosa": { "main": 3, "skill": 2 },
}
const DOK_VIEWS := ["down", "side", "up"]
## The enemies' drawings (art-1.md, art-3.md): by Config.ENEMIES art, their frame lengths, where their feet are in the
## frame, and how many ways they face (4: three views; 8: five). A 도깨비불 floats in every state.
const ENEMY_ART := {
	"dokkaebi": { "timing": Sprites.DOK_TIMING, "feet": Vector2(16.0, 30.0) },
	"bul": { "timing": Sprites.BUL_TIMING, "feet": Vector2(9.0, 21.0) },
	"sut": { "timing": Sprites.SUT_TIMING, "feet": Vector2(16.0, 34.0) },
	"gama": { "timing": Sprites.GAMA_TIMING, "feet": Vector2(28.0, 46.0) },
	"hwama": { "timing": Sprites.HWAMA_TIMING, "feet": Vector2(36.0, 53.0) },
}
## The frame of each enemy attack's motion where its blow lands (after its warning): A3 holds the attack's telegraph
## to pre + the frames before it.
const WARN_FRAMES := { "dokkaebi/attack": 3, "sut/attack": 2, "gama/slam": 3, "gama/charge": 1, "hwama/charge": 1,
	"hwama/pillars": 1, "hwama/summon": 1 }
const WARN_SHAPES := ["circle", "ring", "cone", "line"] # warn_<shape>_fill and _rim (art-3.md)
const WARN_ART := { "circle": Vector2(32, 32), "ring": Vector2(32, 32), "cone": Vector2(32, 46), "line": Vector2(32, 8) }
const ELITE_RING := Vector2(1.0, 0.45) # the elite marker's ring under its feet, squashed onto the ground
const ELITE_FLASH := [150, 10] # every [0] steps its outline shows for [1]
const DECALS := ["sut_ash", "sut_coal", "sut_grass", "sut_ember", "sut_scorch"]
const PROPS := ["sut_kiln", "sut_woodpile", "sut_tree"]
const PROP_SPOTS := [Vector2(70, 80), Vector2(880, 90), Vector2(60, 470), Vector2(890, 480), Vector2(470, 70), Vector2(300, 500), Vector2(700, 60)]
const TILE := 64
const DECAL_EVERY := 7 # one 16 px cell in this many has a decal
const COAL_ARC := 46.0 # how high a thrown coal flies at its top
const PROP_DIM := [1.0, 0.85, 0.7] # props darkened in the deeper segments
const BODY := "%s_%s_%s%d" # art, view, motion, frame
const FEET := Vector2(20.0, 42.0) # where the feet are in a 40x44 character frame: World.player.pos is drawn there
const WAIST := Vector2(0.0, -12.0) # from his feet to his waist, where a slash's arc turns (art-1.md: (20, 30))
const SLASH_PIVOT := Vector2(0.0, 16.0) # the point of fx_slash* that sits on the waist (art-1.md)
const SLASH_REACH := 44.0 # the reach fx_slash* is drawn for
const DASH_TRAIL_AT := Vector2(-18.0, -7.0) # fx_dash's corner, from the waist, before turning: behind him
const SLASH_TAIL := [1, 4, 8] # steps after a sweep's window that fx_slash1, 2, 3 end (0 shows during it)
const SLASH_ABOVE := 0.35 # a slash aimed this far toward the camera (aim.y) is drawn over him, else under
const FLASH := 6 # steps a body shows white after it is hit
const BLINK := 4 # while he cannot be hit again, he blinks every this many steps
const SHADOW := Color(0.04, 0.02, 0.06, 0.32)
const SHADOW_SIZE := Vector2(13.0, 4.0) # half a character's ground shadow's width and height
const WARN := Color(0.86, 0.16, 0.12)
const WARN_FILL := [0.12, 0.38] # the warning's fill alpha when the weapon rises and as it lands
const WARN_RING := 0.8
const SEAL_SIZE := Vector2(56.0, 28.0) # do_seal*: drawn for a circle of radius 28
const SEAL_PULSE := 8 # steps per seal frame
const MARK_RADIUS := 20.0 # ar_rain_mark is drawn for this radius
const FALL_HEIGHT := 90.0 # how high a rain's arrows start
const CHARM_FLAP := 6 # steps per flying charm frame
const THORNS := 6 # stuck arrows drawn in a thorn patch
const TINT := 0.55 # how far a spirit's colour tints white
const HARD_LOOK := Color(0.72, 0.74, 0.8) # the test enemy bulgasari: a grey dokkaebi until it is drawn
const LOOKS := { # how an effect on an enemy tints it
	"frozen": Color(0.6, 0.85, 1.0), "slow": Color(0.78, 0.9, 1.0), "burn": Color(1.0, 0.78, 0.6), "root": Color(0.8, 1.0, 0.75),
}
const SHAKE_MARGIN := 16.0
const GROUND_EDGE := [Color("#5a4636"), Color("#4a4448"), Color("#3e3a48")] # beyond the field, by depth, under the shake

var textures := {} # "<frame>|<flipped>|<white>" -> ImageTexture, made on first use
var grounds := {} # depth -> the ground's ImageTexture, made on first use


func ground_texture(depth: int) -> ImageTexture:
	if not grounds.has(depth):
		grounds[depth] = ImageTexture.create_from_image(ground_image(depth))
	return grounds[depth]


## Every frame name the painter may look up in Sprites (A2 holds that each is drawn).
static func names() -> Array:
	var out := []
	for art in TIMINGS:
		for view in Sprites.MD_VIEWS:
			for motion in TIMINGS[art]:
				for i in TIMINGS[art][motion].size():
					out.append(BODY % [art, view, motion, i])
	for art in ENEMY_ART:
		var t: Dictionary = ENEMY_ART[art].timing
		for view in (Sprites.MD_VIEWS if _ways(art) == 8 else DOK_VIEWS):
			for motion in t:
				if motion == "die":
					continue
				for i in t[motion].size():
					out.append(BODY % [art, view, motion, i])
	for shape in WARN_SHAPES:
		out.append_array(["warn_%s_fill" % shape, "warn_%s_rim" % shape])
	for d in 3:
		out.append("sut_ground%d" % d)
		for decal in DECALS:
			out.append("%s%d" % [decal, d])
	out.append_array(PROPS)
	for i in 3:
		out.append_array(["fx_burn%d" % i, "fx_trail%d" % i])
	for i in 4:
		out.append("fx_pillar%d" % i)
	out.append_array(["sut_coal_fly0", "sut_coal_fly1"])
	for i in 4:
		out.append("fx_slash%d" % i)
	out.append_array(["fx_dash", "ar_arrow", "ar_rain_fall", "ar_rain_stuck", "ar_rain_mark", "do_charm_fly0",
		"do_charm_fly1", "do_seal0", "do_seal1", "do_seal2"])
	return out


## A2: the names it needs that Sprites does not draw. A3: the basic skills' step counts (Config) that do not match
## the frame lengths of the motions that show them. Each as a message; empty when all hold.
static func problems() -> Array:
	var have := Sprites.frames()
	var out := []
	for name in names():
		if not (have.has(name) or Sprites.SPRITES.has(name) or Sprites.HALVES.has(name)):
			out.append("[A2] the painter needs %s, which src/art/sprites.gd does not draw" % name)
	out.append_array(timing_problems(TIMINGS, Sprites.DOK_TIMING))
	return out


## A3, given the frame lengths (so the selftest can hand it wrong ones).
static func timing_problems(timings: Dictionary, dok: Dictionary) -> Array:
	var out := []
	var want := []
	for c in Config.CHARACTERS:
		var ch: Dictionary = Config.CHARACTERS[c]
		var t: Dictionary = timings[ch.art]
		var main: Dictionary = ch.main
		var sk: Dictionary = ch.skill
		var hit: int = main.sweeps[0].from if main.kind == "melee" else main.fire
		want.append(["%s main steps" % c, main.steps, _sum(t.attack, t.attack.size())])
		want.append(["%s main fires" % c, hit, _sum(t.attack, FIRES[c].main)])
		var m: Array = t[ch.skill_motion]
		if sk.kind == "rush":
			want.append(["%s rush windup" % c, sk.windup, _sum(m, FIRES[c].skill)])
			want.append(["%s rush windup + move" % c, sk.windup + sk.move, _sum(m, 3)])
			want.append(["%s rush (all)" % c, Skill.rush_steps(sk), _sum(m, m.size())])
		else:
			want.append(["%s skill steps" % c, sk.steps, _sum(m, m.size())])
			want.append(["%s skill fires" % c, sk.fire, _sum(m, FIRES[c].skill)])
		want.append(["%s roll" % c, Config.ROLL.steps, _sum(t.roll, t.roll.size())])
		want.append(["%s hurt" % c, Config.PLAYER.hurt, _sum(t.hit, t.hit.size())])
	for k in Config.ENEMIES:
		var en: Dictionary = Config.ENEMIES[k]
		var et: Dictionary = dok if en.art == "dokkaebi" else ENEMY_ART[en.art].timing
		for a in en.attacks:
			var key: String = "%s/%s" % [en.art, a.motion]
			if not WARN_FRAMES.has(key):
				continue
			var m: Array = et[a.motion]
			want.append(["%s %s steps" % [k, a.id], a.steps, a.get("pre", 0) + _sum(m, m.size())])
			want.append(["%s %s telegraph" % [k, a.id], a.telegraph, a.get("pre", 0) + _sum(m, WARN_FRAMES[key])])
	for w in want:
		if w[1] != w[2]:
			out.append("[A3] %s is %d steps but the frames that show it last %d (Sprites.*_TIMING). Fix: make them agree, in Config or with the art session." % w)
	return out


static func _sum(timing: Array, count: int) -> int:
	var n := 0
	for i in count:
		n += timing[i]
	return n


## Which frame of a motion shows ticks steps into it, each frame lasting its own length. A length of 0 holds that
## frame for good. A looping motion starts over after its last frame; one that does not stays on its last.
static func frame_at(timing: Array, ticks: int, loop: bool) -> int:
	var total := 0
	for d in timing:
		if d <= 0:
			total = 0
			break
		total += d
	if loop and total > 0:
		ticks = posmod(ticks, total)
	var end := 0
	for i in timing.size():
		if timing[i] <= 0:
			return i
		end += timing[i]
		if ticks < end:
			return i
	return timing.size() - 1


## Which of the 8 ways (WAYS) a facing is: the nearest, counted clockwise from right.
static func way(face: Vector2) -> int:
	return posmod(roundi(face.angle() / (TAU / WAYS.size())), WAYS.size())


## His frame now: { name, flipped, motion, index }. The motion follows what he is doing (Player.action); a skill's
## motion is stretched to the skill's own steps (a form or an option makes it slower or faster).
static func body_frame(p, steps: int) -> Dictionary:
	var ch: Dictionary = Config.CHARACTERS[p.character]
	var timing: Dictionary = TIMINGS[ch.art]
	var motion := "idle"
	var ticks := steps
	var loop := true
	match p.action:
		"dead":
			motion = "fall"
		"hurt":
			motion = "hit"
		"roll":
			motion = "roll"
		"attack":
			motion = "attack"
		"skill":
			motion = ch.skill_motion
	if motion != "idle":
		ticks = maxi(0, p.act_t - 1)
		loop = false
		var s = p.current()
		if s != null:
			ticks = int(ticks * float(_sum(timing[motion], timing[motion].size())) / s.steps)
	elif p.vel != Vector2.ZERO:
		motion = "walk"
		ticks = maxi(0, p.walk_steps - 1)
	var w: Array = WAYS[way(p.face)]
	var i := frame_at(timing[motion], ticks, loop)
	return { "name": BODY % [ch.art, w[0], motion, i], "flipped": w[1], "motion": motion, "index": i }


## How many ways an enemy's drawing faces: 8 for the elites and the boss (five views), else 4 (three).
static func _ways(art: String) -> int:
	return 8 if art == "gama" or art == "hwama" else 4


## An enemy's frame now, the same way: its views (the side, and for 8 ways the diagonals, flipped when it faces left),
## its attack's motion (a boss holds its first frame through its pre) or its walk or breath.
static func enemy_frame(e, steps: int) -> Dictionary:
	var art: String = e.T.art
	var timing: Dictionary = ENEMY_ART[art].timing
	var view := "side"
	var flipped := false
	if _ways(art) == 8:
		var w: Array = WAYS[way(e.face)]
		view = w[0]
		flipped = w[1]
	else:
		view = "side" if absf(e.face.x) > absf(e.face.y) else ("up" if e.face.y < 0.0 else "down")
		flipped = view == "side" and e.face.x < 0.0
	var motion := "idle"
	var ticks: int = steps + e.id * 7 # so a crowd does not breathe as one
	var loop := true
	if e.state == "attack" and e.stagger == 0 and timing.has(e.attack.motion):
		motion = e.attack.motion
		ticks = maxi(0, e.t - 1 - e.attack.get("pre", 0))
		loop = false
	elif e.vel != Vector2.ZERO and timing.has("walk"):
		motion = "walk"
		ticks = maxi(0, e.walk_steps - 1)
	if art == "bul":
		motion = "float"
		loop = true
	var i := frame_at(timing[motion], ticks, loop)
	return { "name": BODY % [art, view, motion, i], "flipped": flipped, "motion": motion, "index": i, "feet": ENEMY_ART[art].feet }


## The tint a spirit gives what its skill draws (white without one).
static func tint(s: Dictionary) -> Color:
	var sp: String = s.get("spirit", "")
	return Color.WHITE.lerp(Config.SPIRITS[sp].color, TINT) if sp != "" else Color.WHITE


## How an enemy looks under its effects (and as the grey test enemy).
static func look(e) -> Color:
	var c := HARD_LOOK if e.kind == "bulgasari" else Color.WHITE
	if e.frozen > 0:
		return c * LOOKS.frozen
	if e.burning():
		c *= LOOKS.burn
	if e.slow_left > 0:
		c *= LOOKS.slow
	if e.root > 0:
		c *= LOOKS.root
	return c


## The texture of a frame, flipped and as a white silhouette if asked: made once, then kept.
func texture(name: String, flipped := false, white := false) -> ImageTexture:
	var key := "%s|%s|%s" % [name, flipped, white]
	if not textures.has(key):
		var img := Sprites.image(name)
		if flipped:
			img.flip_x()
		if white:
			for y in img.get_height():
				for x in img.get_width():
					var c := img.get_pixel(x, y)
					if c.a > 0.0:
						img.set_pixel(x, y, Color(1.0, 1.0, 1.0, c.a))
		textures[key] = ImageTexture.create_from_image(img)
	return textures[key]


func draw(canvas: CanvasItem, world) -> void:
	var depth: int = Config.SEGMENTS[world.segment].depth
	canvas.draw_rect(Rect2(-Vector2.ONE * SHAKE_MARGIN, Config.VIEW + Vector2.ONE * SHAKE_MARGIN * 2.0), GROUND_EDGE[depth]) # no band shows when the screen shakes
	canvas.draw_texture(ground_texture(depth), Vector2.ZERO)
	for z in world.zones:
		_zone(canvas, z, world.steps)
	for h in world.hazards:
		_hazard(canvas, h, world.steps)
	for e in world.enemies:
		if e.warning():
			var done: float = float(e.t) / e.attack.telegraph
			for w in e.warns:
				_warning(canvas, w, done)
	for c in world.coals:
		_warning(canvas, c.warn, 1.0 - float(c.at - world.ticks) / c.flight)
	for r in world.rains:
		_rain_mark(canvas, r, world.ticks)
	var p = world.player
	_shadow(canvas, p.pos, SHADOW_SIZE)
	for e in world.enemies:
		_shadow(canvas, e.pos, Vector2(e.T.radius, e.T.radius * 0.32))
		if e.elite or e.boss:
			_elite_ring(canvas, e)
	var bodies: Array = world.enemies.duplicate()
	bodies.append(p)
	bodies.sort_custom(func(a, b): return a.pos.y < b.pos.y)
	for b in bodies:
		if b == p:
			_hero(canvas, p, world.steps)
		else:
			_enemy(canvas, b, world.steps)
	for sh in world.shots:
		_shot(canvas, sh, world.steps)
	for c in world.coals:
		_coal(canvas, c, world.ticks)
	for r in world.rains:
		_rain_fall(canvas, r, world.ticks)


func _enemy(canvas: CanvasItem, e, steps: int) -> void:
	var f := enemy_frame(e, steps)
	var at: Vector2 = (e.pos - f.feet).round()
	var white: bool = e.T.stagger > 0 and e.stagger > e.T.stagger - FLASH
	if (e.elite or e.boss) and (steps + e.id * 13) % ELITE_FLASH[0] < ELITE_FLASH[1]:
		var glow := texture(f.name, f.flipped, true)
		var c := Color(Config.PLACES[Config.PLACE].colour, 0.8)
		for off in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			canvas.draw_texture(glow, at + off, c)
	canvas.draw_texture(texture(f.name, f.flipped, white), at, Color.WHITE if white else look(e))


## The marker every elite (and the boss) wears (자는 동안 정한 것): a ring of the place's colour under its feet.
func _elite_ring(canvas: CanvasItem, e) -> void:
	var c: Color = Config.PLACES[Config.PLACE].colour
	canvas.draw_set_transform(e.pos.round(), 0.0, ELITE_RING)
	canvas.draw_arc(Vector2.ZERO, e.T.radius + 6.0, 0.0, TAU, 40, Color(c, 0.9), 2.0)
	canvas.draw_arc(Vector2.ZERO, e.T.radius + 9.0, 0.0, TAU, 40, Color(c, 0.35), 2.0)
	canvas.draw_set_transform(Vector2.ZERO)


func _hero(canvas: CanvasItem, p, steps: int) -> void:
	var f := body_frame(p, steps)
	var tex := texture(f.name, f.flipped, f.motion == "hit" and p.act_t <= FLASH)
	var big: bool = tex.get_size() != Vector2(Sprites.MD_SIZE) # an action frame: the character sits at MD_ACT_AT in it
	var origin := FEET + (Vector2(Sprites.MD_ACT_AT) if big else Vector2.ZERO)
	var feet: Vector2 = p.pos.round()
	var above: bool = p.aim.y >= SLASH_ABOVE
	var s = p.current()
	var melee: bool = s != null and s.kind == "melee"
	if melee and not above:
		_slash_trails(canvas, p, s)
	if s != null and s.kind == "rush":
		_dash_trail(canvas, p, s)
	var blink: bool = p.invuln > 0 and f.motion != "hit" and f.motion != "fall" and (steps / BLINK) % 2 == 1
	canvas.draw_texture(tex, feet - origin, Color(1.0, 1.0, 1.0, 0.35 if blink else 1.0))
	if melee and above:
		_slash_trails(canvas, p, s)


## Each sweep's arc while it cuts and just after (fx_slash0..3), turned to the aim plus the sweep's angle around his
## waist, sized to its reach and narrowed to its arc (a wide one is two arcs). Aimed left it is also flipped top to
## bottom, so it sweeps the same way round as aimed right.
func _slash_trails(canvas: CanvasItem, p, s: Dictionary) -> void:
	for sw in s.sweeps:
		var q: int = p.act_t - sw.from
		var long: int = sw.until - sw.from
		if q < 0:
			continue
		var n := 0 if q <= long else -1
		for k in SLASH_TAIL.size():
			if n < 0 and q <= long + SLASH_TAIL[k]:
				n = k + 1
		if n < 0:
			continue
		var dir: Vector2 = p.aim.rotated(sw.angle)
		var flip := -1.0 if dir.x < 0.0 else 1.0
		var narrow: float = clampf(sw.half_arc / (PI / 2.0), 0.25, 1.0)
		var size := Vector2(sw.reach / SLASH_REACH, narrow * flip * sw.reach / SLASH_REACH)
		var turns: Array = [0.0] if sw.half_arc <= PI / 2.0 + 0.1 else [sw.half_arc - PI / 2.0, PI / 2.0 - sw.half_arc]
		for turn in turns:
			canvas.draw_set_transform(p.pos.round() + WAIST, dir.angle() + turn, size)
			canvas.draw_texture(texture("fx_slash%d" % n), -SLASH_PIVOT, tint(s))
	canvas.draw_set_transform(Vector2.ZERO)


func _dash_trail(canvas: CanvasItem, p, s: Dictionary) -> void:
	if Skill.rush_phase(s, p.act_t)[0] != "move":
		return
	canvas.draw_set_transform(p.pos.round() + WAIST, p.aim.angle())
	canvas.draw_texture(texture("fx_dash"), DASH_TRAIL_AT, tint(s))
	canvas.draw_set_transform(Vector2.ZERO)


## A shot in flight: the archer's arrow or the dosa's flapping charm, turned the way it flies.
func _shot(canvas: CanvasItem, sh: Dictionary, steps: int) -> void:
	var name := "ar_arrow" if sh.spec.character == "archer" else "do_charm_fly%d" % ((steps / CHARM_FLAP) % 2)
	var tex := texture(name)
	canvas.draw_set_transform(sh.pos.round(), sh.dir.angle())
	canvas.draw_texture(tex, -tex.get_size() / 2.0, tint(sh.spec))
	canvas.draw_set_transform(Vector2.ZERO)


## Where a rain will land: its ring, on the ground.
func _rain_mark(canvas: CanvasItem, r: Dictionary, ticks: int) -> void:
	var tex := texture("ar_rain_mark")
	var k: float = r.radius / MARK_RADIUS
	canvas.draw_set_transform(r.pos.round(), 0.0, Vector2(k, k))
	canvas.draw_texture(tex, -tex.get_size() / 2.0, tint(r.spec))
	canvas.draw_set_transform(Vector2.ZERO)


## A rain's arrows coming down on their mark.
func _rain_fall(canvas: CanvasItem, r: Dictionary, ticks: int) -> void:
	var left: float = float(r.at - ticks) / r.spec.delay
	var tex := texture("ar_rain_fall")
	for i in 3:
		var off := Vector2((i - 1) * r.radius * 0.5, -FALL_HEIGHT * left - i * 6.0)
		canvas.draw_texture(tex, (r.pos + off - tex.get_size() / 2.0).round(), tint(r.spec))


## A seal (pulsing, sized to its radius or stretched along its band) or a patch of stuck arrows.
func _zone(canvas: CanvasItem, z: Dictionary, steps: int) -> void:
	if z.what == "thorns":
		var stuck := texture("ar_rain_stuck")
		for i in THORNS:
			var at: Vector2 = z.pos + Vector2.from_angle(TAU * i / THORNS + i) * z.radius * (0.3 + 0.12 * (i % 3))
			canvas.draw_texture(stuck, (at - stuck.get_size() / 2.0).round(), tint(z.spec))
		return
	var tex := texture("do_seal%d" % ((steps / SEAL_PULSE) % 3))
	if z.shape == "band":
		canvas.draw_set_transform(z.pos.round(), z.dir.angle(), Vector2(z.length / SEAL_SIZE.x, z.width / SEAL_SIZE.y))
		canvas.draw_texture(tex, Vector2(0.0, -SEAL_SIZE.y / 2.0), tint(z.spec))
	else:
		var k: float = z.radius / (SEAL_SIZE.x / 2.0)
		canvas.draw_set_transform(z.pos.round(), 0.0, Vector2(k, k))
		canvas.draw_texture(tex, -SEAL_SIZE / 2.0, tint(z.spec))
	canvas.draw_set_transform(Vector2.ZERO)


func _shadow(canvas: CanvasItem, at: Vector2, size: Vector2) -> void:
	canvas.draw_set_transform(at.round(), 0.0, size / size.x)
	canvas.draw_circle(Vector2.ZERO, size.x, SHADOW)
	canvas.draw_set_transform(Vector2.ZERO)


## An enemy's ground warning (World.in_shape's shapes), done of 1: art-3.md's red fill growing inside its rim, sized
## and turned by the shape's numbers. Drawn flat to match the ground the blow is reckoned on.
func _warning(canvas: CanvasItem, w: Dictionary, done: float) -> void:
	var shape: String = w.shape
	var art: Vector2 = WARN_ART[shape]
	var fill := texture("warn_%s_fill" % shape)
	var rim := texture("warn_%s_rim" % shape)
	match shape:
		"line":
			var k := Vector2(w.length / art.x, w.width / art.y)
			canvas.draw_set_transform(w.pos.round(), w.dir.angle(), k)
			canvas.draw_texture(fill, Vector2(0.0, -art.y / 2.0), Color(1, 1, 1, lerpf(0.35, 1.0, done)))
			canvas.draw_texture(rim, Vector2(0.0, -art.y / 2.0))
			canvas.draw_set_transform(w.pos.round(), w.dir.angle(), Vector2(k.x * done, k.y))
			canvas.draw_texture(fill, Vector2(0.0, -art.y / 2.0))
		"cone":
			var kc: float = w.radius / art.x
			canvas.draw_set_transform(w.pos.round(), w.dir.angle(), Vector2(kc, kc))
			canvas.draw_texture(fill, Vector2(0.0, -art.y / 2.0), Color(1, 1, 1, lerpf(0.35, 1.0, done)))
			canvas.draw_texture(rim, Vector2(0.0, -art.y / 2.0))
		_:
			var k2: float = w.radius / (art.x / 2.0)
			canvas.draw_set_transform(w.pos.round(), 0.0, Vector2(k2, k2))
			canvas.draw_texture(fill, -art / 2.0, Color(1, 1, 1, lerpf(0.35, 1.0, done)))
			canvas.draw_texture(rim, -art / 2.0)
			canvas.draw_set_transform(w.pos.round(), 0.0, Vector2(k2, k2) * maxf(done, 0.05))
			canvas.draw_texture(fill, -art / 2.0, Color(1, 1, 1, 0.7))
	canvas.draw_set_transform(Vector2.ZERO)


## A burning patch: flames on the ground (fx_burn) or a fire trail (fx_trail) along a charge's line; a pillar's
## patch shows the pillar (fx_pillar) as it rises and dies.
func _hazard(canvas: CanvasItem, h: Dictionary, steps: int) -> void:
	var flicker: int = (steps / 6 + int(h.pos.x)) % 3
	if h.shape == "line":
		var piece := texture("fx_trail%d" % flicker)
		var n: int = maxi(1, int(h.length / piece.get_width()))
		for i in n:
			var at: Vector2 = h.pos + h.dir * (i + 0.5) * h.length / n
			canvas.draw_texture(piece, (at - piece.get_size() / 2.0).round())
		return
	var burn := texture("fx_burn%d" % flicker)
	var k: float = maxf(1.0, h.radius * 2.0 / burn.get_width())
	canvas.draw_set_transform(h.pos.round(), 0.0, Vector2(k, k))
	canvas.draw_texture(burn, -burn.get_size() / 2.0)
	canvas.draw_set_transform(Vector2.ZERO)


## A thrown coal on its arc from the hand to its mark.
func _coal(canvas: CanvasItem, c: Dictionary, ticks: int) -> void:
	var done: float = 1.0 - float(c.at - ticks) / c.flight
	var at: Vector2 = c.from.lerp(c.to, done) + Vector2(0.0, -COAL_ARC * 4.0 * done * (1.0 - done) - 14.0 * (1.0 - done))
	var tex := texture("sut_coal_fly%d" % ((ticks / 4) % 2))
	canvas.draw_texture(tex, (at - tex.get_size() / 2.0).round())


## The ground of a depth of 숯가마골 (art-3.md): its tile repeated, flipped by a fixed hash so it does not line up,
## decals where a hash of the cell puts them, and props round the edges, darker deeper. The same every run.
static func ground_image(depth: int) -> Image:
	var img := Image.create_empty(int(Config.VIEW.x), int(Config.VIEW.y), false, Image.FORMAT_RGBA8)
	var tile := Sprites.image("sut_ground%d" % depth)
	for ty in ceili(Config.VIEW.y / TILE):
		for tx in ceili(Config.VIEW.x / TILE):
			var t := tile.duplicate()
			var turn := _hash(tx, ty) % 4
			if turn & 1:
				t.flip_x()
			if turn & 2:
				t.flip_y()
			img.blit_rect(t, Rect2i(0, 0, TILE, TILE), Vector2i(tx * TILE, ty * TILE))
	var cell := 16
	for cy in int(Config.VIEW.y) / cell:
		for cx in int(Config.VIEW.x) / cell:
			var h := _hash(cx + 101, cy + 7)
			if h % DECAL_EVERY != 0:
				continue
			var decal := Sprites.image("%s%d" % [DECALS[(h >> 7) % DECALS.size()], depth])
			var at := Vector2i(cx * cell + (h >> 3) % 8, cy * cell + (h >> 11) % 8)
			img.blend_rect(decal, Rect2i(Vector2i.ZERO, decal.get_size()), at)
	for i in PROP_SPOTS.size():
		var prop := Sprites.image(PROPS[i % PROPS.size()])
		if PROP_DIM[depth] < 1.0:
			for y in prop.get_height():
				for x in prop.get_width():
					var c := prop.get_pixel(x, y)
					prop.set_pixel(x, y, Color(c.r * PROP_DIM[depth], c.g * PROP_DIM[depth], c.b * PROP_DIM[depth], c.a))
		img.blend_rect(prop, Rect2i(Vector2i.ZERO, prop.get_size()), Vector2i(PROP_SPOTS[i]) - prop.get_size() / 2)
	return img


static func _hash(x: int, y: int) -> int:
	var h := (x * 73856093) ^ (y * 19349663)
	h = (h ^ (h >> 13)) * 1274126177
	return absi(h ^ (h >> 16))
