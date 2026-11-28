## How the 960x540 field is scaled to the window (docs/CONCEPT.md, 화면과 그림). Always 16:9: a wider or taller window
## shows the same field with bands at its sides (project.godot's aspect "keep"), so everyone sees the same ground and a
## replay or a bot run does not depend on the screen. The scale is whole when the field fits at least twice (a
## 1920x1080 monitor, a phone 1080 high), so every pixel is the same size; on a smaller window (a 1366x768 or 1600x900
## laptop) it is a fraction, so the field fills it. "Sharp" (선명하게) keeps it whole wherever it fits once.
extends RefCounted

const Config := preload("res://src/sim/config.gd")

const WHOLE_FROM := 2.0 # the field fits this many times or more: whole-number scaling
const BAND := Color("#0d0b12") # the bands beside the field


## The stretch for a window this size: Window.CONTENT_SCALE_STRETCH_INTEGER or _FRACTIONAL.
static func stretch_for(window: Vector2, sharp := false) -> int:
	var fits := minf(window.x / Config.VIEW.x, window.y / Config.VIEW.y)
	var whole := fits >= WHOLE_FROM or (sharp and fits >= 1.0)
	return Window.CONTENT_SCALE_STRETCH_INTEGER if whole else Window.CONTENT_SCALE_STRETCH_FRACTIONAL


## How many screen pixels one field pixel takes at that stretch (what the player sees).
static func scale_for(window: Vector2, sharp := false) -> float:
	var fits := minf(window.x / Config.VIEW.x, window.y / Config.VIEW.y)
	return floorf(fits) if stretch_for(window, sharp) == Window.CONTENT_SCALE_STRETCH_INTEGER else fits
