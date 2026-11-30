## A8: the walking ground quiet, the actors loud (docs/ART.md 3), measured on the fights draw_test draws. The bot
## fights each place's late segments (the same seeds and builds as tools/draw_test.gd); every EVERY steps the scene is
## drawn twice, the bare ground with its decorations (Painter.BARE) and the bodies alone (Painter.ACTORS), and read
## back. ArtChecks.screen_numbers measures the two: the L* standard deviation of the ground inside the walking middle
## (the field less Decor.MIDDLE_IN, where the rim's big things stand), and how the actors' silhouette edges stand off
## the ground right outside them (the lower quartile of the L* steps across the edge). A place's numbers are the mean over its pictures; they are held at tools/art_baseline.json's
## "screens" (worse by more than ArtChecks.SCREEN_SLACK fails). The whole is measured twice and must come out the same.
## The pixels can only be read back where something renders, so ./verify runs this in a window, not headless:
## godot --path . --script res://tools/screen_art.gd -- [--update-art-baseline] [--save=dir]
## --save writes each place's first picture of both layers there as <place>_bare.png and <place>_actors.png.
extends SceneTree

const World := preload("res://src/sim/world.gd")
const Config := preload("res://src/sim/config.gd")
const Build := preload("res://src/sim/build.gd")
const Bot := preload("res://src/bot.gd")
const Painter := preload("res://src/art/painter.gd")
const Decor := preload("res://src/art/decor.gd")
const DrawTest := preload("res://tools/draw_test.gd")
const ArtChecks := preload("res://tools/art_checks.gd")

const STEPS := 1200 # of each run, as draw_test
const EVERY := 100 # steps between two pictures


class Canvas extends Node2D:
	var paint := Callable()

	func _draw() -> void:
		if paint.is_valid():
			paint.call(self)


func _initialize() -> void:
	var update := OS.get_cmdline_user_args().has("--update-art-baseline")
	var fails := ArtChecks.screen_selftest()
	var save := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--save="):
			save = a.substr(7)
	var first: Dictionary = await measure(save)
	var again: Dictionary = await measure()
	if first != again:
		fails.append("[A8] the screens measured twice came out different: %s, then %s; something drawn is not decided by the seed and the step" % [first, again])
	var base := ArtChecks.load_baseline()
	var places: Array = first.keys()
	for p in places:
		if not (update and not base.screens.get(p, {}).has("edge")): # a place's first edge line is recorded, not judged
			fails += ArtChecks.judge_screen(p, first[p], base.screens)
	var shown := " ".join(places.map(func(p): return "%s %.1f/%.1f" % [p, first[p].ground, first[p].edge]))
	if update and fails.is_empty():
		for p in places:
			var now: Dictionary = first[p]
			var old: Dictionary = base.screens.get(p, {})
			if old.has("ground"):
				now = { "ground": minf(now.ground, old.ground), "edge": maxf(now.edge, old.edge) if old.has("edge") else now.edge }
			base.screens[p] = now
		ArtChecks.save_baseline(base)
		shown += " (the baseline is set to these)"
	for f in fails:
		printerr(f)
	print("screen: the walking ground's L* sd / the actors' silhouette edge L* step off the ground, by place: " + shown)
	print("screen: " + ("FAIL" if not fails.is_empty() else "PASS"))
	quit(0 if fails.is_empty() else 1)


## place -> { ground, edge }.
func measure(save := "") -> Dictionary:
	var size := Vector2i(Config.VIEW)
	var layers := []
	for transparent in [false, true]:
		var vp := SubViewport.new()
		vp.size = size
		vp.transparent_bg = transparent
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(vp)
		var c := Canvas.new()
		vp.add_child(c)
		layers.append([vp, c])
	var walk := Rect2i(Config.FIELD.grow(-Decor.MIDDLE_IN))
	var painter := Painter.new()
	var sums := {}
	for place in Config.PLACES:
		var deep: bool = place == "jeo"
		var ground := []
		var edge := []
		for run in ([DrawTest.RUNS[1]] if deep else DrawTest.RUNS):
			var w := World.new(11, Build.parse(run[1]).build, true, { "place": "sutgamagol" if deep else place })
			if deep:
				w.go_deep()
			else:
				w.begin_segment(run[0])
			var bot := Bot.new()
			layers[0][1].paint = func(c: CanvasItem) -> void: painter.draw(c, w, null, Painter.BARE)
			layers[1][1].paint = func(c: CanvasItem) -> void: painter.draw(c, w, null, Painter.ACTORS)
			for i in STEPS:
				w.step(bot.frame(w))
				if i % EVERY == EVERY - 1:
					layers[0][1].queue_redraw()
					layers[1][1].queue_redraw()
					await RenderingServer.frame_post_draw
					var bare: Image = layers[0][0].get_texture().get_image()
					var actors: Image = layers[1][0].get_texture().get_image()
					bare.convert(Image.FORMAT_RGBA8)
					actors.convert(Image.FORMAT_RGBA8)
					if save != "" and ground.is_empty():
						bare.save_png(save.path_join(place + "_bare.png"))
						actors.save_png(save.path_join(place + "_actors.png"))
					var n := ArtChecks.screen_numbers(bare.get_data().to_int32_array(), actors.get_data().to_int32_array(), size.x, size.y, walk)
					ground.append(n.ground)
					if n.edge >= 0.0:
						edge.append(n.edge)
		sums[place] = { "ground": snappedf(_mean(ground), 0.01), "edge": snappedf(_mean(edge), 0.01) }
	for l in layers:
		l[0].queue_free()
	return sums


static func _mean(xs: Array) -> float:
	var s := 0.0
	for x in xs:
		s += x
	return s / maxi(1, xs.size())
