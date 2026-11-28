## The fight's HUD (docs/CONCEPT.md, 화면 구성), only what stage 1 has: the swordsman's hp at the top left and the
## segment's progress at the top middle (a bar for the wave's time, and five marks for the five segments, the first
## lit). And how a segment ends: the screen warms when the wave is cleared and darkens red when he falls. No words
## yet: the pixel font is chosen with the HUD's words (docs/DECISIONS.md, stage 1). Reads the world only (D4).
extends Node2D

const Config := preload("res://src/sim/config.gd")

const HP_AT := Vector2(20.0, 18.0) # the first hp mark's middle
const HP_GAP := 18.0
const HP_SIZE := 6.0 # half a mark's height
const BAR := Rect2(380.0, 14.0, 200.0, 6.0) # the wave's time
const MARKS := 5 # segments in an expedition (docs/CONCEPT.md, 원정의 구조)
const MARK_GAP := 14.0
const MARK_SIZE := 3.0
const MARK_Y := 30.0
const INK := Color("#1b1726")
const RED := Color("#e0483a")
const EMPTY := Color("#3a3550")
const GOLD := Color("#ffd96b")
const PAPER := Color("#f3ecdc")
const CLEAR := Color(1.0, 0.85, 0.45, 0.18)
const FELL := Color(0.25, 0.02, 0.05, 0.45)

var world


func show_world(w) -> void:
	world = w
	queue_redraw()


func _draw() -> void:
	if world == null:
		return
	if world.phase == "clear":
		draw_rect(Rect2(Vector2.ZERO, Config.VIEW), CLEAR)
	elif world.phase == "dead":
		draw_rect(Rect2(Vector2.ZERO, Config.VIEW), FELL)
	for i in Config.PLAYER.hp:
		_diamond(HP_AT + Vector2(HP_GAP * i, 0.0), HP_SIZE, RED if i < world.player.hp else EMPTY)
	draw_rect(BAR.grow(1.0), INK)
	draw_rect(BAR, EMPTY)
	var done: float = 1.0 if world.phase == "clear" else clampf(world.time / Config.WAVE.length, 0.0, 1.0)
	draw_rect(Rect2(BAR.position, Vector2(BAR.size.x * done, BAR.size.y)), GOLD if world.phase == "clear" else PAPER)
	var left := BAR.get_center().x - MARK_GAP * (MARKS - 1) / 2.0
	for i in MARKS:
		_diamond(Vector2(left + MARK_GAP * i, MARK_Y), MARK_SIZE, GOLD if i == 0 else EMPTY)


func _diamond(at: Vector2, half: float, color: Color) -> void:
	var outline := PackedVector2Array([at + Vector2(0, -half - 1), at + Vector2(half + 1, 0), at + Vector2(0, half + 1), at + Vector2(-half - 1, 0)])
	draw_colored_polygon(outline, INK)
	var inner := PackedVector2Array([at + Vector2(0, -half), at + Vector2(half, 0), at + Vector2(0, half), at + Vector2(-half, 0)])
	draw_colored_polygon(inner, color)
