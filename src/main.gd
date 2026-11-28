## Boot, and the only bridge between the engine and the simulation. It turns key, pad and touch events into
## InputFrames, steps the world on Godot's fixed physics tick (D5), and shows the world by reading it (D4):
## src/art/painter.gd paints it. Words go in Control nodes such as Label, never into the world (C1).
## Touches become the same actions as keys in src/touch.gd, which main.gd merges in here. The window's scaling is
## src/screen.gd's rule. It also says which seed each run is played on (fresh_seed, or --seed=N, or the bot's 1).
## Flags (after --): --bot lets the bot fight, --seed=N plays seed N, --sharp keeps the scaling whole (Screen),
## --build=검객,큰부채,화2,방울,목1 picks the character and his gear and spirits (src/sim/build.gd),
## --auto attacks without the key held (the setting of docs/CONCEPT.md, 조작; on by itself with a touch screen).
extends Node2D

const World := preload("res://src/sim/world.gd")
const InputFrame := preload("res://src/sim/input_frame.gd")
const Config := preload("res://src/sim/config.gd")
const Bot := preload("res://src/bot.gd")
const Painter := preload("res://src/art/painter.gd")
const Touch := preload("res://src/touch.gd")
const Screen := preload("res://src/screen.gd")
const Effects := preload("res://src/art/effects.gd")
const Hud := preload("res://src/hud.gd")
const Build := preload("res://src/sim/build.gd")

## docs/CONCEPT.md, 조작. Esc pauses outside the world, so it is not here.
const KEYS := {
	KEY_LEFT: "left", KEY_A: "left", KEY_RIGHT: "right", KEY_D: "right",
	KEY_UP: "up", KEY_W: "up", KEY_DOWN: "down", KEY_S: "down",
	KEY_J: "attack", KEY_K: "skill", KEY_SPACE: "dodge",
}
const PAUSE_KEYS := [KEY_ESCAPE]
## The pad by position (Godot names the buttons as on an Xbox pad: A at the bottom, X at the left, Y at the top).
const PAD := {
	JOY_BUTTON_DPAD_LEFT: "left", JOY_BUTTON_DPAD_RIGHT: "right", JOY_BUTTON_DPAD_UP: "up", JOY_BUTTON_DPAD_DOWN: "down",
	JOY_BUTTON_X: "attack", JOY_BUTTON_Y: "skill", JOY_BUTTON_A: "dodge",
}
const PAD_PAUSE := JOY_BUTTON_START
const PAD_DEAD := 0.3 # how far the pad's left stick leans before it steers
const PAD_DEAD_STOP := 0.2 # once steering, it stops only below this
const SEED_MOST := 999999 # a run's seed is 1 to this: few enough digits to read and to type after --seed=
const STIR_BITS := 0x7fffffff # fresh_seed mixes on 31 bits, so that its products stay inside an int
const PAUSED_DIM := Color(0.05, 0.04, 0.08, 0.45)
const AGAIN_AFTER := 60 # steps an ending shows before a press starts the segment again
const BOT_AGAIN_AFTER := 180 # and before the demo bot starts the next seed by itself
const AGAIN_KEYS := ["attack", "skill", "dodge"]

var world
var painter
var touch
var bot = null # set by --bot: the bot plays instead of the player
var held_keys := {}
var held_pad := {}
var pending := {} # presses since the last step; each counts for exactly one step (D6)
var pad_heading := -1 # the way the pad's left stick steers, one of Config.STICK_DIRECTIONS, or -1
var paused := false
var sharp := false
var seed_value := 1
var seed_fixed := false
var auto := false # --auto, or a touch screen: attack without holding the key
var effects
var hud
var ended := 0 # steps since the segment ended
var build: Dictionary # --build=...: the character and what is in his two slots (src/sim/build.gd)


func _ready() -> void:
	var args := OS.get_cmdline_user_args()

	for a in args:
		if a.begins_with("--seed="):
			seed_value = int(a.substr(7))
			seed_fixed = true
	sharp = args.has("--sharp")
	if args.has("--bot"):
		bot = Bot.new()
		seed_fixed = true
	if not seed_fixed:
		seed_value = fresh_seed(Time.get_ticks_usec(), int(Time.get_unix_time_from_system()))
	build = Build.basic()
	for a in args:
		if a.begins_with("--build="):
			var read := Build.parse(a.substr(8))
			if read.error != "":
				push_warning("--build: %s; playing the plain swordsman" % read.error)
			build = read.build
	world = World.new(seed_value, build)
	painter = Painter.new()
	effects = Effects.new()
	auto = args.has("--auto")
	touch = Touch.new()
	touch.pause_pressed.connect(_toggle_pause)
	var layer := CanvasLayer.new() # the controls stay over the field
	hud = Hud.new()
	layer.add_child(hud)
	layer.add_child(touch)
	add_child(layer)
	RenderingServer.set_default_clear_color(Screen.BAND)
	get_tree().root.size_changed.connect(_fit)
	_fit()


## A seed for a run a person starts: two clocks mixed, 1 to SEED_MOST.
static func fresh_seed(ticks: int, unix: int) -> int:
	var h := ((ticks & STIR_BITS) * 31 + (unix & STIR_BITS)) & STIR_BITS
	h = ((h ^ (h >> 15)) * 2246822519) & STIR_BITS
	return 1 + (h ^ (h >> 13)) % SEED_MOST


func _fit() -> void:
	get_tree().root.content_scale_stretch = Screen.stretch_for(Vector2(get_tree().root.size), sharp)


func _toggle_pause() -> void:
	paused = not paused


## The action a key gives, or "".
static func key_action(keycode: int) -> String:
	return KEYS.get(keycode, "")


## The action a pad button gives, or "".
static func pad_action(button: int) -> String:
	return PAD.get(button, "")


## The way a pad stick leaning this way steers (InputFrame.stick), given the way it steered last.
static func pad_steer(lean: Vector2, was: int) -> int:
	return Touch.direction(lean, was, PAD_DEAD, PAD_DEAD_STOP)


func _unhandled_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	var b := event as InputEventJoypadButton
	if k != null:
		if k.echo:
			return
		if k.pressed and PAUSE_KEYS.has(k.keycode):
			_toggle_pause()
			return
		_press(held_keys, key_action(k.keycode), k.pressed)
	elif b != null:
		if b.pressed and b.button_index == PAD_PAUSE:
			_toggle_pause()
			return
		_press(held_pad, pad_action(b.button_index), b.pressed)


## A key or button went down or up: down is pressed for one step (D6) unless it was already held.
func _press(held: Dictionary, action: String, down: bool) -> void:
	if action == "":
		return
	if not down:
		held.erase(action)
		return
	if not held.has(action):
		pending[action] = true
	held[action] = true


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		held_keys.clear()
		held_pad.clear()
		pad_heading = -1
		if touch != null:
			touch.release()


## What a frame holds once the auto-attack setting is applied: attack held, as if the key were.
static func with_auto(f: InputFrame, on: bool) -> InputFrame:
	if on:
		f.held["attack"] = true
	return f


## Whether the segment starts again now: an ending has shown long enough and a person pressed attack, skill or
## dodge, or the demo bot has watched it a while.
static func asks_again(phase: String, ended_steps: int, pressed: Dictionary, is_bot: bool) -> bool:
	if phase == "fight":
		return false
	if is_bot:
		return ended_steps >= BOT_AGAIN_AFTER
	return ended_steps >= AGAIN_AFTER and AGAIN_KEYS.any(func(a): return pressed.has(a))


func _physics_process(_delta: float) -> void:
	touch.mode = "paused" if paused else "play"
	pad_heading = pad_steer(Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)), pad_heading)
	var f := InputFrame.new()
	f.held = held_keys.duplicate()
	f.held.merge(held_pad)
	f.held.merge(touch.held())
	f.stick = touch.steer() if touch.steer() >= 0 else pad_heading
	pending.merge(touch.take())
	f.pressed = pending
	pending = {}
	if paused: # held keys count again once it goes on
		return
	ended = ended + 1 if world.phase != "fight" else 0
	if asks_again(world.phase, ended, f.pressed, bot != null):
		_again()
		return
	world.step(bot.frame(world) if bot != null else with_auto(f, auto or touch.on))
	effects.step(world)
	position = effects.offset() # the field shakes; the HUD and the controls are on their own layer
	hud.show_world(world)
	queue_redraw()


## A new segment: the bot's next seed, the same seed again with --seed=N, else a fresh one.
func _again() -> void:
	if bot != null:
		seed_value += 1
	elif not seed_fixed:
		seed_value = fresh_seed(Time.get_ticks_usec(), int(Time.get_unix_time_from_system()))
	world = World.new(seed_value, build)
	effects = Effects.new()
	ended = 0


func _process(_delta: float) -> void:
	touch.frame()


func _draw() -> void:
	painter.draw(self, world)
	effects.draw(self)
	if paused:
		draw_rect(Rect2(Vector2.ZERO, Config.VIEW), PAUSED_DIM)
