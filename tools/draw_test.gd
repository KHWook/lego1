## The screen is drawn without a script error (G5): the bot fights the late segments of every place (the elite's and
## the boss's, and 저승 어귀), and every few steps the whole picture is drawn the way main.gd draws it: the ground, the
## warnings, the bodies, the effects, the air, the lights and the HUD. A drawing function that errors stops and draws
## the rest of the frame wrong or not at all, and no scene test hears it: here the error is in ./verify's log, which
## fails it. (The scene tests call the readers with worlds they build; this calls them with what a fight really has
## in it, such as a burst with no spirit's colour.)
extends RefCounted

const World := preload("res://src/sim/world.gd")
const Config := preload("res://src/sim/config.gd")
const Build := preload("res://src/sim/build.gd")
const Bot := preload("res://src/bot.gd")
const Painter := preload("res://src/art/painter.gd")
const Effects := preload("res://src/art/effects.gd")
const Motion := preload("res://src/art/motion.gd")
const Light := preload("res://src/art/light.gd")
const Weather := preload("res://src/art/weather.gd")
const Hud := preload("res://src/hud.gd")

## [segment from 0, build]: the elite's segment as the plain swordsman (no spirit: his bursts have no colour of their
## own), the boss's with the build the balance is measured with (it reaches every boss).
const RUNS := [[3, "검객"], [4, "검객,방울,화2,큰부채,금1"]]
const STEPS := 1200 # of each
const EVERY := 15 # steps between two pictures


## A node that draws what it is told to and counts the times.
class Canvas extends Node2D:
	var paint := Callable()
	var drawn := 0

	func _draw() -> void:
		drawn += 1
		paint.call(self)


## How many pictures a full run draws.
static func pictures() -> int:
	return (Config.PLACES.size() - 1) * RUNS.size() * (STEPS / EVERY) + STEPS / EVERY


## Every failure as a message; empty when all hold. tree: the SceneTree to draw in (await this).
static func run(tree: SceneTree) -> Array:
	var canvas := Canvas.new()
	tree.root.add_child(canvas)
	var light := Light.new()
	tree.root.add_child(light)
	var hud := Hud.new()
	tree.root.add_child(hud)
	var painter := Painter.new()
	var want := 0
	for place in Config.PLACES:
		var deep: bool = place == "jeo" # every place leads there: gone into from 숯가마골
		for run in ([RUNS[1]] if deep else RUNS):
			var segment: int = run[0]
			var w := World.new(11, Build.parse(run[1]).build, true, { "place": "sutgamagol" if deep else place })
			if deep:
				w.go_deep()
			else:
				w.begin_segment(segment)
			var bot := Bot.new()
			var fx := Effects.new()
			var motion := Motion.new()
			canvas.paint = func(c: CanvasItem) -> void:
				painter.draw(c, w, motion, Painter.GROUND)
				Weather.draw_clouds(c, w.ground_place(), w.steps)
				painter.draw(c, w, motion, Painter.WARNS)
				painter.draw(c, w, motion, Painter.OVER)
				fx.draw(c, motion.lag())
				Weather.draw(c, w.ground_place(), w.steps)
			for i in STEPS:
				w.step(bot.frame(w))
				fx.step(w)
				motion.capture(w)
				motion.blend = 0.5
				light.show_world(w, motion, fx) # every step: a burst lasts fewer steps than there are between two pictures
				if i % EVERY == 0:
					want += 1
					hud.show_world(w)
					canvas.queue_redraw()
					await tree.process_frame
	var out := []
	if canvas.drawn < want:
		out.append("the screen was drawn %d times of %d: the pictures are not being drawn here, so this proves nothing" % [canvas.drawn, want])
	canvas.paint = func(_c: CanvasItem) -> void: pass
	canvas.queue_free()
	light.queue_free()
	hud.queue_free()
	return out
