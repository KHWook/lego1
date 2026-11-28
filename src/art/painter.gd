## Decides what is painted where, by reading the world (D4): the ground, then the swordsman in the view and pose his
## facing and walking call for. The pictures are src/art/sprites.gd's frames, made into textures once.
extends RefCounted

const Sprites := preload("res://src/art/sprites.gd")
const Config := preload("res://src/sim/config.gd")

const VIEWS := ["down", "up", "side"]
const IDLE := ["idle0", "idle1"]
const WALK := ["walk0", "walk1", "walk2", "walk3"]
const BODY := "md_swordsman_%s_%s" # view, pose: the 40x44 swordsman (Sprites.frames); side faces right
const BODY_SIZE := Vector2(40.0, 44.0)
const FEET := Vector2(20.0, 42.0) # where in the picture the feet are: World.player.pos is drawn there
const STRIDE := 24.0 # pixels walked per walking frame: two frames are a step, so at speed 160 about 3 steps a second
const BREATHE := 30 # steps per idle frame
const SIDE_SLACK := 0.01 # a facing turns the side view on only when it is this much more across than up or down
const SHADOW := Color(0.04, 0.02, 0.06, 0.32)
const SHADOW_SIZE := Vector2(13.0, 4.0) # half the ground shadow's width and height
const GROUND := Color("#5d6b4a") # a field of grass until the places are drawn (stage 3)
const TUFT := Color("#6f7f57")
const PEBBLE := Color("#4d5a3d")
const TUFT_EVERY := 23 # one grid cell in this many has a tuft or a pebble
const CELL := 16

var textures := {} # frame name -> ImageTexture; a side frame's "_left" is flipped
var ground: ImageTexture


func _init() -> void:
	for name in names():
		var img := Sprites.image(name)
		textures[name] = ImageTexture.create_from_image(img)
		if name.contains("_side_"):
			var left := img.duplicate()
			left.flip_x()
			textures[name + "_left"] = ImageTexture.create_from_image(left)
	ground = ImageTexture.create_from_image(ground_image())


## Every frame name the painter looks up in Sprites (A2 holds that each is drawn).
static func names() -> Array:
	var out := []
	for view in VIEWS:
		for pose in IDLE + WALK:
			out.append(BODY % [view, pose])
	return out


## The names it needs that Sprites does not draw (A2), each as a message; empty when all are there.
static func problems() -> Array:
	var have := Sprites.frames()
	var out := []
	for name in names():
		if not have.has(name):
			out.append("the painter needs %s, which src/art/sprites.gd does not draw (Sprites.frames)" % name)
	return out


## The frame the swordsman shows: [name, flipped]. The view follows his facing (across shows the side, flipped
## when he faces left); the pose steps with the distance walked while he walks, and breathes while he stands.
static func body_frame(p, steps: int) -> Array:
	var view := "down"
	if absf(p.face.x) > absf(p.face.y) + SIDE_SLACK:
		view = "side"
	elif p.face.y < 0.0:
		view = "up"
	var pose: String = IDLE[(steps / BREATHE) % IDLE.size()]
	if p.vel != Vector2.ZERO:
		pose = WALK[int(p.walked / STRIDE) % WALK.size()]
	return [BODY % [view, pose], view == "side" and p.face.x < 0.0]


func draw(canvas: CanvasItem, world) -> void:
	canvas.draw_texture(ground, Vector2.ZERO)
	var p = world.player
	var feet: Vector2 = p.pos.round()
	canvas.draw_set_transform(feet, 0.0, SHADOW_SIZE / SHADOW_SIZE.x)
	canvas.draw_circle(Vector2.ZERO, SHADOW_SIZE.x, SHADOW)
	canvas.draw_set_transform(Vector2.ZERO)
	var f := body_frame(p, world.steps)
	canvas.draw_texture(textures[f[0] + ("_left" if f[1] else "")], feet - FEET)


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
