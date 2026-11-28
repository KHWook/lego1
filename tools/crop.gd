## Saves one region of a frame, enlarged, to look at small detail such as a face.
## godot --headless --path . --script res://tools/crop.gd -- out.png name x y w h [scale]
extends SceneTree

const Sprites := preload("res://src/art/sprites.gd")


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var scale: int = int(a[6]) if a.size() > 6 else 16
	var img := Sprites.image(a[1])
	var back := Image.create_empty(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
	back.fill(Sprites.PALETTE["h"])
	back.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i.ZERO)
	var part := back.get_region(Rect2i(int(a[2]), int(a[3]), int(a[4]), int(a[5])))
	part.resize(part.get_width() * scale, part.get_height() * scale, Image.INTERPOLATE_NEAREST)
	part.save_png(a[0])
	print("crop: wrote %s" % a[0])
	quit(0)
