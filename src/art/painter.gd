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
const Field := preload("res://src/sim/field.gd")
const Config := preload("res://src/sim/config.gd")
const Skill := preload("res://src/sim/skill.gd")
const Motion := preload("res://src/art/motion.gd")
const Decor := preload("res://src/art/decor.gd")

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
## The enemies' drawings (art-1, art-3, art-5): by Config.ENEMIES art, their frame lengths, where their feet are in
## the frame (null: from the drawing's own size, half its width and 2 above its foot: the 불가사리, redrawn bigger),
## how many ways they face (4: three views; 8: five, the diagonals falling back to the side where not drawn) and the
## prefixes their frames go by (a 그슨대's stage, 거대 불가사리's armour layers left). A 도깨비불 and a 그슨대 float.
const ENEMY_ART := {
	"dokkaebi": { "timing": Sprites.DOK_TIMING, "feet": Vector2(16.0, 30.0), "ways": 4 },
	"bul": { "timing": Sprites.BUL_TIMING, "feet": Vector2(9.0, 21.0), "ways": 4, "float": true },
	"sut": { "timing": Sprites.SUT_TIMING, "feet": Vector2(16.0, 34.0), "ways": 4 },
	"gama": { "timing": Sprites.GAMA_TIMING, "feet": Vector2(28.0, 78.0), "ways": 8 },
	"hwama": { "timing": Sprites.HWAMA_TIMING, "feet": Vector2(59.0, 135.0), "ways": 8 }, # art-18.md (A18b)
	"mul": { "timing": Sprites.MUL_TIMING, "feet": Vector2(20.0, 32.0), "ways": 4 },
	"gsd": { "timing": Sprites.GSD_TIMING, "feet": null, "ways": 4, "float": true, "prefixes": ["gsd1", "gsd2", "gsd3"] },
	"jara": { "timing": Sprites.JARA_TIMING, "feet": Vector2(24.0, 59.0), "ways": 8 },
	"gsr": { "timing": Sprites.GSR_TIMING, "feet": null, "ways": 4 },
	"soe": { "timing": Sprites.SOE_TIMING, "feet": Vector2(24.0, 30.0), "ways": 4 },
	"pul": { "timing": Sprites.PUL_TIMING, "feet": Vector2(28.0, 57.0), "ways": 8 },
	"gb": { "timing": Sprites.GB_TIMING, "feet": Vector2(58.0, 93.0), "ways": 8, "prefixes": ["gb0", "gb1", "gb2", "gb3"] }, # art-18.md (A18b)
	"eod": { "timing": Sprites.EOD_TIMING, "feet": null, "ways": 4, "prefixes": ["eod1", "eod2", "eod3", "eod4"], "rest": "approach" },
	"chasa": { "timing": Sprites.CHASA_TIMING, "feet": Vector2(52.0, 121.0), "ways": 8 }, # art-18.md (A18b)
}
## 이무기 is drawn from parts the painter joins (art-5.md), not frames.
const IMUGI_PARTS := ["imu_head_side", "imu_head_side_open", "imu_head_down", "imu_head_down_open", "imu_head_up",
	"imu_seg0", "imu_seg1", "imu_seg_mid", "imu_seg_small", "imu_tail", "imu_seg_bend0", "imu_seg_bend1", "imu_seg_mid_bend",
	"imu_seg_small_bend", "imu_tail0", "imu_tail1", "imu_tail2", "fx_dive0", "fx_dive1", "fx_dive2", "fx_burst0", "fx_burst1",
	"fx_burst2", "fx_jet_seg", "fx_jet_tip"]
## The rest of art-5's pieces it draws: the grabbing hand, sprays, gusts, hardening rings, molten pools, broken
## armour, flying scraps.
const PLACE_FX := ["mul_hand", "mul_reach", "fx_spray0", "fx_spray1", "fx_spray2", "fx_wind0", "fx_wind1", "fx_wind2",
	"fx_harden0", "fx_harden1", "fx_harden2", "fx_molten0", "fx_molten1", "fx_molten2", "fx_shards0", "fx_shards1",
	"fx_shards2", "soe_scrap0", "soe_scrap1"]
## The frame of each enemy attack's motion where its blow lands (after its warning): A3 holds the attack's telegraph
## to pre + the frames before it.
const WARN_FRAMES := { "dokkaebi/attack": 3, "sut/attack": 2, "gama/slam": 3, "gama/charge": 1, "hwama/charge": 1,
	"hwama/pillars": 1, "hwama/summon": 1, "mul/pull": 2, "jara/spit": 2, "gsr/roll": 2, "soe/spin": 2, "pul/blow": 2,
	"pul/harden": 2, "gb/roll": 2, "eod/pounce": 2, "chasa/chain": 2, "chasa/write": 1, "chasa/cast": 2 }
const WARN_SHAPES := ["circle", "ring", "cone", "line"] # warn_<shape>_fill and _rim (art-3.md)

const ELITE_RING := Vector2(1.0, 0.45) # the elite marker's ring under its feet, squashed onto the ground
const ELITE_FLASH := [150, 10] # every [0] steps its outline shows for [1]
const PROPS: int = Config.FIELD_OBJECTS.spots # spots on a segment's ground: its objects first (Field.layout), props on the rest
const PROP_BAND: Array = Config.FIELD_OBJECTS.band # how far in from the field's edge a prop stands (Field.spots)
const PROP_CLEAR: float = Config.FIELD_OBJECTS.clear
const TILE := 64
const TILE_VARIANTS := [["", 3], ["_b", 3], ["_c", 1]] # a ground tile's drawings and how often each is laid: _c carries the rare things (shallow water, slag), so it is the rare one (art-7.md)
const DECAL_EVERY := 14 # one 16 px cell in this many has a decal
const BLOTCH := 4 # the ground's big faint patches are reckoned in cells of this many pixels
const BLOTCH_SPANS := [256.0, 96.0] # the patches' size, and the smaller wobble on their edges
const BLOTCH_SHADES := [Color(0, 0, 0, 0.09), Color(0, 0, 0, 0.04), Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.035), Color(1, 1, 1, 0.07)]
const COAL_ARC := 46.0 # how high a thrown coal flies at its top
const PROP_DIM := [1.0, 0.85, 0.7] # props darkened in the deeper segments
const FLY_FROM := { "spray": [20.0, -42.0], "wind": [24.0, -22.0] } # 자라 장군's mouth now it stands, 풀무 귀신's bellows: [px ahead of the feet, px up]
const FLY_OPEN := 12 # steps 이무기 keeps its mouth open after its jet
## 이무기의 움직임 (art-13.md): a segment turned more than IMU_BEND radians from the next shows bent; the tail's fin waves
## 0 1 2 1 a frame every IMU_TAIL_TICK steps; the slow ripple sways a segment up to IMU_RIPPLE px (most at the tail).
const IMU_BEND := 0.16
const IMU_STRAIGHT := 0.1 # a segment shown bent stays bent until its turn is under this (Motion.bent)
const IMU_TAIL_WAVE := [0, 1, 2, 1]
const IMU_TAIL_TICK := 8
const IMU_RIPPLE := 3.0
const IMU_RIPPLE_SPEED := 0.06
const IMU_RIPPLE_STEP := 0.7
## 시점 규칙 (docs/CONCEPT.md, view-rule.md): on the ground 이무기's head is the one seen from above (imu_head_top,
## its snout along +x), turned the way it goes; the side, front and back heads show only while it rears: rising from
## the water and for its jet. It rears and settles over IMU_REAR steps, the two heads crossing, the reared one lifted
## IMU_LIFT px. Its coil's ring is water (fx_imu_coil0..2 along the ring), not scales. Art A15 draws these; until
## Sprites has them the painter draws plain shapes of the same size in their place (VIEW_ART: not yet held by A2).
const VIEW_ART := ["imu_head_top", "imu_head_top_open", "fx_imu_coil0", "fx_imu_coil1", "fx_imu_coil2"]
const IMU_REAR := 8
const IMU_LIFT := 8.0
const IMU_TOP_SHAPE := [Vector2(-34, -12), Vector2(-22, -19), Vector2(-4, -20), Vector2(12, -14), Vector2(30, -8), Vector2(37, 0),
	Vector2(30, 8), Vector2(12, 14), Vector2(-4, 20), Vector2(-22, 19), Vector2(-34, 12)]
const IMU_TOP_INKS := [Color("#33508f"), Color("#1c2a55"), Color("#f2c84b"), Color("#c8343a"), Color("#e9e2c4")] # skin, line, eyes, mouth, horns
## 시점 점검의 나머지 (view-fix.md). A ball rolling up or down the screen shows the ball seen from the front: each
## part X of its frame that has an X_v drawn (art A16: gb_ball0_v, gb_ballplate1_0_v, gsr_ball0_v ...) is swapped
## for it; with none drawn the frame stays as it is. UPRIGHT marks such a frame's texture. A warning's circle keeps
## its true shape (the blow is reckoned on that circle); it is set on the ground by its rim alone: the far half
## (the top) fainter, the near half (the bottom) heavier with a darker line under it.
const UPRIGHT := "@v"
const WARN_FAR := 0.6 # the far half of a round warning's rim, of its alpha
const WARN_NEAR := 1.5 # px the near half's rim is thicker by
const WARN_UNDER := 0.6 # how dark the line under the near half is, of the rim's colour
const WARN_SOFT := 0.85 # a round warning's fill, of what it was: a little lighter, so the ground shows through
const COIL_TICK := 8 # steps a frame of the ring's water shows
const COIL_PIECE := 40.0 # px of the ring a piece covers where art has not drawn one
const COIL_INKS := [Color(0.45, 0.65, 0.9, 0.3), Color(0.82, 0.93, 1.0, 0.85)] # the band, and the ripples on it
const COIL_TURN := 0.012 # radians the ring's water goes round a step
const ALLY_RING := Color(0.75, 0.95, 1.0, 0.7)
const FOG_BANDS := [[140.0, 0, 0.15], [330.0, 1, -0.1], [470.0, 0, 0.08]] # 물안개 나루's mist: [y, strip, px a step]
const BODY := "%s_%s_%s%d" # art, view, motion, frame
## 저승 어귀's pieces (art-6.md): the 혼 and its scattering, 저승차사's chain, weight and the name mark over his head,
## its cast of each place, the rift on the choice screen.
const UNDERWORLD_FX := ["hon_float0", "hon_float1", "hon_float2", "hon_float3", "hon_scatter0", "hon_scatter1", "hon_scatter2",
	"chasa_chain", "chasa_weight", "chasa_mark0", "chasa_mark1", "chasa_mark2", "fx_chasa_fire0", "fx_chasa_fire1",
	"fx_chasa_fire2", "fx_chasa_water0", "fx_chasa_water1", "fx_chasa_water2", "fx_chasa_metal0", "fx_chasa_metal1",
	"fx_chasa_metal2", "rift0", "rift1", "rift2"]
const CHASA_FX := { "sutgamagol": "fire", "mulangae": "water", "soebu": "metal" } # its cast's look, by the place it came through
const CHASA_FX_AT := Vector2(8.0, 4.0) # where on its 64 px frame the cast's look goes
const RIM := Color(0.72, 0.85, 1.0, 0.55) # 저승차사's faint rim (자는 동안 정한 것, A6): pale blue, one pixel
## art-detail.md: what a spirit leaves on an enemy (its own colours, about 6 ticks a frame), the forms' trails (white,
## tinted by the spirit: Painter.tint) and the spirits' flecks scattered on them.
const DETAIL_FX := ["fx_el_burn0", "fx_el_burn1", "fx_el_burn2", "fx_el_slow0", "fx_el_slow1", "fx_el_freeze0", "fx_el_freeze1",
	"fx_el_gust0", "fx_el_gust1", "fx_el_gust2", "fx_el_bolt0", "fx_el_bolt1", "fx_el_spark0", "fx_el_spark1", "fx_form_wide",
	"fx_form_pierce", "fx_form_multi", "fx_form_fast", "fx_fleck_fire0", "fx_fleck_fire1", "fx_fleck_water0", "fx_fleck_water1",
	"fx_fleck_wood0", "fx_fleck_wood1", "fx_fleck_metal0", "fx_fleck_metal1"]
const EL_TICK := 6 # steps an element effect's frame shows
const GUST_KNOCK := 30.0 # a push this hard (px/s, still) shows the gust behind it
const MULTI_SHOWN := 24.0 # px a 여러 갈래 shot has flown while its fork shows at the hand
const UNDER_RIM := Color(0.5, 0.74, 1.0, 0.7) # a 저승 물든 one's: colder and plainer, so it reads as of that side
const AROUND := [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]
const WARN_RIM := 2.0 # a warning's rim, in pixels, whatever its size
const MARK_SCALE := [2, 2, 3] # the name mark's size on each frame of its pulse: whole multiples
const MARK_AT := Vector2(0.0, -76.0) # its middle, from his feet: clear of the gat of a 50 px character (art-18.md)
const MARK_CLOCK := [24.0, 3.0] # the ring round it that runs out with its time: radius, width
const MARK_INK := Color(0.86, 0.16, 0.12)
const INK_UNDER := Color(0.1, 0.08, 0.13) # the dark under the ring
const FEET := Vector2(20.0, 48.0) # where the feet are in a 40x50 character frame (art-18.md): World.player.pos is drawn there
const WAIST := Vector2(0.0, -15.0) # from his feet to his waist, where a slash's arc turns (art-18.md: his belt at (20, 33))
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
const DECO_INK := Color(0.12, 0.1, 0.12, 0.55) # a decoration art has not drawn yet: a dark mound
const DECO_THROUGH := 0.45 # a tall decoration with a body behind it
const GROUND_EDGE := [Color("#5a4636"), Color("#4a4448"), Color("#3e3a48")] # beyond the field, by depth, under the shake

var textures := {} # "<frame>|<flipped>|<white>" -> ImageTexture, made on first use
var grounds := {} # the ground now: its key -> its ImageTexture (one kept: each segment of each run has its own)
var decors := {} # the decorations now: their key -> what Decor.laid gave (one kept, like the ground)
var smooth = null # src/art/motion.gd while draw runs with one: the places between two steps, the held facings, the squash


## Where to draw a body: between its last two places with a Motion, else where the world has it.
func _at(b) -> Vector2:
	return smooth.pos(b) if smooth != null else b.pos


## The facing to draw a body by, of n ways: the one it is held to with a Motion, else its own.
func _face(b, n: int) -> Vector2:
	return smooth.face(b, n) if smooth != null else b.face


## How far behind the world's clock the picture is (Motion.lag), in steps.
func _lag() -> float:
	return smooth.lag() if smooth != null else 0.0


## Draws what follows squashed about a point on the ground (a body just hit, or landed); false when it is not.
func _squash(canvas: CanvasItem, b, feet: Vector2) -> bool:
	var by: Vector2 = smooth.squash(b) if smooth != null else Vector2.ONE
	if by == Vector2.ONE:
		return false
	canvas.draw_set_transform(feet - feet * by, 0.0, by)
	return true


func ground_texture(place: String, depth: int, seed_value := 0, segment := 0) -> ImageTexture:
	var key := "%s/%d/%d/%d" % [place, depth, seed_value, segment]
	if not grounds.has(key):
		grounds = { key: ImageTexture.create_from_image(ground_image(place, depth, seed_value, segment)) }
	return grounds[key]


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
		for prefix in ENEMY_ART[art].get("prefixes", [art]):
			for view in DOK_VIEWS: # the diagonals of an 8-way one are optional: the side stands in
				for motion in t:
					if motion == "die":
						continue
					for i in t[motion].size():
						out.append(BODY % [prefix, view, motion, i])
	out.append_array(IMUGI_PARTS)
	out.append_array(VIEW_ART)
	for n in Decor.names(): # art A19: held by A2 once drawn; a plain mound stands in until then
		if Decor.drawn(n):
			out.append(n)
			for i in 3:
				if Decor.drawn(n + Decor.SWAY % i):
					out.append(n + Decor.SWAY % i)
	out.append_array(PLACE_FX)
	out.append_array(UNDERWORLD_FX)
	out.append_array(DETAIL_FX)
	out.append_array(OBJ_ART) # the objects (art-9.md)
	for shape in WARN_SHAPES:
		out.append_array(["warn_%s_fill" % shape, "warn_%s_rim" % shape])
	for place in Config.PLACES:
		var pl: Dictionary = Config.PLACES[place]
		for d in 3:
			out.append("%s_ground%d" % [pl.ground, d])
			for decal in pl.decals:
				out.append("%s%d" % [decal, d])
		out.append_array(pl.props)
		if pl.fog != "":
			out.append_array([pl.fog + "0", pl.fog + "1"])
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
		if not ENEMY_ART.has(en.art):
			continue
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
static func body_frame(p, steps: int, face = null) -> Dictionary:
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
	var w: Array = WAYS[way(p.face if face == null else face)]
	var i := frame_at(timing[motion], ticks, loop)
	return { "name": BODY % [ch.art, w[0], motion, i], "flipped": w[1], "motion": motion, "index": i,
		"lift": Motion.bob(ticks, _sum(timing.walk, timing.walk.size())) if motion == "walk" else 0.0 }


## How many ways an enemy's drawing faces: 8 for the elites and the boss (five views), else 4 (three).
static func _ways(art: String) -> int:
	return ENEMY_ART[art].ways if ENEMY_ART.has(art) else 4


static var _have := {} # the frames Sprites draws, for the optional diagonals


static func _drawn(name: String) -> bool:
	if _have.is_empty():
		_have = Sprites.frames()
	return _have.has(name)


## An enemy's frame now, the same way: its views (the side, and for 8 ways the diagonals, flipped when it faces left;
## a diagonal not drawn shows the side), its attack's motion (a boss holds its first frame through its pre) or its
## walk or breath. A 그슨대's frames go by its stage, 거대 불가사리's by its armour left.
static func enemy_frame(e, steps: int, face = null) -> Dictionary:
	var art: String = e.T.art
	var row: Dictionary = ENEMY_ART[art]
	var timing: Dictionary = row.timing
	var prefix: String = art
	if art == "gsd":
		prefix = "gsd%d" % e.stage
	elif art == "eod":
		prefix = "eod%d" % e.stage
	elif art == "gb":
		prefix = "gb%d" % e.layers
	var view := "side"
	var flipped := false
	var facing: Vector2 = e.face if face == null else face
	if _ways(art) == 8:
		var w: Array = WAYS[way(facing)]
		view = w[0]
		flipped = w[1]
	else:
		view = "side" if absf(facing.x) > absf(facing.y) else ("up" if facing.y < 0.0 else "down")
		flipped = view == "side" and facing.x < 0.0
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
	if row.get("float", false):
		motion = "float"
		loop = true
	if not timing.has(motion): # 어둑시니 has no idle or walk: its approach stands for both
		motion = row.rest
		ticks = steps + e.id * 7
		loop = true
	var i := frame_at(timing[motion], ticks, loop)
	var name: String = BODY % [prefix, view, motion, i]
	if not _drawn(name) and view.begins_with("diag"):
		name = BODY % [prefix, "side", motion, i]
	var feet = row.feet
	if feet == null or flipped:
		var size: Vector2 = Vector2(Sprites.image(name).get_size()) if not _sizes.has(name) else _sizes[name]
		_sizes[name] = size
		# no feet given: the middle of the drawing, 2 above its foot. Flipped: the feet are mirrored with the drawing,
		# which matters for a body not in the middle of its canvas (자라 장군, 풀무 귀신: room ahead for spear and gust)
		feet = Vector2(size.x / 2.0, size.y - 2.0) if feet == null else Vector2(size.x - feet.x, feet.y)
	var lift := 0.0
	if motion == "walk":
		lift = Motion.bob(ticks, _sum(timing.walk, timing.walk.size()))
	elif row.get("float", false):
		lift = Motion.drift(steps, e.id)
	return { "name": name, "flipped": flipped, "motion": motion, "index": i, "feet": feet, "lift": lift }


static var _sizes := {} # frame -> its size, for the feet of those that go by their drawing's size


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
func texture(name: String, flipped := false, white := false, faded := false) -> ImageTexture:
	var key := "%s|%s|%s|%s" % [name, flipped, white, faded]
	if not textures.has(key):
		var img: Image = upright_image(name.trim_suffix(UPRIGHT)) if name.ends_with(UPRIGHT) else Sprites.image(name)
		if faded: # 저승 물든 (art-6.md): the one formula for every frame
			img = Sprites.underworld(img)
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


## A frame with every part that has a front-seen twin (X_v) swapped for it, or null when none of its parts has one
## (or it is not a frame put together from parts).
static func upright_image(name: String):
	var frame = Sprites.frames().get(name)
	if frame == null:
		return null
	var swapped := [false]
	var layers := _upright_layers(frame.layers, swapped)
	return Sprites._compose({ "size": frame.size, "layers": layers }) if swapped[0] else null


static func _upright_layers(layers: Array, swapped: Array) -> Array:
	var out := []
	for l in layers:
		var row: Array = l.duplicate()
		if row[0] is Array:
			row[0] = _upright_layers(row[0], swapped)
		elif _has(row[0] + "_v"):
			row[0] = row[0] + "_v"
			swapped[0] = true
		out.append(row)
	return out


static var _uprights := {} # frame -> whether it has a front-seen twin


static func has_upright(name: String) -> bool:
	if not _uprights.has(name):
		_uprights[name] = upright_image(name) != null
	return _uprights[name]


## Whether a roll going dir shows the ball from the front: when it goes more up or down the screen than across it,
## held Motion.TURN_HOLD past the diagonal either way (was: what it showed), so it does not flick on the line.
static func rolls_upright(dir: Vector2, was: bool) -> bool:
	return atan2(absf(dir.y), absf(dir.x)) > PI / 4.0 + (-Motion.TURN_HOLD if was else Motion.TURN_HOLD)


## The frame name to draw an enemy's body by: its frame, or for a ball rolling up or down the one seen from the front.
func _body_name(e, f: Dictionary) -> String:
	if f.motion != "roll" or e.state != "attack":
		return f.name
	var was: bool = smooth.upright.get(e.get_instance_id(), false) if smooth != null else false
	var up := rolls_upright(e.aim, was)
	if smooth != null:
		smooth.upright[e.get_instance_id()] = up
	return f.name + UPRIGHT if up and has_upright(f.name) else f.name


## The angle 이무기's shadow under the water lies at: the way it goes, from where it went under to where it will rise
## (its aim where the two are one place). fx_dive* is drawn lying along +x.
static func dive_turn(e) -> float:
	var way: Vector2 = e.warns[0].pos - e.pos if not e.warns.is_empty() else Vector2.ZERO
	return (way if way.length() > 1.0 else e.aim).angle()


## Paints the world. With a Motion (main.gd's), bodies, shots and 이무기 are drawn between their last two steps, by
## its blend; without one, where the world has them. part: all of it (""), or one of the three it is made of, in
## the order they lie: GROUND (the ground and what lies on it), WARNS (the warnings, which main.gd keeps out of the
## field's light: src/art/light.gd), OVER (the shadows, the bodies and what flies).
const GROUND := "ground"
const WARNS := "warns"
const OVER := "over"
## Two more parts the screen's art check (A8, tools/screen_art.gd) measures apart, never drawn by the game: BARE is
## the ground with its decorations and nothing that moves, ACTORS the bodies alone (no shadows, nothing that flies).
const BARE := "bare"
const ACTORS := "actors"

func draw(canvas: CanvasItem, world, moving = null, part := "") -> void:
	smooth = moving
	if part == BARE:
		_draw_bare(canvas, world)
		return
	if part == ACTORS:
		_draw_actors(canvas, world)
		return
	if part == "" or part == GROUND:
		_draw_ground(canvas, world)
	if part == "" or part == WARNS:
		_draw_warns(canvas, world)
	if part == "" or part == OVER:
		_draw_over(canvas, world)


## The drawings of actors (characters, yokai, elites, bosses, the inn's people), by the first part of their names
## (up to the first "_"): the art check A7 holds their silhouettes to one outline colour. Effects, ground, props,
## decorations and UI are not actors.
static func actor_art() -> Array:
	var out := ["md", "ar", "do", "swordsman", "hd", "knight", "goblin", "dokkaebi2", "hon", "imu", "jumo", "bob", "old"]
	for k in ENEMY_ART:
		out.append_array(ENEMY_ART[k].get("prefixes", [k]))
	return out


func _draw_bare(canvas: CanvasItem, world) -> void:
	_draw_ground(canvas, world)
	var depth: int = world.segs()[world.segment].depth
	var decos: Array = decor(world.ground_place(), world.seed_value, world.segment + (100 if world.deep else 0), world.segs()[world.segment].boss != "").duplicate()
	decos.sort_custom(func(a, b): return a.pos.y < b.pos.y)
	for d in decos:
		_deco(canvas, d, world, depth)


func _draw_actors(canvas: CanvasItem, world) -> void:
	var p = world.player
	var bodies: Array = world.enemies.duplicate()
	bodies.append(p)
	if world.ally != null:
		bodies.append(world.ally)
	bodies.sort_custom(func(a, b): return a.pos.y < b.pos.y)
	for b in bodies:
		if b == p or b == world.ally:
			_hero(canvas, b, world.steps)
		else:
			_enemy(canvas, b, world.steps)


func _draw_ground(canvas: CanvasItem, world) -> void:
	var depth: int = world.segs()[world.segment].depth
	var place: String = world.ground_place()
	canvas.draw_rect(Rect2(-Vector2.ONE * SHAKE_MARGIN, Config.VIEW + Vector2.ONE * SHAKE_MARGIN * 2.0), GROUND_EDGE[depth]) # no band shows when the screen shakes
	var ground := ground_texture(place, depth, world.seed_value, world.segment + (100 if world.deep else 0))
	canvas.draw_texture(ground, Vector2.ZERO)
	_beyond(canvas, ground)
	for s in world.scraps:
		var sc := texture("fx_shards2")
		canvas.draw_texture(sc, (s - sc.get_size() / 2.0).round())
	for z in world.zones:
		_zone(canvas, z, world.steps)
	for h in world.hazards:
		_hazard(canvas, h, world.steps)
	for pd in world.puddles:
		_puddle(canvas, pd)
	for o in world.props:
		_prop(canvas, o, world.steps)


func _draw_warns(canvas: CanvasItem, world) -> void:
	for e in world.enemies:
		if e.warning():
			var done: float = float(e.t) / e.attack.telegraph
			for w in e.warns:
				_warning(canvas, w, done)
	for c in world.coals:
		_warning(canvas, c.warn, 1.0 - float(c.at - world.ticks) / c.flight)
	for r in world.rains:
		_rain_mark(canvas, r, world.ticks)
	for o in world.props:
		if o.kind == "kiln" and o.state == "warn":
			var row: Dictionary = o.get_meta("r", o.T)
			_warning(canvas, { "shape": "circle", "pos": o.pos, "radius": row.reach }, 1.0 - float(o.t) / row.warn)


func _draw_over(canvas: CanvasItem, world) -> void:
	var place: String = world.ground_place()
	var p = world.player
	_shadow(canvas, _at(p), SHADOW_SIZE)
	for e in world.enemies:
		_shadow(canvas, _at(e), Vector2(e.radius, e.radius * 0.32))
		if e.elite or e.boss:
			_elite_ring(canvas, e)
	var bodies: Array = world.enemies.duplicate()
	bodies.append(p)
	if world.ally != null:
		bodies.append(world.ally)
		_shadow(canvas, _at(world.ally), SHADOW_SIZE)
		canvas.draw_set_transform(_at(world.ally).round(), 0.0, ELITE_RING)
		canvas.draw_arc(Vector2.ZERO, 14.0, 0.0, TAU, 32, ALLY_RING, 1.5) # the support character's ring
		canvas.draw_set_transform(Vector2.ZERO)
	var depth: int = world.segs()[world.segment].depth
	bodies.append_array(decor(place, world.seed_value, world.segment + (100 if world.deep else 0), world.segs()[world.segment].boss != ""))
	bodies.sort_custom(func(a, b): return a.pos.y < b.pos.y) # a decoration stands among the bodies: before those nearer, behind those farther
	for b in bodies:
		if b is Dictionary:
			_deco(canvas, b, world, depth)
		elif b == p or b == world.ally:
			_hero(canvas, b, world.steps)
		else:
			_enemy(canvas, b, world.steps)
	for sh in world.shots:
		_shot(canvas, sh, world.steps)
	for c in world.coals:
		_coal(canvas, c, world.ticks, _lag())
	for r in world.rains:
		_rain_fall(canvas, r, world.ticks, _lag())
	for fl in world.flying:
		_flying(canvas, fl, world.steps)
	if p.grab_left > 0 and p.grabbed_by != null:
		if p.grabbed_by.kind == "chasa":
			_chain(canvas, _at(p.grabbed_by), _at(p))
		else:
			_grab(canvas, _at(p.grabbed_by), _at(p))
	for m in world.marks:
		_mark(canvas, _at(p), m, world.steps)
	var fog: String = Config.PLACES[place].fog
	if fog != "":
		_fog(canvas, fog, world.steps)


## The ground just beyond the screen, seen when the view leans or shakes: the ground's own edge, mirrored outward
## (SHAKE_MARGIN wide, on every side and corner), so no plain band shows there.
func _beyond(canvas: CanvasItem, ground: Texture2D) -> void:
	var size: Vector2 = ground.get_size()
	var m := SHAKE_MARGIN
	for ix in 3: # left of, over and right of the screen
		for iy in 3:
			if ix == 1 and iy == 1:
				continue
			var from := Rect2([0.0, 0.0, size.x - m][ix], [0.0, 0.0, size.y - m][iy], size.x if ix == 1 else m, size.y if iy == 1 else m)
			var to := Rect2([-m, 0.0, size.x][ix], [-m, 0.0, size.y][iy], from.size.x * (1.0 if ix == 1 else -1.0), from.size.y * (1.0 if iy == 1 else -1.0))
			canvas.draw_texture_rect_region(ground, to, from)


func _enemy(canvas: CanvasItem, e, steps: int) -> void:
	if e.kind == "hon":
		var hon := texture("hon_float%d" % frame_at(Sprites.HON_TIMING.float, steps + e.id * 5, true))
		canvas.draw_texture(hon, (_at(e) - Vector2(hon.get_width() / 2.0, hon.get_height() - Motion.drift(steps, e.id))).round())
		return
	_under(canvas, e, steps)
	if e.hardened > 0: # a 풀무 귀신 hardened it: a ring under its feet
		var ring := texture("fx_harden%d" % ((steps / 8) % 3))
		canvas.draw_texture(ring, (_at(e) - Vector2(ring.get_width() / 2.0, ring.get_height() * 0.6)).round())
	if e.T.art == "imu":
		_imugi(canvas, e, steps)
		return
	var f := enemy_frame(e, steps, _face(e, _ways(e.T.art)))
	f.name = _body_name(e, f)
	var at: Vector2 = (_at(e) - f.feet).round() + Vector2(0.0, f.lift)
	var pressed := _squash(canvas, e, at + f.feet)
	if e.kind == "chasa" or e.underworld: # a pale rim: 저승차사 shows on 저승 어귀's dark ground, a 저승 물든 one is told from a living one
		var rim := texture(f.name, f.flipped, true)
		for off in AROUND:
			canvas.draw_texture(rim, at + off, RIM if e.kind == "chasa" else UNDER_RIM)
	var white: bool = e.T.stagger > 0 and e.stagger > e.T.stagger - FLASH
	if (e.elite or e.boss) and (steps + e.id * 13) % ELITE_FLASH[0] < ELITE_FLASH[1]:
		var glow := texture(f.name, f.flipped, true)
		var c := Color(Config.PLACES[Config.PLACE].colour, 0.8)
		for off in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			canvas.draw_texture(glow, at + off, c)
	canvas.draw_texture(texture(f.name, f.flipped, white, e.underworld and not white), at, Color.WHITE if white else look(e))
	if pressed:
		canvas.draw_set_transform(Vector2.ZERO)
	_over(canvas, e, f, at, steps)
	if e.kind == "chasa" and e.state == "attack" and e.attack.motion == "cast" and f.index >= 1 and f.index <= 2:
		var fx := texture("fx_chasa_%s%d" % [CHASA_FX.get(e.attack.place, "fire"), mini(2, (steps / 6) % 3)], f.flipped)
		canvas.draw_texture(fx, at + CHASA_FX_AT)


## The marker every elite (and the boss) wears (자는 동안 정한 것): a ring of the place's colour under its feet.
func _elite_ring(canvas: CanvasItem, e) -> void:
	var c: Color = Config.PLACES[Config.PLACE].colour
	canvas.draw_set_transform(_at(e).round(), 0.0, ELITE_RING)
	canvas.draw_arc(Vector2.ZERO, e.radius + 6.0, 0.0, TAU, 40, Color(c, 0.9), 2.0)
	canvas.draw_arc(Vector2.ZERO, e.radius + 9.0, 0.0, TAU, 40, Color(c, 0.35), 2.0)
	canvas.draw_set_transform(Vector2.ZERO)


func _hero(canvas: CanvasItem, p, steps: int) -> void:
	var f := body_frame(p, steps, _face(p, WAYS.size()))
	var tex := texture(f.name, f.flipped, f.motion == "hit" and p.act_t <= FLASH)
	var big: bool = tex.get_size() != Vector2(Sprites.MD_SIZE) # an action frame: the character sits at MD_ACT_AT in it
	var origin := FEET + (Vector2(Sprites.MD_ACT_AT) if big else Vector2.ZERO)
	var feet: Vector2 = _at(p).round()
	var above: bool = p.aim.y >= SLASH_ABOVE
	var s = p.current()
	var melee: bool = s != null and s.kind == "melee"
	if melee and not above:
		_slash_trails(canvas, p, s)
	if s != null and s.kind == "rush":
		_dash_trail(canvas, p, s)
	var blink: bool = p.invuln > 0 and f.motion != "hit" and f.motion != "fall" and (steps / BLINK) % 2 == 1
	var pressed := _squash(canvas, p, feet)
	canvas.draw_texture(tex, feet - origin + Vector2(0.0, f.lift), Color(1.0, 1.0, 1.0, 0.35 if blink else 1.0))
	if pressed:
		canvas.draw_set_transform(Vector2.ZERO)
	if melee and above:
		_slash_trails(canvas, p, s)


## A segment's decorations (Decor.laid), kept while it is the one shown.
func decor(place: String, seed_value: int, segment_key: int, boss: bool) -> Array:
	var key := "%s/%d/%d/%s" % [place, seed_value, segment_key, boss]
	if not decors.has(key):
		decors = { key: Decor.laid(place, seed_value, segment_key, boss) }
	return decors[key]


## A decoration (art A19): its drawing with its feet on its place, swaying where art drew that, darker in the deeper
## segments like the props, and half through while a body stands behind a tall one. Until art has drawn it, a plain
## mound of its size.
func _deco(canvas: CanvasItem, d: Dictionary, world, depth: int) -> void:
	var dim: float = PROP_DIM[depth]
	if not Decor.drawn(d.name):
		var size: Vector2 = Decor.STAND_IN[d.where]
		canvas.draw_set_transform(d.pos - Vector2(0.0, size.y / 2.0), 0.0, Vector2(1.0, size.y / size.x))
		canvas.draw_circle(Vector2.ZERO, size.x / 2.0, Color(DECO_INK, DECO_INK.a * dim))
		canvas.draw_set_transform(Vector2.ZERO)
		return
	var tex := texture(Decor.frame(d, world.steps))
	var size2: Vector2 = tex.get_size()
	var through := false
	if size2.y > Decor.TALL:
		for b in Motion.bodies(world):
			if Decor.hides(d.pos, size2, _at(b)):
				through = true
				break
	canvas.draw_texture(tex, d.pos - Decor.feet(size2), Color(dim, dim, dim, DECO_THROUGH if through else 1.0))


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
			canvas.draw_set_transform(_at(p).round() + WAIST, dir.angle() + turn, size)
			canvas.draw_texture(texture("fx_slash%d" % n), -SLASH_PIVOT, tint(s))
		if s.form == "wide" and n <= 1: # 넓게: one more crescent on the sweep's outer edge, and the spirit's flecks on it
			canvas.draw_set_transform(_at(p).round() + WAIST + dir * sw.reach * 0.8, dir.angle(), Vector2(1.0, flip * narrow))
			var crescent := texture("fx_form_wide")
			canvas.draw_texture(crescent, -Vector2(0.0, crescent.get_height() / 2.0), tint(s))
			_fleck(canvas, s, Vector2(4.0, -4.0), p.act_t)
	canvas.draw_set_transform(Vector2.ZERO)


func _dash_trail(canvas: CanvasItem, p, s: Dictionary) -> void:
	if Skill.rush_phase(s, p.act_t)[0] != "move":
		return
	canvas.draw_set_transform(_at(p).round() + WAIST, p.aim.angle())
	canvas.draw_texture(texture("fx_dash"), DASH_TRAIL_AT, tint(s))
	canvas.draw_set_transform(Vector2.ZERO)


## A shot in flight: the archer's arrow or the dosa's flapping charm, turned the way it flies.
func _shot(canvas: CanvasItem, sh: Dictionary, steps: int) -> void:
	var name := "ar_arrow" if sh.spec.character == "archer" else "do_charm_fly%d" % ((steps / CHARM_FLAP) % 2)
	if sh.spec.has("blade"): # 솔바람 검's wind blade
		name = "fx_slash1"
	var tex := texture(name)
	canvas.draw_set_transform((smooth.shot_pos(sh) if smooth != null else sh.pos).round(), sh.dir.angle())
	var form: String = sh.spec.get("form", "")
	if form == "pierce": # 꿰뚫기: a long blade trailing it
		var blade := texture("fx_form_pierce")
		canvas.draw_texture(blade, Vector2(-blade.get_width() - tex.get_width() / 2.0, -2.0), tint(sh.spec))
		_fleck(canvas, sh.spec, Vector2(-blade.get_width() * 0.6, -4.0), steps)
	elif form == "multi" and sh.spec.get("range", 0.0) - sh.left < MULTI_SHOWN: # 여러 갈래: the fork at the hand as it flies
		var fork := texture("fx_form_multi")
		canvas.draw_texture(fork, Vector2(-sh.spec.range + sh.left - 1.0, -13.0), tint(sh.spec))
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
func _rain_fall(canvas: CanvasItem, r: Dictionary, ticks: int, lag := 0.0) -> void:
	var left: float = (r.at - ticks + lag) / r.spec.delay
	var tex := texture("do_charm_fly%d" % ((ticks / CHARM_FLAP) % 2) if r.spec.get("fireball", false) else "ar_rain_fall") # 불비: fire, not arrows
	for i in 3:
		var off := Vector2((i - 1) * r.radius * 0.5, -FALL_HEIGHT * left - i * 6.0)
		canvas.draw_texture(tex, (r.pos + off - tex.get_size() / 2.0).round(), tint(r.spec))


## A seal (pulsing, sized to its radius or stretched along its band), a patch of stuck arrows or 들불's flames.
func _zone(canvas: CanvasItem, z: Dictionary, steps: int) -> void:
	if z.what == "spill": # a 쇳물 통 tipped over (맵 상호작용): molten iron over its circle
		var pool := texture("fx_molten%d" % ((steps / 6 + int(z.pos.x)) % 3))
		for k in 5:
			var at: Vector2 = z.pos + (Vector2.ZERO if k == 0 else Vector2.from_angle(TAU * k / 4.0) * z.radius * 0.5)
			canvas.draw_texture(pool, (at - pool.get_size() / 2.0).round(), Color(1, 1, 1, clampf(z.left / 40.0, 0.3, 1.0)))
		return
	if z.what == "fire_trail": # 들불: flames where the sweep cut, fading as it burns out
		var burn := texture("fx_burn%d" % ((steps / 6 + int(z.pos.x)) % 3))
		var k: float = maxf(1.0, z.radius * 2.0 / burn.get_width())
		canvas.draw_set_transform(z.pos.round(), 0.0, Vector2(k, k))
		canvas.draw_texture(burn, -burn.get_size() / 2.0, Color(1, 1, 1, clampf(z.left / 30.0, 0.3, 1.0)))
		canvas.draw_set_transform(Vector2.ZERO)
		return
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
## Every shape is drawn as a shape, in art-3's two colours (the fill's and the rim's, read from warn_circle_*), so a
## big circle is as sharp as a long line: a drawing stretched to the size showed its pixels many times over. The rim
## is WARN_RIM wide whatever the size; a ring's fill stays between its two radii (the middle is safe).
func _warning(canvas: CanvasItem, w: Dictionary, done: float) -> void:
	var ink := warn_inks()
	var soft := Color(ink[0], ink[0].a * lerpf(0.35, 1.0, done))
	var grown := Color(ink[0], ink[0].a * 0.7)
	match w.shape:
		"line":
			canvas.draw_set_transform(w.pos.round(), w.dir.angle())
			var r := Rect2(0.0, -w.width / 2.0, w.length, w.width)
			canvas.draw_rect(r, soft)
			canvas.draw_rect(Rect2(r.position, Vector2(r.size.x * done, r.size.y)), ink[0])
			canvas.draw_rect(r.grow(-WARN_RIM / 2.0), ink[1], false, WARN_RIM)
		"cone":
			canvas.draw_set_transform(w.pos.round(), w.dir.angle())
			canvas.draw_colored_polygon(_fan(w.radius), soft)
			canvas.draw_colored_polygon(_fan(w.radius * maxf(done, 0.05)), grown)
			var edge := _fan(w.radius - WARN_RIM / 2.0)
			edge.append(edge[0])
			canvas.draw_polyline(edge, ink[1], WARN_RIM)
		"ring":
			var inner: float = w.radius * w.inner
			canvas.draw_set_transform(w.pos.round())
			canvas.draw_arc(Vector2.ZERO, (w.radius + inner) / 2.0, 0.0, TAU, 96, Color(soft, soft.a * WARN_SOFT), w.radius - inner)
			var reach: float = (w.radius - inner) * maxf(done, 0.05)
			canvas.draw_arc(Vector2.ZERO, inner + reach / 2.0, 0.0, TAU, 96, Color(grown, grown.a * WARN_SOFT), reach)
			_round_rim(canvas, w.radius, ink[1], true)
			_round_rim(canvas, inner, ink[1], false)
		_:
			canvas.draw_set_transform(w.pos.round())
			canvas.draw_circle(Vector2.ZERO, w.radius, Color(soft, soft.a * WARN_SOFT))
			canvas.draw_circle(Vector2.ZERO, w.radius * maxf(done, 0.05), Color(grown, grown.a * WARN_SOFT))
			_round_rim(canvas, w.radius, ink[1], true)
	canvas.draw_set_transform(Vector2.ZERO)


## A round warning's rim, on the circle the blow is reckoned on (radius: its outer edge when outer, else the inner
## edge of a ring), drawn so it lies on the ground: the far half fainter, the near half thicker over a darker line.
## Every part stays within the true circle's edge, so what shows is what hits.
func _round_rim(canvas: CanvasItem, radius: float, ink: Color, outer: bool) -> void:
	var side := -1.0 if outer else 1.0 # which way is inside the band from this edge
	var at := func(width: float) -> float: return radius + side * width / 2.0
	canvas.draw_arc(Vector2.ZERO, at.call(WARN_RIM), PI, TAU, 48, Color(ink, ink.a * WARN_FAR), WARN_RIM)
	var near := WARN_RIM + WARN_NEAR
	canvas.draw_arc(Vector2.ZERO, at.call(near), 0.0, PI, 48, ink, near)
	canvas.draw_arc(Vector2.ZERO, at.call(1.0), 0.15, PI - 0.15, 48, Color(ink.r * WARN_UNDER, ink.g * WARN_UNDER, ink.b * WARN_UNDER, ink.a), 1.0)


## A cone's outline: its point, then its arc (90 degrees along +x, World.in_shape's cone).
static func _fan(radius: float) -> PackedVector2Array:
	var out := PackedVector2Array([Vector2.ZERO])
	for i in 17:
		out.append(Vector2.from_angle(lerpf(-PI / 4.0, PI / 4.0, i / 16.0)) * radius)
	return out


static var _warn_inks := []


## The warning's two colours, [fill, rim]: the first pixel of art-3's warn_circle_fill and warn_circle_rim that shows.
static func warn_inks() -> Array:
	if _warn_inks.is_empty():
		for name in ["warn_circle_fill", "warn_circle_rim"]:
			var img := Sprites.image(name)
			var found := WARN
			for i in img.get_width() * img.get_height():
				var c := img.get_pixel(i % img.get_width(), i / img.get_width())
				if c.a > 0.0:
					found = c
					break
			_warn_inks.append(found)
	return _warn_inks


## 저승차사's name over his head: drawn at whole multiples of its size, bigger on the beat of its pulse, inside a ring
## that runs out as its time does (World.marks: left of total).
func _mark(canvas: CanvasItem, feet: Vector2, m: Dictionary, steps: int) -> void:
	var i := frame_at(Sprites.CHASA_MARK_TIMING, steps, true)
	var tex := texture("chasa_mark%d" % i)
	var size: Vector2 = tex.get_size() * MARK_SCALE[i]
	var at: Vector2 = (feet + MARK_AT).round()
	canvas.draw_texture_rect(tex, Rect2(at - (size / 2.0).floor(), size), false)
	var left: float = float(m.left) / maxi(1, m.total)
	canvas.draw_arc(at, MARK_CLOCK[0], -PI / 2.0, -PI / 2.0 + TAU, 48, Color(INK_UNDER, 0.55), MARK_CLOCK[1] + 2.0)
	canvas.draw_arc(at, MARK_CLOCK[0], -PI / 2.0, -PI / 2.0 + TAU * left, 48, MARK_INK, MARK_CLOCK[1])


## A burning patch: flames on the ground (fx_burn) or a fire trail (fx_trail) along a charge's line; a pillar's
## patch shows the pillar (fx_pillar) as it rises and dies.
func _hazard(canvas: CanvasItem, h: Dictionary, steps: int) -> void:
	var flicker: int = (steps / 6 + int(h.pos.x)) % 3
	if h.what == "coil":
		_coil(canvas, h, steps)
		return
	if h.what == "molten":
		var pool := texture("fx_molten%d" % flicker)
		var m: int = maxi(1, int(h.length / pool.get_width()))
		for i in m:
			var at2: Vector2 = h.pos + h.dir * (i + 0.5) * h.length / m
			canvas.draw_texture(pool, (at2 - pool.get_size() / 2.0).round())
		return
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
func _coal(canvas: CanvasItem, c: Dictionary, ticks: int, lag := 0.0) -> void:
	var done: float = 1.0 - (c.at - ticks + lag) / c.flight
	var at: Vector2 = c.from.lerp(c.to, done) + Vector2(0.0, -COAL_ARC * 4.0 * done * (1.0 - done) - 14.0 * (1.0 - done))
	var tex := texture("sut_coal_fly%d" % ((ticks / 4) % 2))
	canvas.draw_texture(tex, (at - tex.get_size() / 2.0).round())


## The ground of a depth of a place (art-3, art-5): its tile repeated, each cell one of the tile's drawings (the
## plain one and the variants art-7 draws, where there are any) flipped by a hash so they do not line up; big faint
## patches of light and dark over that, which break what is left of the grid; decals where a hash of the cell puts
## them; and props, darker deeper. The tiles and decals are the same every run; the patches and where the props
## stand go by the run's seed and the segment (so the same seed shows the same ground: the painter has no rng).
static func ground_image(place: String, depth: int, seed_value := 0, segment := 0) -> Image:
	var pl: Dictionary = Config.PLACES[place]
	var img := Image.create_empty(int(Config.VIEW.x), int(Config.VIEW.y), false, Image.FORMAT_RGBA8)
	var tiles := []
	for row in TILE_VARIANTS:
		var v: String = row[0]
		var name := "%s_ground%d%s" % [pl.ground, depth, v]
		if v == "" or _drawn(name) or Sprites.SPRITES.has(name) or Sprites.HALVES.has(name):
			for n in row[1]:
				tiles.append(Sprites.image(name))
	for ty in ceili(Config.VIEW.y / TILE):
		for tx in ceili(Config.VIEW.x / TILE):
			var t: Image = tiles[(_hash(tx + 31, ty + 17) >> 5) % tiles.size()].duplicate()
			var turn := _hash(tx, ty) % 4
			if turn & 1:
				t.flip_x()
			if turn & 2:
				t.flip_y()
			img.blit_rect(t, Rect2i(0, 0, TILE, TILE), Vector2i(tx * TILE, ty * TILE))
	var salt: int = Field.salt(seed_value, segment)
	img.blend_rect(_blotches(salt), Rect2i(Vector2i.ZERO, img.get_size()), Vector2i.ZERO)
	var cell := 16
	for cy in int(Config.VIEW.y) / cell:
		for cx in int(Config.VIEW.x) / cell:
			var h := _hash(cx + 101, cy + 7)
			if h % DECAL_EVERY != 0:
				continue
			var decal := Sprites.image("%s%d" % [pl.decals[(h >> 7) % pl.decals.size()], depth])
			var at := Vector2i(cx * cell + (h >> 3) % 8, cy * cell + (h >> 11) % 8)
			img.blend_rect(decal, Rect2i(Vector2i.ZERO, decal.get_size()), at)
	for st in ground_props(place, seed_value, segment):
		var prop := Sprites.image(st.name)
		if PROP_DIM[depth] < 1.0:
			for y in prop.get_height():
				for x in prop.get_width():
					var c := prop.get_pixel(x, y)
					prop.set_pixel(x, y, Color(c.r * PROP_DIM[depth], c.g * PROP_DIM[depth], c.b * PROP_DIM[depth], c.a))
		img.blend_rect(prop, Rect2i(Vector2i.ZERO, prop.get_size()), Vector2i(st.pos) - prop.get_size() / 2)
	return img


## The props painted into a segment's ground: [{ name, pos (its middle) }], the nearer after the farther. They stand
## on the spots the objects leave (Field.spots), each kind in turn from a start the salt picks.
static func ground_props(place: String, seed_value: int, segment: int) -> Array:
	var pl: Dictionary = Config.PLACES[place]
	if pl.props.is_empty():
		return []
	var salt := Field.salt(seed_value, segment)
	var spots: Array = prop_spots(salt).slice(Field.layout(place, seed_value, segment).size()) # the objects stand on the first
	spots.sort_custom(func(a, b): return a.y < b.y)
	var out := []
	for i in spots.size():
		out.append({ "name": pl.props[(i + _hash(salt, 11)) % pl.props.size()], "pos": spots[i] })
	return out


## Where a segment's things stand, by its salt (Field.spots: the world's objects take the first, the props the rest).
static func prop_spots(salt: int) -> Array:
	return Field.spots(salt)


## The big faint patches: a layer the size of the view, each BLOTCH-pixel cell one of BLOTCH_SHADES by a smooth
## noise of the patches' span (plus a smaller one, so their edges wander), laid over the tiles.
static func _blotches(salt: int) -> Image:
	var w := int(Config.VIEW.x) / BLOTCH
	var h := int(Config.VIEW.y) / BLOTCH
	var small := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var at := Vector2(x, y) * BLOTCH
			var v: float = 0.6 * _noise(at.rotated(0.55) / BLOTCH_SPANS[0], salt) + 0.4 * _noise(at.rotated(-0.9) / BLOTCH_SPANS[1], salt + 59) # each turned, so no edge runs along the tiles
			small.set_pixel(x, y, BLOTCH_SHADES[clampi(int((v - 0.2) / 0.6 * BLOTCH_SHADES.size()), 0, BLOTCH_SHADES.size() - 1)])
	small.resize(int(Config.VIEW.x), int(Config.VIEW.y), Image.INTERPOLATE_NEAREST)
	return small


## Smooth noise from 0 to 1: a hash at each whole point, eased between them.
static func _noise(at: Vector2, salt: int) -> float:
	var x0 := floori(at.x)
	var y0 := floori(at.y)
	var fx: float = smoothstep(0.0, 1.0, at.x - x0)
	var fy: float = smoothstep(0.0, 1.0, at.y - y0)
	var c := []
	for d in [[0, 0], [1, 0], [0, 1], [1, 1]]:
		c.append((_hash(x0 + d[0] + salt, y0 + d[1] + salt * 3) % 1024) / 1023.0)
	return lerpf(lerpf(c[0], c[1], fx), lerpf(c[2], c[3], fx), fy)


static func _hash(x: int, y: int) -> int:
	var h := (x * 73856093) ^ (y * 19349663)
	h = (h ^ (h >> 13)) * 1274126177
	return absi(h ^ (h >> 16))


## 이무기 joined from its parts (art-5.md): its segments along its body (Enemy.parts), the tail's end, the head turned
## its way (its mouth open while it warns a jet); under the water only its shadow, growing.
func _imugi(canvas: CanvasItem, e, steps: int) -> void:
	if e.hidden:
		var a: Dictionary = e.attack
		var done: float = clampf(float(e.t - a.get("pre", 0)) / maxi(1, a.telegraph - a.get("pre", 0)), 0.0, 0.999)
		var shadow := texture("fx_dive%d" % int(done * 3.0))
		canvas.draw_set_transform(e.warns[0].pos.round(), dive_turn(e)) # lying the way it goes
		canvas.draw_texture(shadow, -shadow.get_size() / 2.0)
		canvas.draw_set_transform(Vector2.ZERO)
		return
	var at := imugi_body(e, steps - _lag(), smooth.imugi(e) if smooth != null else null)
	var total: int = at.size()
	var from: int = e.shown[0] # sinking head first: the head and the first segments are under
	var to: int = total if e.shown[1] < 0 else e.shown[1] # rising head first: the last segments are still under
	for i in range(mini(to, total) - 1, maxi(from, 1) - 1, -1): # tail first, so each lies under the one before it
		var third: int = (i - 1) * 3 / maxi(1, total - 1) # thinning head to tail: seg0/1, seg_mid, seg_small
		var toward: Vector2 = at[i - 1] - at[i]
		var behind: Vector2 = at[i] - at[mini(i + 1, total - 1)] if i + 1 < total else toward
		var bend: float = behind.angle_to(toward) if behind != Vector2.ZERO and toward != Vector2.ZERO else 0.0
		var bent: bool = smooth.bent(e, i, bend, IMU_BEND, IMU_STRAIGHT) if smooth != null else absf(bend) > IMU_BEND # a sharp turn: the bent segment (art-13.md), flipped to the turn's side
		var name: String = ["imu_seg%d" % (i % 2), "imu_seg_mid", "imu_seg_small"][mini(third, 2)]
		if bent:
			name = ["imu_seg_bend%d" % (i % 2), "imu_seg_mid_bend", "imu_seg_small_bend"][mini(third, 2)]
		var seg := texture(name)
		canvas.draw_set_transform(at[i].round(), toward.angle() if toward != Vector2.ZERO else 0.0, Vector2(1.0, -1.0 if bent and bend < 0.0 else 1.0))
		canvas.draw_texture(seg, -seg.get_size() / 2.0)
		canvas.draw_set_transform(Vector2.ZERO)
	if to >= total and total > 1: # the tail, its fin waving 0 1 2 1
		var tail := texture("imu_tail%d" % IMU_TAIL_WAVE[(steps / IMU_TAIL_TICK) % IMU_TAIL_WAVE.size()])
		canvas.draw_set_transform(at[total - 1].round(), (at[total - 2] - at[total - 1]).angle() + PI)
		canvas.draw_texture(tail, Vector2(-tail.get_width() * 0.3, -tail.get_height() / 2.0))
		canvas.draw_set_transform(Vector2.ZERO)
	if from > 0: # where it goes under: the water closing over it
		var ring := texture("fx_dive0")
		var k: int = mini(from, total - 1)
		canvas.draw_set_transform(at[k].round(), (at[k - 1] - at[k]).angle() if at[k - 1] != at[k] else e.face.angle()) # along its body there
		canvas.draw_texture(ring, -ring.get_size() / 2.0, Color(1, 1, 1, 0.7))
		canvas.draw_set_transform(Vector2.ZERO)
		return
	var h := imugi_head(e, at[0] - at[1] if total > 1 else Vector2.ZERO, _face(e, 4))
	if h.rear < 1.0: # on the ground: seen from above, turned the way it goes
		canvas.draw_set_transform(at[0].round(), h.turn)
		if _has(h.top):
			var top := texture(h.top, false, e.stagger > 0)
			canvas.draw_texture(top, -top.get_size() / 2.0, Color(1, 1, 1, 1.0 - h.rear))
		else:
			_top_shape(canvas, h.top.ends_with("_open"), 1.0 - h.rear)
		canvas.draw_set_transform(Vector2.ZERO)
	if h.rear > 0.0: # reared: the side, front or back head, lifted as it comes up
		var tex := texture(h.raised, h.flipped, e.stagger > 0)
		canvas.draw_texture(tex, (at[0] - Vector2(tex.get_width() / 2.0, tex.get_height() - 6.0 + IMU_LIFT * h.rear)).round(), Color(1, 1, 1, h.rear))


## How far 이무기 has reared, 0 (on the ground) to 1: for its jet, up over the first IMU_REAR steps of the attack (the
## lift is part of the warning) and down over the last; out of the water it bursts up at once and settles over the
## last steps of its dive. Never for its coil, nor while it crawls.
static func imugi_rear(e) -> float:
	if e.state != "attack" or e.hidden:
		return 0.0
	var a: Dictionary = e.attack
	var down: float = float(a.steps - e.t) / IMU_REAR
	if a.do == "jet":
		return clampf(minf(float(e.t) / IMU_REAR, down), 0.0, 1.0)
	if a.do == "dive" and e.t >= a.telegraph:
		return clampf(down, 0.0, 1.0)
	return 0.0


## 이무기's head now: { top: the head seen from above, turn: the angle it is turned to (along, from its first segment
## to its head; its facing where they are on one spot), rear: imugi_rear, raised and flipped: the head it rears with,
## by its facing (side, front or back) }. Its mouth is open through its jet.
static func imugi_head(e, along: Vector2, facing: Vector2) -> Dictionary:
	var open: bool = e.state == "attack" and e.attack.do == "jet" and e.t < e.attack.telegraph + FLY_OPEN
	var raised := "imu_head_up"
	var flipped := false
	if absf(facing.x) >= absf(facing.y):
		raised = "imu_head_side_open" if open else "imu_head_side"
		flipped = facing.x < 0.0
	elif facing.y > 0.0:
		raised = "imu_head_down_open" if open else "imu_head_down"
	return { "top": "imu_head_top_open" if open else "imu_head_top", "turn": (along if along.length() > 0.5 else e.face).angle(),
		"rear": imugi_rear(e), "raised": raised, "flipped": flipped }


## Whether Sprites draws a picture by this name (VIEW_ART, while art A15 is not merged).
static func _has(name: String) -> bool:
	return Sprites.SPRITES.has(name) or Sprites.HALVES.has(name) or _drawn(name)


## The head from above as a plain shape, in the place of imu_head_top until it is drawn: snout along +x, two eyes,
## two horns swept back; its mouth a red wedge when open.
func _top_shape(canvas: CanvasItem, open: bool, alpha: float) -> void:
	var inks := []
	for c in IMU_TOP_INKS:
		inks.append(Color(c, alpha))
	var shape := PackedVector2Array(IMU_TOP_SHAPE)
	canvas.draw_colored_polygon(shape, inks[0])
	shape.append(shape[0])
	canvas.draw_polyline(shape, inks[1], 2.0)
	canvas.draw_line(Vector2(-30, 0), Vector2(20, 0), inks[1], 2.0) # the ridge of its back
	for side in [-1.0, 1.0]:
		canvas.draw_rect(Rect2(Vector2(4.0, side * 10.0 - 2.0), Vector2(5.0, 4.0)), inks[2])
		canvas.draw_line(Vector2(-6.0, side * 13.0), Vector2(-24.0, side * 22.0), inks[4], 2.0)
	if open:
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(37, 0), Vector2(16, -6), Vector2(16, 6)]), inks[3])


## The frame of the coil ring's water a piece shows now (fx_imu_coil0..2, each piece a frame on from the last).
static func coil_frame(steps: int, piece: int) -> String:
	return "fx_imu_coil%d" % posmod(steps / COIL_TICK + piece, 3)


## 이무기's coil round him, on the ground: water it has stirred up along the ring where the blow is (between the
## ring's inner and outer radius), going slowly round. Not its body: that lies where it is, the one body it has.
func _coil(canvas: CanvasItem, h: Dictionary, steps: int) -> void:
	var mid: float = h.radius * (1.0 + h.inner) / 2.0
	var band: float = h.radius * (1.0 - h.inner)
	var drawn := _has("fx_imu_coil0")
	var wide: float = texture("fx_imu_coil0").get_width() if drawn else COIL_PIECE
	var n: int = maxi(6, roundi(TAU * mid / wide))
	if not drawn:
		canvas.draw_arc(h.pos.round(), mid, 0.0, TAU, 96, COIL_INKS[0], band)
	for i in n:
		var turn: float = TAU * i / n + steps * COIL_TURN
		canvas.draw_set_transform((h.pos + Vector2.from_angle(turn) * mid).round(), turn + PI / 2.0) # along the ring
		if drawn:
			var piece := texture(coil_frame(steps, i))
			canvas.draw_texture(piece, -piece.get_size() / 2.0)
		else: # a ripple and a fleck of foam, shifting with the frame
			var f := posmod(steps / COIL_TICK + i, 3)
			canvas.draw_line(Vector2(-wide * 0.3, (f - 1) * band * 0.25), Vector2(wide * 0.3, (f - 1) * band * 0.25), COIL_INKS[1], 2.0)
			canvas.draw_rect(Rect2(Vector2(wide * 0.4, (1 - f) * band * 0.3), Vector2(2.0, 2.0)), COIL_INKS[1])
		canvas.draw_set_transform(Vector2.ZERO)


## Where 이무기's head and segments are drawn: on its path (Enemy.parts' places, the whole body), each segment swayed
## a little sideways by a slow ripple that grows toward the tail (drawn only: the hits stay on the path). The
## segments slide between the path's points (Motion.path); places, when given, are a Motion's between two steps.
static func imugi_body(e, steps: float, places = null) -> Array:
	var out: Array = Motion.path(e) if places == null else places
	for i in range(1, out.size()):
		var along: Vector2 = out[i - 1] - out[i]
		if along == Vector2.ZERO:
			continue
		var share: float = float(i) / (out.size() - 1)
		out[i] = out[i] + along.normalized().orthogonal() * IMU_RIPPLE * share * sin(steps * IMU_RIPPLE_SPEED - i * IMU_RIPPLE_STEP)
	return out


## Something flying for a moment: 자라's spray, 이무기's jet, 풀무 귀신's gust, 쇠도깨비's scraps.
func _flying(canvas: CanvasItem, fl: Dictionary, steps: int) -> void:
	var done: float = clampf(1.0 - (fl.left + _lag()) / fl.total, 0.0, 1.0)
	match fl.what:
		"chain": # 저승차사's chain flying out along its line
			_chain(canvas, fl.from, fl.from + fl.dir * fl.length * minf(1.0, done * 2.0))
		"hon":
			var sc := texture("hon_scatter%d" % frame_at(Sprites.HON_TIMING.scatter, fl.total - fl.left, false))
			canvas.draw_texture(sc, (fl.from - Vector2(sc.get_width() / 2.0, sc.get_height())).round())
		"jet":
			var seg := texture("fx_jet_seg")
			var n: int = maxi(1, int(fl.length * minf(1.0, done * 2.0) / seg.get_width()))
			canvas.draw_set_transform(fl.from.round() + Vector2(0.0, -10.0), fl.dir.angle())
			for i in n:
				canvas.draw_texture(seg, Vector2(i * seg.get_width(), -seg.get_height() / 2.0))
			canvas.draw_texture(texture("fx_jet_tip"), Vector2(n * seg.get_width(), -4.0))
			canvas.draw_set_transform(Vector2.ZERO)
		"scrap":
			var sc := texture("soe_scrap%d" % ((steps / 3) % 2))
			canvas.draw_texture(sc, (fl.from + fl.dir * fl.length * done - sc.get_size() / 2.0).round())
		_:
			var name: String = ("fx_spray%d" if fl.what == "spray" else "fx_wind%d") % mini(2, int(done * 3.0))
			var tex := texture(name)
			var from: Array = FLY_FROM[fl.what] # where on its body it leaves: ahead of the feet, and how high (art-7.md)
			var k: float = maxf(1.0, fl.length - from[0]) / tex.get_width()
			canvas.draw_set_transform((fl.from + fl.dir * from[0]).round() + Vector2(0.0, from[1]), fl.dir.angle(), Vector2(k, maxf(1.0, k * 0.5)))
			canvas.draw_texture(tex, Vector2(0.0, -tex.get_height() / 2.0))
			canvas.draw_set_transform(Vector2.ZERO)


## 물귀신's arm stretched to the hand that holds him.
func _grab(canvas: CanvasItem, from: Vector2, to: Vector2) -> void:
	var reach := texture("mul_reach")
	var a: Vector2 = from + Vector2(0.0, -14.0)
	var b: Vector2 = to + WAIST # the hand holds him by the waist
	var n: int = maxi(1, int(a.distance_to(b) / reach.get_width()))
	for i in n:
		canvas.draw_texture(reach, (a.lerp(b, float(i) / n) - reach.get_size() / 2.0).round())
	var hand := texture("mul_hand")
	canvas.draw_texture(hand, (b - hand.get_size() / 2.0).round())


## 물안개 나루's mist: its two strips drawn slowly drifting across the field.
func _fog(canvas: CanvasItem, fog: String, steps: int) -> void:
	for band in FOG_BANDS:
		var tex := texture("%s%d" % [fog, band[1]])
		var x: float = fposmod(steps * band[2], tex.get_width())
		for i in range(-1, int(Config.VIEW.x / tex.get_width()) + 1):
			canvas.draw_texture(tex, Vector2(i * tex.get_width() + x, band[0]).round())


## 저승차사's chain from its hand to to: links of chasa_chain turned along it, the weight at the end.
func _chain(canvas: CanvasItem, from: Vector2, to: Vector2) -> void:
	var link := texture("chasa_chain")
	var a: Vector2 = from + Vector2(0.0, -74.0) # the throwing hand (art-18.md: the arm where it was, the feet 16 lower)
	var b: Vector2 = to + Vector2(0.0, -16.0)
	var n: int = maxi(1, int(a.distance_to(b) / link.get_width()))
	canvas.draw_set_transform(a.round(), (b - a).angle())
	for i in n:
		canvas.draw_texture(link, Vector2(i * link.get_width(), -link.get_height() / 2.0))
	canvas.draw_set_transform(Vector2.ZERO)
	var weight := texture("chasa_weight")
	canvas.draw_texture(weight, (b - weight.get_size() / 2.0).round())

## An object (맵 상호작용): plain shapes until art draws them (docs/shots/map-objects.md names the sprites wanted), the
## An object (맵 상호작용, 보스전의 지형) in art A9's drawings (art-9.md), its state showing: ready (a faint ring under
## the ones that answer a blow), warning, lit, frozen, cooling, broken; 이무기's body wound round a 말뚝, a wall's cracks.
## Each stands with its feet on its place (OBJ_FEET where they are not at the bottom middle); a pool lies centred on it.
const OBJ_READY := Color(1.0, 0.95, 0.8, 0.35)
const OBJ_TICK := { "jar": 60, "shrine": 8, "pool": 10, "lamp": 6, "cauldron": 12, "waterjar": 20 }
const OBJ_FEET := { "kiln": Vector2(24, 33) } # art-9.md: the 숯가마's mouth in front of where it stands
const PUDDLE := Color(0.45, 0.65, 0.9, 0.35)
const OBJ_ART := ["obj_jar_ready0", "obj_jar_ready1", "obj_jar_broken", "obj_shrine_ready0", "obj_shrine_ready1", "obj_shrine_ready2",
	"obj_shrine_ready3", "obj_shrine_pray0", "obj_shrine_pray1", "obj_shrine_used", "obj_kiln_ready", "obj_kiln_warn0", "obj_kiln_warn1",
	"obj_kiln_warn2", "obj_kiln_cool", "obj_pool_ready0", "obj_pool_ready1", "obj_pool_ready2", "obj_pool_ready3", "obj_pool_frozen",
	"obj_pool_cool", "obj_bellows_ready", "obj_bellows_blow0", "obj_bellows_blow1", "obj_bellows_blow2", "obj_bellows_cool",
	"obj_cauldron_ready0", "obj_cauldron_ready1", "obj_cauldron_cool", "obj_lamp_ready", "obj_lamp_lit0", "obj_lamp_lit1", "obj_lamp_lit2",
	"obj_lamp_lit3", "obj_lamp_cool", "obj_waterjar_ready0", "obj_waterjar_ready1", "obj_waterjar_broken", "obj_post_ready",
	"obj_post_coiled", "obj_wall_ready", "obj_wall_hit0", "obj_wall_cracked"]


## The drawing an object shows now.
static func prop_frame(o, steps: int) -> String:
	var tick: int = (steps + o.id * 7) / OBJ_TICK.get(o.kind, 10)
	match o.kind:
		"jar":
			return "obj_jar_broken" if o.state == "broken" else "obj_jar_ready%d" % (1 if tick % 8 == 0 else 0)
		"shrine":
			if o.state == "broken":
				return "obj_shrine_used"
			return "obj_shrine_pray%d" % (tick % 2) if o.t > 0 else "obj_shrine_ready%d" % (tick % 4)
		"kiln":
			if o.state == "warn":
				var r: Dictionary = o.get_meta("r", o.T)
				return "obj_kiln_warn%d" % mini(2, int(3.0 * (1.0 - float(o.t) / r.warn)))
			return "obj_kiln_cool" if o.state == "cool" else "obj_kiln_ready"
		"pool":
			match o.state:
				"frozen":
					return "obj_pool_frozen"
				"cool":
					return "obj_pool_cool"
			return "obj_pool_ready%d" % (tick % 4)
		"bellows":
			if o.state == "cool":
				var since: int = o.T.cool - o.t
				return "obj_bellows_blow%d" % mini(2, since / 4) if since < 12 else "obj_bellows_cool"
			return "obj_bellows_ready"
		"cauldron":
			return "obj_cauldron_cool" if o.state == "cool" else "obj_cauldron_ready%d" % (tick % 2)
		"lamp":
			match o.state:
				"lit":
					return "obj_lamp_lit%d" % (tick % 4)
				"cool":
					return "obj_lamp_cool"
			return "obj_lamp_ready"
		"waterjar":
			return "obj_waterjar_broken" if o.state == "broken" else "obj_waterjar_ready%d" % (tick % 2)
		"post":
			return "obj_post_coiled" if o.coiled > 0 else "obj_post_ready"
		"wall":
			return ["obj_wall_ready", "obj_wall_hit0", "obj_wall_cracked"][mini(o.cracks, 2)]
	return "obj_jar_ready0"


func _prop(canvas: CanvasItem, o, steps: int) -> void:
	var r: Dictionary = o.get_meta("r", o.T)
	if o.state == "ready" and not ["shrine", "post", "wall"].has(o.kind):
		canvas.draw_set_transform(o.pos.round(), 0.0, ELITE_RING)
		canvas.draw_arc(Vector2.ZERO, o.radius + 5.0, 0.0, TAU, 32, OBJ_READY, 1.5)
		canvas.draw_set_transform(Vector2.ZERO)
	var tex := texture(prop_frame(o, steps))
	var size := tex.get_size()
	var feet: Vector2 = size / 2.0 if o.kind == "pool" else OBJ_FEET.get(o.kind, Vector2(size.x / 2.0, size.y - 1.0))
	if o.kind == "shrine" and o.state == "ready" and o.t > 0: # how long he has stood on it
		canvas.draw_arc(o.pos + Vector2(0, -18), 22.0, -PI / 2.0, -PI / 2.0 + TAU * float(o.t) / o.T.stand, 32, Color("#ffd96b"), 2.0)
	canvas.draw_texture(tex, (o.pos - feet).round())
	if o.kind == "lamp" and o.state == "lit": # its light: no 혼 gets up in it, and 저승차사's name is wiped
		canvas.draw_set_transform(o.pos.round(), 0.0, ELITE_RING)
		canvas.draw_arc(Vector2.ZERO, r.reach, 0.0, TAU, 48, Color(1.0, 0.85, 0.45, 0.35), 1.5)
		canvas.draw_set_transform(Vector2.ZERO)


## The 물독's water on the ground while it lasts (화마 in it leaves no fire).
func _puddle(canvas: CanvasItem, pd: Dictionary) -> void:
	canvas.draw_set_transform(pd.pos.round(), 0.0, Vector2(1.0, 0.55))
	canvas.draw_circle(Vector2.ZERO, pd.radius, Color(PUDDLE, PUDDLE.a * clampf(pd.left / 60.0, 0.0, 1.0)))
	canvas.draw_set_transform(Vector2.ZERO)


## What a spirit leaves under an enemy (art-detail.md): the slow's ring at its feet, the gust behind it while it reels.
func _under(canvas: CanvasItem, e, steps: int) -> void:
	var k: float = maxf(1.0, e.radius * 2.0 / 16.0)
	if e.slow_left > 0 and e.frozen == 0:
		var slow := texture("fx_el_slow%d" % ((steps / EL_TICK) % 2))
		canvas.draw_set_transform(_at(e).round(), 0.0, Vector2(k, k))
		canvas.draw_texture(slow, -slow.get_size() / 2.0)
		canvas.draw_set_transform(Vector2.ZERO)
	if e.stagger > 0 and e.knock.length() > GUST_KNOCK:
		var gust := texture("fx_el_gust%d" % mini(2, (e.T.stagger - e.stagger) / 4))
		var dir: Vector2 = e.knock.normalized()
		canvas.draw_set_transform((_at(e) - dir * (e.radius + 4.0) + Vector2(0.0, -8.0)).round(), dir.angle())
		canvas.draw_texture(gust, -Vector2(gust.get_width(), gust.get_height() / 2.0))
		canvas.draw_set_transform(Vector2.ZERO)


## A frame's size. One seen from the front (UPRIGHT) is put together on its side frame's canvas, and Sprites knows
## it only by that name.
static func frame_size(name: String) -> Vector2:
	var plain := name.trim_suffix(UPRIGHT)
	if not _sizes.has(plain):
		_sizes[plain] = Vector2(Sprites.image(plain).get_size())
	return _sizes[plain]


## What a spirit leaves on an enemy, over its body: burning flames at its feet (thicker with more stacks), ice round it
## while it is frozen. Both grow with a big body.
func _over(canvas: CanvasItem, e, f: Dictionary, at: Vector2, steps: int) -> void:
	var size: Vector2 = frame_size(f.name)
	var k: float = maxf(1.0, size.x * 0.6 / 16.0)
	if e.burning():
		var burn := texture("fx_el_burn%d" % ((steps / EL_TICK + e.id) % 3))
		canvas.draw_set_transform((_at(e) + Vector2(0.0, -2.0)).round(), 0.0, Vector2(k, k))
		canvas.draw_texture(burn, -Vector2(burn.get_width() / 2.0, burn.get_height()), Color(1, 1, 1, clampf(0.55 + 0.15 * e.burn_stacks, 0.55, 1.0)))
		canvas.draw_set_transform(Vector2.ZERO)
	if e.frozen > 0:
		var ice := texture("fx_el_freeze%d" % ((steps / EL_TICK) % 2))
		canvas.draw_set_transform((at + size / 2.0).round(), 0.0, Vector2(k, k))
		canvas.draw_texture(ice, -ice.get_size() / 2.0)
		canvas.draw_set_transform(Vector2.ZERO)


## The spirit's flecks on a form's trail (art-detail.md: embers, drops, leaves, metal glints), in the trail's own
## frame; none without a spirit.
func _fleck(canvas: CanvasItem, s: Dictionary, at: Vector2, t: int) -> void:
	var sp: String = s.get("spirit", "")
	if sp == "":
		return
	canvas.draw_texture(texture("fx_fleck_%s%d" % [sp, (t / EL_TICK) % 2]), at)
