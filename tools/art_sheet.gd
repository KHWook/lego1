## Saves every sprite enlarged as one PNG, so the art can be looked at without running the game. Exits 1 and saves
## nothing when a grid is broken (Sprites.problems()).
## godot --headless --path . --script res://tools/art_sheet.gd -- [out.png] [scale] [name-prefix]
extends SceneTree

const Sprites := preload("res://src/art/sprites.gd")

const BACK := Color("#5b4b4c") # the canyon ground, so contrast is judged against what the game shows
const GAP := 2 # sprite pixels between cells
const COLUMNS := 8


func _initialize() -> void:
	var problems := Sprites.problems()
	if not problems.is_empty():
		for p in problems:
			print("art: ", p)
		quit(1)
		return
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "res://docs/shots/sprites.png"
	var scale: int = int(args[1]) if args.size() > 1 else 6
	var prefix: String = args[2] if args.size() > 2 else ""
	var names: Array = Sprites.names().filter(func(n): return n.begins_with(prefix))
	var biggest := 0
	for n in names:
		var img: Image = Sprites.image(n)
		biggest = maxi(biggest, maxi(img.get_width(), img.get_height()))
	var cell := (biggest + GAP) * scale
	var lines := ceili(float(names.size()) / COLUMNS)
	var sheet := Image.create_empty(COLUMNS * cell, lines * cell, false, Image.FORMAT_RGBA8)
	sheet.fill(BACK)
	for i in names.size():
		var img: Image = Sprites.image(names[i])
		img.resize(img.get_width() * scale, img.get_height() * scale, Image.INTERPOLATE_NEAREST)
		sheet.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(i % COLUMNS, i / COLUMNS) * cell + Vector2i(scale, scale))
	sheet.save_png(out)
	for line in lines:
		print("row %d: %s" % [line + 1, ", ".join(names.slice(line * COLUMNS, (line + 1) * COLUMNS))])
	print("art_sheet: wrote %s" % out)
	quit(0)
