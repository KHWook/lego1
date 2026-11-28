## The controls give the actions docs/CONCEPT.md's 조작 table names: the touch stick's directions (all of
## Config.STICK_DIRECTIONS), its dead zone and the way it holds a direction against a trembling thumb, the ring
## following the thumb, the three buttons, each tap pressed once (D6), nothing steered while paused, a key press hiding
## it all; the keys and the pad's buttons and left stick; and the scaling rule for common screens (src/screen.gd).
extends RefCounted

const Touch := preload("res://src/touch.gd")
const Config := preload("res://src/sim/config.gd")
const Main := preload("res://src/main.gd")
const Screen := preload("res://src/screen.gd")

const AT := Vector2(200.0, 360.0) # where the left thumb lands


## Every failure as a message; empty when all hold.
static func run() -> Array:
	var out := []
	out.append_array(_stick())
	out.append_array(_buttons())
	out.append_array(_paused())
	out.append_array(_keys())
	out.append_array(_pad())
	out.append_array(_scaling())
	out.append_array(_again())
	return out


static func _touch(index: int, pos: Vector2, down: bool) -> InputEventScreenTouch:
	var t := InputEventScreenTouch.new()
	t.index = index
	t.position = pos
	t.pressed = down
	return t


static func _drag(index: int, pos: Vector2) -> InputEventScreenDrag:
	var d := InputEventScreenDrag.new()
	d.index = index
	d.position = pos
	return d


static func _stick() -> Array:
	var out := []
	var n: int = Config.STICK_DIRECTIONS
	var seen := {}
	for i in n * 4:
		var d := Touch.direction(Vector2.from_angle(TAU * i / (n * 4)) * 20.0)
		seen[d] = true
	if seen.size() != n or seen.has(-1):
		out.append("turning the stick all the way round gave %d directions, not %d" % [seen.size(), n])
	if Touch.direction(Vector2(Touch.DEAD - 1.0, 0.0)) != -1:
		out.append("a thumb inside the dead zone steered")
	if Touch.direction(Vector2(Touch.DEAD_STOP + 0.5, 0.0), 0) != 0:
		out.append("a walking thumb drawn back past DEAD_STOP but not inside it stopped")
	var step := TAU / n
	if Touch.direction(Vector2.from_angle(step * 0.6) * 20.0, 0) != 0:
		out.append("a thumb turned less than TURN_HOLD steps changed direction")
	var t = Touch.new()
	t.on = true
	t.handle(_touch(0, AT, true))
	if t.steer() != -1:
		out.append("a thumb that just landed steers")
	t.handle(_drag(0, AT + Vector2(0.0, 30.0)))
	if t.steer() != n / 4:
		out.append("a thumb dragged down steers %d, not %d (down)" % [t.steer(), n / 4])
	t.handle(_drag(0, AT + Vector2(0.0, 200.0)))
	if t.stick_from.distance_to(t.stick_at) > Touch.REACH + 0.01:
		out.append("the ring stayed behind a thumb dragged far: it must follow within REACH")
	t.handle(_touch(0, AT + Vector2(0.0, 200.0), false))
	if t.steer() != -1:
		out.append("the stick still steers after the thumb lifted")
	t.free()
	return out


static func _buttons() -> Array:
	var out := []
	var t = Touch.new()
	t.on = true
	for b in [["attack", Touch.ATTACK], ["skill", Touch.SKILL], ["dodge", Touch.DODGE]]:
		t.handle(_touch(1, b[1], true))
		if not t.held().has(b[0]):
			out.append("a thumb on the %s button does not hold %s" % [b[0], b[0]])
		var first: Dictionary = t.take()
		if not first.has(b[0]) or t.take().has(b[0]):
			out.append("the %s button was not pressed exactly once (D6)" % b[0])
		t.handle(_touch(1, b[1], false))
		if t.held().has(b[0]):
			out.append("%s is still held after the thumb lifted" % b[0])
	t.handle(_touch(0, AT, true))
	t.handle(_drag(0, AT + Vector2(30.0, 0.0)))
	t.handle(_touch(1, Touch.ATTACK, true))
	if t.steer() != 0 or not t.held().has("attack"):
		out.append("steering and attacking at once with two thumbs did not give both")
	var k := InputEventKey.new()
	k.keycode = KEY_W
	k.pressed = true
	t.handle(k)
	if t.on or t.steer() != -1 or not t.held().is_empty():
		out.append("a key press left the touch controls on or holding")
	t.free()
	return out


static func _paused() -> Array:
	var out := []
	var t = Touch.new()
	t.on = true
	var asked := [0]
	t.pause_pressed.connect(func(): asked[0] += 1)
	t.handle(_touch(0, Touch.PAUSE, true))
	if asked[0] != 1:
		out.append("the pause button did not ask for the pause")
	t.mode = "paused"
	t.frame()
	t.handle(_touch(1, AT, true))
	t.handle(_drag(1, AT + Vector2(30.0, 0.0)))
	if t.steer() != -1:
		out.append("the stick steers while paused")
	if asked[0] != 2:
		out.append("a tap while paused did not ask to go on")
	t.free()
	return out


static func _keys() -> Array:
	var out := []
	var want := { KEY_W: "up", KEY_UP: "up", KEY_A: "left", KEY_LEFT: "left", KEY_S: "down", KEY_DOWN: "down",
		KEY_D: "right", KEY_RIGHT: "right", KEY_J: "attack", KEY_K: "skill", KEY_SPACE: "dodge" }
	for key in want:
		if Main.key_action(key) != want[key]:
			out.append("%s gives \"%s\", not \"%s\" (docs/CONCEPT.md, 조작)" % [OS.get_keycode_string(key), Main.key_action(key), want[key]])
	if not Main.PAUSE_KEYS.has(KEY_ESCAPE):
		out.append("Esc does not pause")
	for action in Main.KEYS.values() + Main.PAD.values():
		if not Config.ACTIONS.has(action):
			out.append("a key or button gives \"%s\", which is not in Config.ACTIONS" % action)
	return out


static func _pad() -> Array:
	var out := []
	var want := { JOY_BUTTON_X: "attack", JOY_BUTTON_Y: "skill", JOY_BUTTON_A: "dodge" }
	for b in want:
		if Main.pad_action(b) != want[b]:
			out.append("pad button %d gives \"%s\", not \"%s\"" % [b, Main.pad_action(b), want[b]])
	if Main.PAD_PAUSE != JOY_BUTTON_START:
		out.append("the pad's Start does not pause")
	if Main.pad_steer(Vector2(0.1, 0.1), -1) != -1:
		out.append("a pad stick resting near the middle steers")
	if Main.pad_steer(Vector2(-1.0, 0.0), -1) != Config.STICK_DIRECTIONS / 2:
		out.append("the pad stick pushed left steers %d, not %d" % [Main.pad_steer(Vector2(-1.0, 0.0), -1), Config.STICK_DIRECTIONS / 2])
	return out


static func _scaling() -> Array:
	var out := []
	var I := Window.CONTENT_SCALE_STRETCH_INTEGER
	var F := Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	# window, sharp, the stretch, the scale
	var cases := [
		[Vector2(1920, 1080), false, I, 2.0], [Vector2(2560, 1440), false, I, 2.0], [Vector2(3840, 2160), false, I, 4.0],
		[Vector2(2400, 1080), false, I, 2.0], # a phone held sideways, 1080 high: the sides are bands
		[Vector2(1366, 768), false, F, 768.0 / 540.0], [Vector2(1600, 900), false, F, 900.0 / 540.0],
		[Vector2(1366, 768), true, I, 1.0], [Vector2(1600, 900), true, I, 1.0],
		[Vector2(800, 450), true, F, 800.0 / 960.0], # smaller than the field: sharp cannot keep it whole
	]
	for c in cases:
		var got := Screen.stretch_for(c[0], c[1])
		var scale := Screen.scale_for(c[0], c[1])
		if got != c[2] or not is_equal_approx(scale, c[3]):
			out.append("a %dx%d window%s scales %s x%.2f, not %s x%.2f" % [c[0].x, c[0].y, " (sharp)" if c[1] else "",
				"whole" if got == I else "by a fraction", scale, "whole" if c[2] == I else "by a fraction", c[3]])
	return out


## Auto-attack holds attack; an ending starts again on a press only after it has shown a while (the bot by itself).
static func _again() -> Array:
	var out := []
	var InputFrame := preload("res://src/sim/input_frame.gd")
	if not Main.with_auto(InputFrame.new(), true).is_held("attack") or Main.with_auto(InputFrame.new(), false).is_held("attack"):
		out.append("auto-attack does not hold attack when on, or does when off")
	if Main.asks_again("fight", 999, { "attack": true }, false):
		out.append("a press started the segment again mid-fight")
	if Main.asks_again("dead", Main.AGAIN_AFTER - 1, { "attack": true }, false):
		out.append("a press started again before the ending had shown %d steps" % Main.AGAIN_AFTER)
	if not Main.asks_again("clear", Main.AGAIN_AFTER, { "dodge": true }, false):
		out.append("dodge after the ending had shown did not start again")
	if Main.asks_again("dead", 999, { "left": true }, false):
		out.append("walking started the segment again")
	if not Main.asks_again("dead", Main.BOT_AGAIN_AFTER, {}, true):
		out.append("the demo bot did not start again by itself")
	return out
