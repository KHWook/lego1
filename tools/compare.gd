## Puts named frames side by side on the canyon ground: once at the size the game shows them, once enlarged.
## godot --headless --path . --script res://tools/compare.gd -- out.png name [name...]
extends SceneTree

const Sprites := preload("res://src/art/sprites.gd")

const ZOOM := 6
const GAP := 8


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var imgs: Array = Array(args.slice(1)).map(func(n): return Sprites.image(n))
	var width := GAP
	var height := 0
	for img in imgs:
		width += img.get_width() + GAP
		height = maxi(height, img.get_height())
	var strip := Image.create_empty(width, height + GAP * 2, false, Image.FORMAT_RGBA8)
	strip.fill(Sprites.PALETTE["h"])
	var x := GAP
	for img in imgs:
		strip.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(x, GAP + height - img.get_height()))
		x += img.get_width() + GAP
	var big := strip.duplicate()
	big.resize(strip.get_width() * ZOOM, strip.get_height() * ZOOM, Image.INTERPOLATE_NEAREST)
	var one := strip.duplicate()
	one.resize(strip.get_width() * 2, strip.get_height() * 2, Image.INTERPOLATE_NEAREST)
	var out := Image.create_empty(big.get_width(), big.get_height() + one.get_height(), false, Image.FORMAT_RGBA8)
	out.fill(Sprites.PALETTE["h"])
	out.blit_rect(one, Rect2i(Vector2i.ZERO, one.get_size()), Vector2i.ZERO)
	out.blit_rect(big, Rect2i(Vector2i.ZERO, big.get_size()), Vector2i(0, one.get_height()))
	out.save_png(args[0])
	print("compare: wrote %s" % args[0])
	quit(0)
