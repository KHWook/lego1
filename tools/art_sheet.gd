## Saves every sprite enlarged as one PNG, so the art can be looked at without running the game. Exits 1 and saves
## nothing when a grid is broken (Sprites.problems()), and exits 1 when the sheet cannot be saved.
## godot --headless --path . --script res://tools/art_sheet.gd -- [out.png] [scale] [name-prefix] [--backgrounds]
## --backgrounds draws the sheet twice, on a light ground and on a dark one (out_light.png, out_dark.png): a picture
## should read on both (docs/ART.md 5), since every place's ground is a different colour.
## The sprites are packed in rows (shelves) by their own sizes, in name order, WIDTH pixels wide. An image can be at
## most MOST pixels on a side (Godot's limit), so the scale steps down from the one asked for until the sheet fits:
## with 1500 sprites, uniform cells at 6x came to about 86000 pixels high and the sheet silently stopped saving.
extends SceneTree

const Sprites := preload("res://src/art/sprites.gd")

const BACK := Color("#5b4b4c") # the canyon ground, so contrast is judged against what the game shows
const BACKS := { "_light": Color("#d9d2c3"), "_dark": Color("#17141d") } # --backgrounds: paper and night
const GAP := 2 # sprite pixels between sprites
const WIDTH := 4096 # the sheet's width, in sheet pixels
const MOST := 16384 # Image's largest side


func _initialize() -> void:
	var problems := Sprites.problems()
	if not problems.is_empty():
		for p in problems:
			print("art: ", p)
		quit(1)
		return
	var args := Array(OS.get_cmdline_user_args())
	var both := args.has("--backgrounds")
	args.erase("--backgrounds")
	var out: String = args[0] if args.size() > 0 else "res://docs/shots/sprites.png"
	var asked: int = int(args[1]) if args.size() > 1 else 6
	var prefix: String = args[2] if args.size() > 2 else ""
	var names: Array = Sprites.names().filter(func(n): return n.begins_with(prefix))
	var images := {}
	for n in names:
		images[n] = Sprites.image(n)
	var scale := asked
	var placed := pack(names, images, scale)
	while placed.height > MOST and scale > 1:
		scale -= 1
		placed = pack(names, images, scale)
	if placed.height > MOST:
		print("art_sheet: %d sprites do not fit one %dx%d sheet even at 1x; pass a name prefix" % [names.size(), WIDTH, MOST])
		quit(1)
		return
	var backs: Dictionary = BACKS if both else { "": BACK }
	for suffix in backs:
		var path: String = out if suffix == "" else out.get_basename() + suffix + "." + out.get_extension()
		var sheet := Image.create_empty(WIDTH, maxi(1, placed.height), false, Image.FORMAT_RGBA8)
		sheet.fill(backs[suffix])
		for n in names:
			var img: Image = images[n].duplicate()
			img.resize(img.get_width() * scale, img.get_height() * scale, Image.INTERPOLATE_NEAREST)
			sheet.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), placed.at[n])
		var err := sheet.save_png(path)
		if err != OK:
			print("art_sheet: could not save %s (error %d)" % [path, err])
			quit(1)
			return
		print("art_sheet: wrote %s: %d sprites at %dx%s, %dx%d" % [path, names.size(), scale, " (asked %dx)" % asked if scale != asked else "", WIDTH, placed.height])
	quit(0)


## Where each sprite goes on a sheet WIDTH wide at scale: { at: name -> Vector2i, height }. Rows fill left to right
## in name order; a row is as tall as its tallest sprite.
static func pack(names: Array, images: Dictionary, scale: int) -> Dictionary:
	var at := {}
	var x := 0
	var y := 0
	var row := 0
	for n in names:
		var size: Vector2i = images[n].get_size() * scale
		var step: int = GAP * scale
		if x > 0 and x + size.x + step > WIDTH:
			x = 0
			y += row + step
			row = 0
		at[n] = Vector2i(x + step, y + step)
		x += size.x + step
		row = maxi(row, size.y)
	return { "at": at, "height": y + row + GAP * scale * 2 }
