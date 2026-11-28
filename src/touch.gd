## Touch controls for playing on a phone (docs/CONCEPT.md, 조작): a stick that appears where the left thumb lands and
## steers in any of Config.STICK_DIRECTIONS directions, a big attack button at the bottom right, the skill button
## above it, the dodge button to its left, and a pause button at the top. Part of the bridge with src/main.gd: it turns
## screen touches into the same action names the keys give and the stick into a direction number (InputFrame.stick),
## so the simulation reads no screen (S1), and each tap counts for exactly one step (D6: take()).
## Shown once the screen is touched (or the device says it has a touch screen) and hidden again by a key press.
## The buttons are plain circles until their pictures are drawn (sprite names to come: touch_ring, touch_knob,
## touch_button).
extends Node2D

const Config := preload("res://src/sim/config.gd")

signal pause_pressed # the pause button, or a tap anywhere while paused

const VIEW: Vector2 = Config.VIEW
const DEAD := 8.0 # pixels the thumb moves from where it landed before the swordsman walks
const DEAD_STOP := 5.0 # once walking, it stops only when the thumb comes back this close, so a still thumb does not stutter
const REACH := 32.0 # how far the knob goes from the ring's middle; past it the ring follows the thumb
const TURN_HOLD := 0.7 # a thumb must turn this many direction steps away before the direction changes
const STICK_TOP := 96.0 # the stick starts only below the top strip, where the pause button and the HUD are
const ATTACK := Vector2(VIEW.x - 84.0, VIEW.y - 84.0) # the big button's middle, clear of the edges and rounded corners
const ATTACK_REACH := 56.0
const SKILL := ATTACK + Vector2(0.0, -104.0) # above the big button
const SKILL_REACH := 40.0
const DODGE := ATTACK + Vector2(-112.0, 28.0) # left of the big button, low where the thumb rests
const DODGE_REACH := 40.0
const PAUSE := Vector2(VIEW.x - 32.0, 32.0)
const PAUSE_REACH := 26.0
const BUTTONS := [["attack", ATTACK, ATTACK_REACH], ["skill", SKILL, SKILL_REACH], ["dodge", DODGE, DODGE_REACH]]
const LOOK := 0.35 # how solid the controls are while untouched
const LOOK_DOWN := 0.75 # and while pressed
const INK := Color("#1b1726")
const PAPER := Color("#f3ecdc")

var on := false # the controls are shown and listen
var mode := "play" # set by main.gd every frame: "play" or "paused"
var stick := -1 # the touch index steering, -1 when none
var stick_from := Vector2.ZERO # the ring's middle
var stick_at := Vector2.ZERO # the thumb
var heading := -1 # the direction the stick gives now, one of Config.STICK_DIRECTIONS, -1 while it is not pushed
var buttons := {} # touch index -> the action it holds down
var presses := {} # actions pressed since main.gd last took them


func _ready() -> void:
	on = DisplayServer.is_touchscreen_available()


func _input(event: InputEvent) -> void:
	if handle(event):
		get_viewport().set_input_as_handled()


## Takes one input event; true when it was a touch this used. A key press hides the controls, a touch shows them.
func handle(event: InputEvent) -> bool:
	var k := event as InputEventKey
	if k != null and k.pressed:
		on = false
		release()
		return false
	var t := event as InputEventScreenTouch
	var d := event as InputEventScreenDrag
	if t == null and d == null:
		return false
	if t != null and t.pressed:
		on = true
	if d != null:
		if d.index != stick:
			return false
		stick_at = d.position
		var off := stick_at - stick_from
		if off.length() > REACH: # the ring follows the thumb, so turning back answers at once
			stick_from = stick_at - off.normalized() * REACH
		heading = direction(stick_at - stick_from, heading)
		return true
	if not t.pressed:
		if t.index == stick:
			stick = -1
			heading = -1
		buttons.erase(t.index)
		return true
	if mode == "paused":
		pause_pressed.emit()
		return true
	if t.position.distance_to(PAUSE) <= PAUSE_REACH:
		pause_pressed.emit()
		return true
	for b in BUTTONS:
		if t.position.distance_to(b[1]) <= b[2]:
			buttons[t.index] = b[0]
			presses[b[0]] = true
			return true
	if t.position.x < VIEW.x / 2.0 and t.position.y >= STICK_TOP and stick < 0:
		stick = t.index
		stick_from = t.position
		stick_at = t.position
		heading = -1
	return true


## Lets go of everything, as when the window loses focus.
func release() -> void:
	stick = -1
	heading = -1
	buttons.clear()


## The actions held right now: the buttons down.
func held() -> Dictionary:
	var out := {}
	if not on or mode != "play":
		return out
	for action in buttons.values():
		out[action] = true
	return out


## The way the stick steers right now, for InputFrame.stick: one of Config.STICK_DIRECTIONS, -1 when it is not pushed.
func steer() -> int:
	return heading if on and mode == "play" and stick >= 0 else -1


## The actions pressed since the last call, each once (D6).
func take() -> Dictionary:
	var out := presses
	presses = {}
	return out if on else {}


## The direction a stick pushed this far gives, counted clockwise on the screen from right, or -1 inside the dead
## zone. was is the direction it gave last: it keeps walking down to DEAD_STOP, and keeps its direction until the
## thumb has turned TURN_HOLD steps from it, so a thumb resting on a boundary does not flicker between two.
static func direction(off: Vector2, was := -1, dead := DEAD, dead_stop := DEAD_STOP) -> int:
	if off.length() < (dead_stop if was >= 0 else dead):
		return -1
	var n: int = Config.STICK_DIRECTIONS
	var step := TAU / n
	if was >= 0 and absf(angle_difference(was * step, off.angle())) < TURN_HOLD * step:
		return was
	return posmod(roundi(off.angle() / step), n)


## Call every drawn frame, after main.gd has set mode.
func frame() -> void:
	if mode != "play":
		release()
	queue_redraw()


func _draw() -> void:
	if not on:
		return
	_button(PAUSE, PAUSE_REACH * 0.6, mode == "paused")
	if mode != "play":
		return
	var down := buttons.values()
	for b in BUTTONS:
		_button(b[1], b[2] * 0.7, down.has(b[0]))
	if stick >= 0:
		draw_arc(stick_from, REACH, 0.0, TAU, 48, Color(PAPER, LOOK_DOWN), 3.0)
		_button(stick_from + (stick_at - stick_from).limit_length(REACH), 14.0, true)


func _button(at: Vector2, radius: float, down: bool) -> void:
	draw_circle(at, radius + 2.0, Color(INK, LOOK_DOWN if down else LOOK))
	draw_circle(at, radius, Color(PAPER, LOOK_DOWN if down else LOOK))
