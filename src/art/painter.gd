## Decides what is painted where, by reading the world (D4): the ground, then the swordsman in the view and pose his
## facing and walking call for. The pictures are src/art/sprites.gd's frames, made into textures once.
## The body faces 8 ways (docs/CONCEPT.md, 방향과 모션): five drawn views (front, front diagonal, side, back
## diagonal, back), the side and the diagonals drawn facing right and flipped for the left. Until a diagonal view is
## drawn, its way shows the nearest view that is: the front or the back.
extends RefCounted

const Sprites := preload("res://src/art/sprites.gd")
const Config := preload("res://src/sim/config.gd")

const VIEWS := ["down", "up", "side"] # drawn now; A2 holds that they stay drawn
## The diagonal views and the drawn view each falls back to while it is missing. Their names are provisional until
## the art session writes them in docs/shots/art-1.md: change them here, nothing else reads them.
const DIAGONALS := { "downdiag": "down", "updiag": "up" }
## The view for each of the 8 ways, counted clockwise on the screen from right (y is down), and whether it is
## flipped: right, down-right, down, down-left, left, up-left, up, up-right.
const WAYS := [
	["side", false], ["downdiag", false], ["down", false], ["downdiag", true],
	["side", true], ["updiag", true], ["up", false], ["updiag", false],
]
const IDLE := ["idle0", "idle1"]
const WALK := ["walk0", "walk1", "walk2", "walk3"]
const BODY := "md_swordsman_%s_%s" # view, pose: the 40x44 swordsman (Sprites.frames); side and diagonals face right
const BODY_SIZE := Vector2(40.0, 44.0)
const FEET := Vector2(20.0, 42.0) # where in the picture the feet are: World.player.pos is drawn there
const STRIDE := 24.0 # pixels walked per walking frame: two frames are a step, so at speed 160 about 3 steps a second
const BREATHE := 30 # steps per idle frame
const SHADOW := Color(0.04, 0.02, 0.06, 0.32)
const SHADOW_SIZE := Vector2(13.0, 4.0) # half the ground shadow's width and height
const GROUND := Color("#5d6b4a") # a field of grass until the places are drawn (stage 3)
const TUFT := Color("#6f7f57")
const PEBBLE := Color("#4d5a3d")
const TUFT_EVERY := 23 # one grid cell in this many has a tuft or a pebble
const CELL := 16

var textures := {} # frame name -> ImageTexture; "<name>_left" is the same frame flipped
var drawn := {} # the body frames Sprites draws, of names() and the diagonals: body_frame picks among them
var ground: ImageTexture


func _init() -> void:
	drawn = drawn_frames()
	for name in drawn:
		var img := Sprites.image(name)
		textures[name] = ImageTexture.create_from_image(img)
		var left := img.duplicate()
		left.flip_x()
		textures[name + "_left"] = ImageTexture.create_from_image(left)
	ground = ImageTexture.create_from_image(ground_image())


## Every frame name the painter needs from Sprites (A2 holds that each is drawn).
static func names() -> Array:
	return _frames(VIEWS)


static func _frames(views: Array) -> Array:
	var out := []
	for view in views:
		for pose in IDLE + WALK:
			out.append(BODY % [view, pose])
	return out


## The body frames Sprites draws now, as a set: the needed ones and whichever diagonal ones exist.
static func drawn_frames() -> Dictionary:
	var have := Sprites.frames()
	var out := {}
	for name in _frames(VIEWS + DIAGONALS.keys()):
		if have.has(name):
			out[name] = true
	return out


## The names it needs that Sprites does not draw (A2), each as a message; empty when all are there.
static func problems() -> Array:
	var have := Sprites.frames()
	var out := []
	for name in names():
		if not have.has(name):
			out.append("the painter needs %s, which src/art/sprites.gd does not draw (Sprites.frames)" % name)
	return out


## Which of the 8 ways (WAYS) a facing is: the nearest, counted clockwise from right.
static func way(face: Vector2) -> int:
	return posmod(roundi(face.angle() / (TAU / WAYS.size())), WAYS.size())


## The frame the swordsman shows: [name, flipped], among the frames in have (drawn_frames()). The view follows his
## facing (WAYS; a diagonal not drawn yet shows the front or the back, unflipped); the pose steps with the distance
## walked while he walks, and breathes while he stands.
static func body_frame(p, steps: int, have: Dictionary) -> Array:
	var pose: String = IDLE[(steps / BREATHE) % IDLE.size()]
	if p.vel != Vector2.ZERO:
		pose = WALK[int(p.walked / STRIDE) % WALK.size()]
	var w: Array = WAYS[way(p.face)]
	var name: String = BODY % [w[0], pose]
	if not have.has(name):
		return [BODY % [DIAGONALS[w[0]], pose], false]
	return [name, w[1]]


func draw(canvas: CanvasItem, world) -> void:
	canvas.draw_texture(ground, Vector2.ZERO)
	var p = world.player
	var feet: Vector2 = p.pos.round()
	canvas.draw_set_transform(feet, 0.0, SHADOW_SIZE / SHADOW_SIZE.x)
	canvas.draw_circle(Vector2.ZERO, SHADOW_SIZE.x, SHADOW)
	canvas.draw_set_transform(Vector2.ZERO)
	var f := body_frame(p, world.steps, drawn)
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
