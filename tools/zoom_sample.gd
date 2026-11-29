## The "camera zoomed in" sample (docs/shots/zoom-sample.md). Not part of the game: it only writes pictures.
##   godot --headless --path . --script res://tools/zoom_sample.gd -- <a 1920x1080 --shot of the game>
## Writes docs/shots/zoom_sample.png (1920x1080: a quarter of that screen's ground at twice the size, the 64x80
## swordsman and the 56x52 dokkaebi on it, one drawn pixel = one pixel of a 960x540 view), zoom_sample_compare.png
## (the game's screen now, and the sample, side by side at half size), zoom_sample_sheet.png (the drawings, 4x) and
## zoom_sample_walk.gif.
extends SceneTree

const Sprites := preload("res://src/art/sprites.gd")
const Art := preload("res://tools/zoom_sample_art.gd")
const VIEW := Vector2i(960, 540)
const WALK := ["zs_swordsman_walk0", "zs_swordsman_walk1", "zs_swordsman_walk2", "zs_swordsman_walk3"]
const GAT_AT := Vector2i(0, 0) # the gat's layer on the swordsman's frame
const GAT_DROP := { "zs_swordsman_walk1": -1, "zs_swordsman_walk3": -1 } # it rises with the body


func _grid(name: String) -> Image:
	var rows: Array = Art.ART[name]
	var img := Image.create_empty(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			img.set_pixel(x, y, Sprites.PALETTE[rows[y][x]])
	return img


## The swordsman's frame with his gat laid over it.
func _swordsman(name: String) -> Image:
	var img := _grid(name)
	var gat := _grid("zs_gat")
	img.blend_rect(gat, Rect2i(Vector2i.ZERO, gat.get_size()), GAT_AT + Vector2i(0, GAT_DROP.get(name, 0)))
	return img


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("zoom_sample: give the path of a 1920x1080 --shot of the game")
		quit(1)
		return
	var shot := Image.load_from_file(args[0])
	shot.convert(Image.FORMAT_RGBA8)
	var now := shot.duplicate() as Image
	now.resize(VIEW.x, VIEW.y, Image.INTERPOLATE_NEAREST) # the game's own 960x540 pixels
	# the ground: the lower right quarter of the view (no HUD there), each of its pixels made four
	var ground := now.get_region(Rect2i(VIEW.x / 2, VIEW.y / 2, VIEW.x / 2, VIEW.y / 2))
	ground.resize(VIEW.x, VIEW.y, Image.INTERPOLATE_NEAREST)
	var view := ground.duplicate() as Image
	var feet := Vector2i(400, 330)
	var man := _swordsman("zs_swordsman_stand")
	view.blend_rect(man, Rect2i(Vector2i.ZERO, man.get_size()), feet - Vector2i(31, 77))
	var walking := _swordsman("zs_swordsman_walk0")
	view.blend_rect(walking, Rect2i(Vector2i.ZERO, walking.get_size()), Vector2i(250, 430) - Vector2i(31, 77))
	for i in 2:
		var dok := _grid("zs_dokkaebi%d" % (i * 2))
		dok.flip_x()
		var at: Vector2i = [Vector2i(560, 320), Vector2i(690, 420)][i]
		view.blend_rect(dok, Rect2i(Vector2i.ZERO, dok.get_size()), at - Vector2i(28, 49))
	var big := view.duplicate() as Image
	big.resize(VIEW.x * 2, VIEW.y * 2, Image.INTERPOLATE_NEAREST)
	big.save_png("res://docs/shots/zoom_sample.png")
	var both := Image.create_empty(VIEW.x * 2 + 8, VIEW.y, false, Image.FORMAT_RGBA8)
	both.fill(Color("#1b1726"))
	both.blit_rect(now, Rect2i(Vector2i.ZERO, VIEW), Vector2i.ZERO)
	both.blit_rect(view, Rect2i(Vector2i.ZERO, VIEW), Vector2i(VIEW.x + 8, 0))
	both.save_png("res://docs/shots/zoom_sample_compare.png")
	_sheet()
	_gif("res://docs/shots/zoom_sample_walk.gif", WALK.map(func(n): return _swordsman(n)), 4, 14)
	print("zoom_sample: wrote docs/shots/zoom_sample.png, zoom_sample_compare.png, zoom_sample_sheet.png, zoom_sample_walk.gif")
	quit(0)


## The drawings in a row at 4x, beside the game's 40x50 swordsman and 32x32 dokkaebi at the same scale.
func _sheet() -> void:
	var imgs: Array = [Sprites.image("md_swordsman_side_idle0"), _swordsman("zs_swordsman_stand")]
	imgs += WALK.map(func(n): return _swordsman(n))
	imgs += [Sprites.image("dokkaebi_side_idle0"), _grid("zs_dokkaebi0"), _grid("zs_dokkaebi1"), _grid("zs_dokkaebi2")]
	var w := 4
	for i in imgs:
		w += i.get_width() + 4
	var out := Image.create_empty(w, 88, false, Image.FORMAT_RGBA8)
	out.fill(Sprites.PALETTE["h"])
	var x := 4
	for i in imgs:
		out.blend_rect(i, Rect2i(Vector2i.ZERO, i.get_size()), Vector2i(x, 84 - i.get_height()))
		x += i.get_width() + 4
	out.resize(out.get_width() * 4, out.get_height() * 4, Image.INTERPOLATE_NEAREST)
	out.save_png("res://docs/shots/zoom_sample_sheet.png")


## A looping GIF of the frames on the ground's colour, each pixel zoom wide, each frame for ticks/100 s. The pixels
## are written as 8-bit codes with the code table cleared before it can grow: no compression, any decoder reads it.
func _gif(path: String, frames: Array, zoom: int, ticks: int) -> void:
	var bg: Color = Sprites.PALETTE["h"]
	var size: Vector2i = frames[0].get_size() * zoom
	var palette: Array[Color] = [bg]
	var index := { bg.to_rgba32(): 0 }
	var pixels: Array = []
	for f in frames:
		var flat := Image.create_empty(f.get_width(), f.get_height(), false, Image.FORMAT_RGBA8)
		flat.fill(bg)
		flat.blend_rect(f, Rect2i(Vector2i.ZERO, f.get_size()), Vector2i.ZERO)
		flat.resize(size.x, size.y, Image.INTERPOLATE_NEAREST)
		var data := PackedByteArray()
		data.resize(size.x * size.y)
		for y in size.y:
			for x in size.x:
				var c := flat.get_pixel(x, y)
				c.a = 1.0
				var key := c.to_rgba32()
				if not index.has(key):
					index[key] = palette.size()
					palette.append(c)
				data[y * size.x + x] = index[key]
		pixels.append(data)
	assert(palette.size() <= 128, "zoom_sample: the GIF holds 128 colours")
	var out := PackedByteArray()
	out.append_array("GIF89a".to_ascii_buffer())
	out.append_array([size.x & 255, size.x >> 8, size.y & 255, size.y >> 8, 0xF6, 0, 0]) # a global table of 128 colours
	for i in 128:
		var c: Color = palette[i] if i < palette.size() else Color.BLACK
		out.append_array([c.r8, c.g8, c.b8])
	out.append_array([0x21, 0xFF, 11])
	out.append_array("NETSCAPE2.0".to_ascii_buffer())
	out.append_array([3, 1, 0, 0, 0]) # loop for ever
	for data in pixels:
		out.append_array([0x21, 0xF9, 4, 0, ticks & 255, ticks >> 8, 0, 0])
		out.append_array([0x2C, 0, 0, 0, 0, size.x & 255, size.x >> 8, size.y & 255, size.y >> 8, 0, 7])
		var codes := PackedByteArray()
		for i in data.size():
			if i % 120 == 0:
				codes.append(128) # clear
			codes.append(data[i])
		codes.append(129) # end
		var at := 0
		while at < codes.size():
			var n := mini(255, codes.size() - at)
			out.append(n)
			out.append_array(codes.slice(at, at + n))
			at += n
		out.append(0)
	out.append(0x3B)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(out)
	file.close()
