## Lays the pilot art out on one 960x540 field at the size the game shows it, and saves it at 1x and 2x (the PC window).
## godot --headless --path . --script res://tools/preview.gd -- [out-dir]
extends SceneTree

const Sprites := preload("res://src/art/sprites.gd")

const W := 960
const H := 540
const TILE := 32
const ROCKS := [Vector2i(70, 60), Vector2i(860, 90), Vector2i(150, 470), Vector2i(790, 455), Vector2i(620, 40)]
const CRACKS := [Vector2i(110, 300), Vector2i(780, 250), Vector2i(560, 500), Vector2i(260, 150)]
const ASH := [Vector2i(200, 90), Vector2i(700, 160), Vector2i(330, 480), Vector2i(880, 360), Vector2i(40, 380)]

var field: Image


func _initialize() -> void:
	var problems := Sprites.problems()
	if not problems.is_empty():
		for p in problems:
			print("art: ", p)
		quit(1)
		return
	var args := OS.get_cmdline_user_args()
	var dir: String = args[0] if args.size() > 0 else "res://docs/shots"
	field = Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	_ground()
	# The four directions standing, then walking.
	var x := 352
	for name in ["swordsman_down_idle0", "swordsman_side_idle0", "swordsman_up_idle0"]:
		_put(name, Vector2i(x, 56))
		x += 64
	_put("swordsman_side_idle0", Vector2i(x, 56), true)
	x = 224
	for pose in ["walk0", "walk1", "walk2", "walk3"]:
		_put("swordsman_side_" + pose, Vector2i(x, 136))
		x += 48
	x += 32
	for pose in ["walk0", "walk1", "walk2", "walk3"]:
		_put("swordsman_down_" + pose, Vector2i(x, 136))
		x += 48
	# The enemy and the spirit.
	_glow(Vector2i(492, 228), 22)
	_glow(Vector2i(540, 228), 22)
	_put("beetle_a", Vector2i(384, 216))
	_put("beetle_b", Vector2i(424, 216))
	_put("fire_spirit_a", Vector2i(480, 212))
	_put("fire_spirit_b", Vector2i(528, 212))
	# A fight: the swordsman swings with the fire spirit in his sword arm's slot.
	_glow(Vector2i(420, 356), 26)
	_put("fire_spirit_a", Vector2i(408, 340))
	_put("swordsman_side_idle0", Vector2i(432, 360))
	_slash(Vector2i(448, 380), 11, 24)
	_put("beetle_a", Vector2i(492, 368))
	_put("beetle_b", Vector2i(520, 396))
	_put("beetle_a", Vector2i(548, 352))
	field.save_png(dir + "/preview.png")
	var big := field.duplicate()
	big.resize(W * 2, H * 2, Image.INTERPOLATE_NEAREST)
	big.save_png(dir + "/preview_2x.png")
	var fight := field.get_region(Rect2i(380, 320, 200, 112))
	fight.resize(800, 448, Image.INTERPOLATE_NEAREST)
	fight.save_png(dir + "/preview_fight.png")
	print("preview: wrote preview.png, preview_2x.png and preview_fight.png to %s" % dir)
	quit(0)


func _ground() -> void:
	var tile := Sprites.image("ground_canyon")
	for ty in ceili(float(H) / TILE):
		for tx in W / TILE:
			var t := tile.duplicate()
			var turn := (tx * 7 + ty * 13 + tx * ty) % 4 # flip tiles so the pattern does not repeat in lines
			if turn & 1:
				t.flip_x()
			if turn & 2:
				t.flip_y()
			field.blit_rect(t, Rect2i(0, 0, TILE, TILE), Vector2i(tx * TILE, ty * TILE))
	for p in ASH:
		_put("ash", p)
	for p in CRACKS:
		_glow(p + Vector2i(12, 3), 14)
		_put("ember_crack", p)
	for p in ROCKS:
		_put("rock", p)


func _put(name: String, at: Vector2i, flip := false) -> void:
	var img := Sprites.image(name)
	if flip:
		img.flip_x()
	field.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), at)


## A warm light in three steps, so it stays pixel art.
func _glow(center: Vector2i, radius: int) -> void:
	var warm := Color("#ff9a33")
	for step in 3:
		var r := radius * (3 - step) / 3
		var light := Color(warm, 0.07)
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				if x * x + y * y <= r * r:
					_add(center + Vector2i(x, y), light)


## A crescent of fire to the right of center: thickest straight ahead, fading to a point at both ends.
func _slash(center: Vector2i, inner: int, outer: int) -> void:
	var colours := [Sprites.PALETTE["O"], Sprites.PALETTE["o"], Sprites.PALETTE["F"], Sprites.PALETTE["f"]]
	for y in range(-outer, outer + 1):
		for x in range(0, outer + 1):
			var d := sqrt(x * x + y * y)
			var angle := absf(atan2(y, x))
			if angle > deg_to_rad(75):
				continue
			var reach := 1.0 - angle / deg_to_rad(75)
			var from := outer - (outer - inner) * reach
			if d < from or d > outer:
				continue
			var band := clampi(int((d - from) / maxf(outer - from, 1.0) * 4.0), 0, 3)
			field.set_pixelv(center + Vector2i(x, y), colours[band])


func _add(p: Vector2i, light: Color) -> void:
	if p.x < 0 or p.y < 0 or p.x >= W or p.y >= H:
		return
	var c := field.get_pixelv(p)
	field.set_pixelv(p, Color(minf(c.r + light.r * light.a, 1.0), minf(c.g + light.g * light.a, 1.0), minf(c.b + light.b * light.a, 1.0), c.a))
