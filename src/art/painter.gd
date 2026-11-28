## Decides what is painted where, by reading the world (D4): the ground, the clubs' ground warnings, shadows, then
## the dokkaebi and the swordsman from the back of the field to the front, each in the view and frame its facing and
## motion call for, with the slash's trail turned to the real aim. The pictures are src/art/sprites.gd's frames.
## Bodies face 8 ways (docs/CONCEPT.md, 방향과 모션): the swordsman from five drawn views (Sprites.MD_VIEWS), the side
## and diagonals drawn facing right and flipped for the left; a dokkaebi from three (down, side, up).
## Motions step by each frame's own length (Sprites.MD_TIMING, DOK_TIMING: frame_at); the fight's step counts in
## Config are held to those lengths (A3, problems()).
extends RefCounted

const Sprites := preload("res://src/art/sprites.gd")
const Config := preload("res://src/sim/config.gd")

## The view for each of the swordsman's 8 ways, counted clockwise on the screen from right (y is down), and whether
## it is flipped: right, down-right, down, down-left, left, up-left, up, up-right.
const WAYS := [
	["side", false], ["diag_down", false], ["down", false], ["diag_down", true],
	["side", true], ["diag_up", true], ["up", false], ["diag_up", false],
]
const DOK_VIEWS := ["down", "side", "up"]
const BODY := "md_swordsman_%s_%s%d" # view, motion, frame
const DOK := "dokkaebi_%s_%s%d"
const FEET := Vector2(20.0, 42.0) # where the feet are in a 40x44 swordsman frame: World.player.pos is drawn there
const DOK_FEET := Vector2(16.0, 30.0) # and in a 32x32 dokkaebi frame
const WAIST := Vector2(0.0, -12.0) # from his feet to his waist, where the slash's arc turns (art-1.md: (20, 30))
const SLASH_PIVOT := Vector2(0.0, 16.0) # the point of fx_slash* that sits on the waist (art-1.md)
const DASH_TRAIL_AT := Vector2(-18.0, -7.0) # fx_dash's corner, from the waist, before turning: behind him
const SLASH_FRAMES := 2 # attack frames 2..5 carry fx_slash0..3
const DASH_FRAMES := [1, 3] # dash frames 1..3 carry fx_dash
const SLASH_ABOVE := 0.35 # a slash aimed this far toward the camera (aim.y) is drawn over him, else under
const FLASH := 6 # steps a body shows white after it is hit
const BLINK := 4 # while he cannot be hit again, he blinks every this many steps
const SHADOW := Color(0.04, 0.02, 0.06, 0.32)
const SHADOW_SIZE := Vector2(13.0, 4.0) # half the swordsman's ground shadow's width and height
const DOK_SHADOW_SIZE := Vector2(11.0, 3.5)
const WARN := Color(0.86, 0.16, 0.12)
const WARN_FILL := [0.12, 0.38] # the warning's fill alpha when the club rises and as it lands
const WARN_RING := 0.8
const GROUND := Color("#5d6b4a") # a field of grass until the places are drawn (stage 3)
const TUFT := Color("#6f7f57")
const PEBBLE := Color("#4d5a3d")
const TUFT_EVERY := 23 # one grid cell in this many has a tuft or a pebble
const CELL := 16
const SHAKE_MARGIN := 16.0

var textures := {} # "<frame>|<flipped>|<white>" -> ImageTexture, made on first use
var ground: ImageTexture


func _init() -> void:
	ground = ImageTexture.create_from_image(ground_image())


## Every frame name the painter may look up in Sprites (A2 holds that each is drawn).
static func names() -> Array:
	var out := []
	for view in Sprites.MD_VIEWS:
		for motion in Sprites.MD_TIMING:
			for i in Sprites.MD_TIMING[motion].size():
				out.append(BODY % [view, motion, i])
	for view in DOK_VIEWS:
		for motion in Sprites.DOK_TIMING:
			for i in Sprites.DOK_TIMING[motion].size():
				out.append(DOK % [view, motion, i])
	for i in 4:
		out.append("fx_slash%d" % i)
	out.append("fx_dash")
	return out


## A2: the names it needs that Sprites does not draw. A3: the fight's step counts (Config) that do not match the
## frame lengths of the motions that show them. Each as a message; empty when all hold.
static func problems() -> Array:
	var have := Sprites.frames()
	var out := []
	for name in names():
		if not (have.has(name) or Sprites.SPRITES.has(name) or Sprites.HALVES.has(name)):
			out.append("[A2] the painter needs %s, which src/art/sprites.gd does not draw" % name)
	out.append_array(timing_problems(Sprites.MD_TIMING, Sprites.DOK_TIMING))
	return out


## A3, given the frame lengths (so the selftest can hand it wrong ones).
static func timing_problems(md: Dictionary, dok: Dictionary) -> Array:
	var out := []
	var want := [
		["Config.SLASH.steps", Config.SLASH.steps, _sum(md.attack, md.attack.size())],
		["Config.SLASH.hit_from", Config.SLASH.hit_from, _sum(md.attack, 2)],
		["Config.DASH.windup", Config.DASH.windup, _sum(md.dash, 1)],
		["Config.DASH.windup + move", Config.DASH.windup + Config.DASH.move, _sum(md.dash, 3)],
		["Config.DASH (all)", Config.DASH.windup + Config.DASH.move + Config.DASH.recover, _sum(md.dash, md.dash.size())],
		["Config.ROLL.steps", Config.ROLL.steps, _sum(md.roll, md.roll.size())],
		["Config.PLAYER.hurt", Config.PLAYER.hurt, _sum(md.hit, md.hit.size())],
		["Config.DOKKAEBI.attack", Config.DOKKAEBI.attack, _sum(dok.attack, dok.attack.size())],
		["Config.DOKKAEBI.telegraph", Config.DOKKAEBI.telegraph, _sum(dok.attack, 3)],
	]
	for w in want:
		if w[1] != w[2]:
			out.append("[A3] %s is %d steps but the frames that show it last %d (Sprites.MD_TIMING / DOK_TIMING). Fix: make them agree, in Config or with the art session." % w)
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


## The swordsman's frame now: { name, flipped, motion, index }. The motion follows what he is doing (Player.action);
## a slash that he walked out of shows walking.
static func body_frame(p, steps: int) -> Dictionary:
	var motion := "idle"
	var ticks := steps
	var loop := true
	match p.action:
		"dead":
			motion = "fall"
		"hurt":
			motion = "hit"
		"roll", "dash", "attack":
			motion = p.action
	if motion != "idle":
		ticks = maxi(0, p.act_t - 1)
		loop = false
	elif p.vel != Vector2.ZERO:
		motion = "walk"
		ticks = maxi(0, p.walk_steps - 1)
	var w: Array = WAYS[way(p.face)]
	var i := frame_at(Sprites.MD_TIMING[motion], ticks, loop)
	return { "name": BODY % [w[0], motion, i], "flipped": w[1], "motion": motion, "index": i }


## A dokkaebi's frame now, the same way, from its three views (the side flipped when it faces left).
static func dok_frame(e, steps: int) -> Dictionary:
	var view := "side" if absf(e.face.x) > absf(e.face.y) else ("up" if e.face.y < 0.0 else "down")
	var motion := "idle"
	var ticks: int = steps + e.id * 7 # so a crowd does not breathe as one
	var loop := true
	if e.state == "attack" and e.stagger == 0:
		motion = "attack"
		ticks = maxi(0, e.t - 1)
		loop = false
	elif e.vel != Vector2.ZERO:
		motion = "walk"
		ticks = maxi(0, e.walk_steps - 1)
	var i := frame_at(Sprites.DOK_TIMING[motion], ticks, loop)
	return { "name": DOK % [view, motion, i], "flipped": view == "side" and e.face.x < 0.0, "motion": motion, "index": i }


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
	canvas.draw_rect(Rect2(-Vector2.ONE * SHAKE_MARGIN, Config.VIEW + Vector2.ONE * SHAKE_MARGIN * 2.0), GROUND) # no band shows when the screen shakes
	canvas.draw_texture(ground, Vector2.ZERO)
	for e in world.enemies:
		if e.state == "attack" and e.stagger == 0 and e.t < Config.DOKKAEBI.telegraph:
			_warning(canvas, e.mark, Config.DOKKAEBI.smash_radius, float(e.t) / Config.DOKKAEBI.telegraph)
	var p = world.player
	_shadow(canvas, p.pos, SHADOW_SIZE)
	for e in world.enemies:
		_shadow(canvas, e.pos, DOK_SHADOW_SIZE)
	var bodies: Array = world.enemies.duplicate()
	bodies.append(p)
	bodies.sort_custom(func(a, b): return a.pos.y < b.pos.y)
	for b in bodies:
		if b == p:
			_swordsman(canvas, p, world.steps)
		else:
			var f := dok_frame(b, world.steps)
			var white: bool = b.stagger > Config.DOKKAEBI.stagger - FLASH
			canvas.draw_texture(texture(f.name, f.flipped, white), (b.pos - DOK_FEET).round())


func _swordsman(canvas: CanvasItem, p, steps: int) -> void:
	var f := body_frame(p, steps)
	var tex := texture(f.name, f.flipped, f.motion == "hit" and p.act_t <= FLASH)
	var big: bool = tex.get_size() != Vector2(Sprites.MD_SIZE) # an action frame: the character sits at MD_ACT_AT in it
	var origin := FEET + (Vector2(Sprites.MD_ACT_AT) if big else Vector2.ZERO)
	var feet: Vector2 = p.pos.round()
	var above: bool = p.aim.y >= SLASH_ABOVE
	if f.motion == "attack" and not above:
		_slash_trail(canvas, p, f.index)
	if f.motion == "dash":
		_dash_trail(canvas, p, f.index)
	var blink: bool = p.invuln > 0 and f.motion != "hit" and f.motion != "fall" and (steps / BLINK) % 2 == 1
	canvas.draw_texture(tex, feet - origin, Color(1.0, 1.0, 1.0, 0.35 if blink else 1.0))
	if f.motion == "attack" and above:
		_slash_trail(canvas, p, f.index)


## The slash's arc for this attack frame (fx_slash0..3 over frames 2..5), turned to the aim around his waist. Aimed
## left it is also flipped top to bottom, so it sweeps the same way round as aimed right.
func _slash_trail(canvas: CanvasItem, p, index: int) -> void:
	var n := index - SLASH_FRAMES
	if n < 0 or n > 3:
		return
	var flip := -1.0 if p.aim.x < 0.0 else 1.0
	canvas.draw_set_transform(p.pos.round() + WAIST, p.aim.angle(), Vector2(1.0, flip))
	canvas.draw_texture(texture("fx_slash%d" % n), -SLASH_PIVOT)
	canvas.draw_set_transform(Vector2.ZERO)


func _dash_trail(canvas: CanvasItem, p, index: int) -> void:
	if index < DASH_FRAMES[0] or index > DASH_FRAMES[1]:
		return
	canvas.draw_set_transform(p.pos.round() + WAIST, p.aim.angle())
	canvas.draw_texture(texture("fx_dash"), DASH_TRAIL_AT)
	canvas.draw_set_transform(Vector2.ZERO)


func _shadow(canvas: CanvasItem, at: Vector2, size: Vector2) -> void:
	canvas.draw_set_transform(at.round(), 0.0, size / size.x)
	canvas.draw_circle(Vector2.ZERO, size.x, SHADOW)
	canvas.draw_set_transform(Vector2.ZERO)


## A club's ground warning, done of 1: a disc that fills as the club rises, inside a ring where it lands.
func _warning(canvas: CanvasItem, at: Vector2, radius: float, done: float) -> void:
	canvas.draw_set_transform(at.round(), 0.0, Vector2(1.0, 0.6)) # the ground seen from above at a slant
	canvas.draw_circle(Vector2.ZERO, radius, Color(WARN, lerpf(WARN_FILL[0], WARN_FILL[1], done)))
	canvas.draw_circle(Vector2.ZERO, radius * done, Color(WARN, WARN_FILL[1]))
	canvas.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, Color(WARN, WARN_RING), 1.5)
	canvas.draw_set_transform(Vector2.ZERO)


## The ground: one colour with tufts and pebbles where a fixed hash of the cell puts them, the same every run.
static func ground_image() -> Image:
	var img := Image.create_empty(int(Config.VIEW.x), int(Config.VIEW.y), false, Image.FORMAT_RGBA8)
	img.fill(GROUND)
	for cy in int(Config.VIEW.y) / CELL:
		for cx in int(Config.VIEW.x) / CELL:
			var h := _hash(cx, cy)
			if h % TUFT_EVERY != 0:
				continue
			var at := Vector2i(cx * CELL + (h >> 5) % (CELL - 4), cy * CELL + (h >> 9) % (CELL - 4))
			if (h >> 13) % 3 == 0:
				img.fill_rect(Rect2i(at, Vector2i(3, 2)), PEBBLE)
			else: # a tuft: three blades
				img.fill_rect(Rect2i(at + Vector2i(0, 1), Vector2i(1, 2)), TUFT)
				img.fill_rect(Rect2i(at + Vector2i(1, 0), Vector2i(1, 3)), TUFT)
				img.fill_rect(Rect2i(at + Vector2i(2, 1), Vector2i(1, 2)), TUFT)
	return img


static func _hash(x: int, y: int) -> int:
	var h := (x * 73856093) ^ (y * 19349663)
	h = (h ^ (h >> 13)) * 1274126177
	return absi(h ^ (h >> 16))
