## Walking does what it says: each key walks its way at Config.PLAYER.speed, two keys go diagonally no faster,
## opposite keys cancel, the stick steers at full speed whichever way it points and wins over the keys, the field's
## edge stops the feet, facing stays when you stop, and attack, skill and dodge change nothing yet. The painter shows
## the view the facing calls for (the side flipped for left), steps while walking and breathes while standing. The bot
## walks its whole route inside the field, the same every time.
extends RefCounted

const World := preload("res://src/sim/world.gd")
const InputFrame := preload("res://src/sim/input_frame.gd")
const Config := preload("res://src/sim/config.gd")
const Painter := preload("res://src/art/painter.gd")
const Bot := preload("res://src/bot.gd")

const EPS := 0.001


## Every failure as a message; empty when all hold.
static func run() -> Array:
	var out := []
	out.append_array(_keys())
	out.append_array(_stick())
	out.append_array(_edge())
	out.append_array(_idle_actions())
	out.append_array(_views())
	out.append_array(_poses())
	out.append_array(_bot())
	return out


static func _frame(held: Array, stick := -1, pressed: Array = []) -> InputFrame:
	var f := InputFrame.new()
	for a in held:
		f.held[a] = true
	for a in pressed:
		f.pressed[a] = true
	f.stick = stick
	return f


## Where one step of this frame takes the swordsman from the start.
static func _moved(f: InputFrame) -> Vector2:
	var w = World.new()
	var from: Vector2 = w.player.pos
	w.step(f)
	return w.player.pos - from


static func _keys() -> Array:
	var out := []
	var one: float = Config.PLAYER.speed * Config.STEP
	var ways := { "right": Vector2.RIGHT, "left": Vector2.LEFT, "up": Vector2.UP, "down": Vector2.DOWN }
	for key in ways:
		var m := _moved(_frame([key]))
		if not m.is_equal_approx(ways[key] * one):
			out.append("%s walked %s in a step, not %s" % [key, m, ways[key] * one])
	var diag := _moved(_frame(["down", "right"]))
	if absf(diag.length() - one) > EPS or absf(diag.x - diag.y) > EPS:
		out.append("down+right walked %s, not %.3f px down and right at once" % [diag, one])
	if _moved(_frame(["left", "right"])) != Vector2.ZERO:
		out.append("left and right together walked; they must cancel")
	if _moved(_frame([])) != Vector2.ZERO:
		out.append("nothing held, yet the swordsman moved")
	return out


static func _stick() -> Array:
	var out := []
	var one: float = Config.PLAYER.speed * Config.STEP
	for d in [0, 5, 16, 33, 48, Config.STICK_DIRECTIONS - 1]:
		var m := _moved(_frame([], d))
		var want := Vector2.from_angle(TAU * d / Config.STICK_DIRECTIONS) * one
		if not m.is_equal_approx(want):
			out.append("stick %d walked %s, not %s" % [d, m, want])
	if not _moved(_frame(["left"], 0)).is_equal_approx(Vector2.RIGHT * one):
		out.append("the stick pushed right with left held did not walk right: a pushed stick steers instead of the keys")
	return out


static func _edge() -> Array:
	var out := []
	var w = World.new()
	for i in 600:
		w.step(_frame(["up", "left"]))
	if not w.player.pos.is_equal_approx(Config.FIELD.position):
		out.append("ten seconds up and left ended at %s, not the field's corner %s" % [w.player.pos, Config.FIELD.position])
	for i in 600:
		w.step(_frame(["down", "right"]))
	if not w.player.pos.is_equal_approx(Config.FIELD.end):
		out.append("ten seconds down and right ended at %s, not the field's corner %s" % [w.player.pos, Config.FIELD.end])
	var walked: float = w.player.walked
	w.step(_frame(["down"]))
	if absf(w.player.walked - walked) > EPS:
		out.append("pushing into the edge counted %.2f px walked; only ground covered counts" % (w.player.walked - walked))
	return out


static func _idle_actions() -> Array:
	var out := []
	var a = World.new()
	var b = World.new()
	for i in 30:
		a.step(_frame(["right"]))
		b.step(_frame(["right"], -1, ["attack", "skill", "dodge", "pause"]))
	if a.player.pos != b.player.pos or a.player.face != b.player.face:
		out.append("attack, skill, dodge or pause changed the walk; in stage 0 they reach the world and do nothing")
	a.step(_frame([]))
	if a.player.face != Vector2.RIGHT:
		out.append("stopping turned the swordsman to %s; he keeps facing the way he last walked" % a.player.face)
	return out


static func _views() -> Array:
	var out := []
	var w = World.new()
	var want := { "down": ["md_swordsman_down", false], "up": ["md_swordsman_up", false],
		"right": ["md_swordsman_side", false], "left": ["md_swordsman_side", true] }
	for key in want:
		w.step(_frame([key]))
		var f := Painter.body_frame(w.player, w.steps)
		if not f[0].begins_with(want[key][0]) or f[1] != want[key][1]:
			out.append("walking %s shows %s (flipped %s), not %s (flipped %s)" % [key, f[0], f[1], want[key][0], want[key][1]])
	w.step(_frame(["down", "left"]))
	if not Painter.body_frame(w.player, w.steps)[0].begins_with("md_swordsman_down"):
		out.append("walking down and left shows %s; a diagonal shows the front or the back" % Painter.body_frame(w.player, w.steps)[0])
	return out


static func _poses() -> Array:
	var out := []
	var w = World.new()
	var seen := {}
	for i in 120:
		w.step(_frame(["right"]))
		seen[Painter.body_frame(w.player, w.steps)[0]] = true
	for pose in Painter.WALK:
		if not seen.has("md_swordsman_side_" + pose):
			out.append("two seconds of walking right never showed md_swordsman_side_%s" % pose)
	seen = {}
	for i in 120:
		w.step(_frame([]))
		seen[Painter.body_frame(w.player, w.steps)[0]] = true
	for pose in Painter.IDLE:
		if not seen.has("md_swordsman_side_" + pose):
			out.append("two seconds of standing never showed md_swordsman_side_%s" % pose)
	for name in seen:
		if name.contains("walk"):
			out.append("standing showed %s" % name)
	return out


static func _bot() -> Array:
	var out := []
	var runs := []
	for r in 2:
		var w = World.new()
		var bot = Bot.new()
		var reached := {}
		var path := []
		for i in 60 * 60:
			w.step(bot.frame(w))
			reached[bot.next] = true
			if not Config.FIELD.grow(EPS).has_point(w.player.pos):
				out.append("the bot walked off the field to %s" % w.player.pos)
				return out
			if i % 60 == 0:
				path.append(w.player.pos)
		if reached.size() < Bot.ROUTE.size():
			out.append("in a minute the bot set out for %d of its %d points; it must walk its whole route" % [reached.size(), Bot.ROUTE.size()])
		runs.append(path)
	if runs[0] != runs[1]:
		out.append("two bot runs on the same seed walked different paths")
	return out
