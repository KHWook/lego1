## Walking and how it shows: each key walks its way at Config.PLAYER.speed, two keys go diagonally no faster,
## opposite keys cancel, the stick steers at full speed whichever way it points and wins over the keys, the field's
## edge stops the feet, facing stays when you stop. The painter shows each of the 8 ways in its own drawn view (the
## side and the diagonals flipped for the left; the diagonals are the real diag_down and diag_up pictures), steps
## the walk and the breath by each frame's own length, and shows each action's motion. The ground's props stand by the
## seed and the segment, clear of his start and of where the waves come in; words wrap between words only.
extends RefCounted

const World := preload("res://src/sim/world.gd")
const InputFrame := preload("res://src/sim/input_frame.gd")
const Config := preload("res://src/sim/config.gd")
const Painter := preload("res://src/art/painter.gd")
const Sprites := preload("res://src/art/sprites.gd")
const Hud := preload("res://src/hud.gd")
const Enemy := preload("res://src/sim/enemy.gd")
const Effects := preload("res://src/art/effects.gd")

const EPS := 0.001


## Every failure as a message; empty when all hold.
static func run() -> Array:
	var out := []
	out.append_array(_keys())
	out.append_array(_stick())
	out.append_array(_edge())
	out.append_array(_views())
	out.append_array(_timing())
	out.append_array(_motions())
	out.append_array(_a3())
	out.append_array(_a3_archer())
	out.append_array(_ground())
	out.append_array(_wrap())
	out.append_array(_hud_label())
	out.append_array(_bodies())
	out.append_array(_feet())
	out.append_array(_detail())
	return out


static func _frame(held: Array, stick := -1, pressed: Array = []) -> InputFrame:
	var f := InputFrame.new()
	for a in held:
		f.held[a] = true
	for a in pressed:
		f.pressed[a] = true
	f.stick = stick
	return f


## A world with nothing coming: walking alone.
static func _empty():
	var w = World.new()
	w.plan = [{ "at": INF, "pos": Vector2.ZERO }] # one never due: the segment does not end
	return w


## Where one step of this frame takes the swordsman from the start.
static func _moved(f: InputFrame) -> Vector2:
	var w = _empty()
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
		if m.distance_to(want) > EPS: # positions near the middle keep fewer decimals
			out.append("stick %d walked %s, not %s" % [d, m, want])
	if not _moved(_frame(["left"], 0)).is_equal_approx(Vector2.RIGHT * one):
		out.append("the stick pushed right with left held did not walk right: a pushed stick steers instead of the keys")
	return out


static func _edge() -> Array:
	var out := []
	var w = _empty()
	for i in 900:
		w.step(_frame(["up", "left"]))
	if not w.player.pos.is_equal_approx(Config.FIELD.position):
		out.append("fifteen seconds up and left ended at %s, not the field's corner %s" % [w.player.pos, Config.FIELD.position])
	w.step(_frame([]))
	if not w.player.face.is_equal_approx(Vector2(-1.0, -1.0).normalized()):
		out.append("stopping turned the swordsman to %s; he keeps facing the way he last walked" % w.player.face)
	return out


static func _views() -> Array:
	var out := []
	var cases := [
		[["right"], "side", false], [["down", "right"], "diag_down", false], [["down"], "down", false],
		[["down", "left"], "diag_down", true], [["left"], "side", true], [["up", "left"], "diag_up", true],
		[["up"], "up", false], [["up", "right"], "diag_up", false],
	]
	for c in cases:
		var w = _empty()
		w.step(_frame(c[0]))
		var f := Painter.body_frame(w.player, w.steps)
		if not f.name.begins_with("md_swordsman_%s_walk" % c[1]) or f.flipped != c[2]:
			out.append("walking %s shows %s (flipped %s), not the %s view walking (flipped %s)" % ["+".join(c[0]), f.name, f.flipped, c[1], c[2]])
		if not Sprites.frames().has(f.name):
			out.append("walking %s shows %s, which is not drawn" % ["+".join(c[0]), f.name])
	var seen := {}
	for d in Config.STICK_DIRECTIONS:
		seen[Painter.way(Vector2.from_angle(TAU * d / Config.STICK_DIRECTIONS))] = true
	if seen.size() != Painter.WAYS.size():
		out.append("the stick turned all the way round faced %d ways, not %d" % [seen.size(), Painter.WAYS.size()])
	return out


## Each frame lasts its own length: frame_at walks a motion's frames by their ticks.
static func _timing() -> Array:
	var out := []
	var t := [5, 9, 2]
	var want := { 0: 0, 4: 0, 5: 1, 13: 1, 14: 2, 15: 2, 16: 2, 99: 2 }
	for ticks in want:
		if Painter.frame_at(t, ticks, false) != want[ticks]:
			out.append("frame_at([5, 9, 2], %d) is frame %d, not %d" % [ticks, Painter.frame_at(t, ticks, false), want[ticks]])
	if Painter.frame_at(t, 16, true) != 0 or Painter.frame_at(t, 21, true) != 1:
		out.append("a looping motion did not start over after its last frame")
	if Painter.frame_at([6, 12, 4, 0], 500, false) != 3:
		out.append("a frame 0 long does not hold")
	var w = _empty()
	var lengths := []
	var last := ""
	var run := 0
	for i in 80:
		w.step(_frame(["right"]))
		var name: String = Painter.body_frame(w.player, w.steps).name
		if name != last and last != "":
			lengths.append(run)
			run = 0
		last = name
		run += 1
	for n in lengths:
		if n != Sprites.MD_TIMING.walk[0]:
			out.append("walking showed a frame for %d steps, not walk's %d (MD_TIMING): %s" % [n, Sprites.MD_TIMING.walk[0], lengths])
			break
	return out


## Each action shows its own motion, from its first frame.
static func _motions() -> Array:
	var out := []
	for c in [["attack", "attack"], ["skill", "dash"], ["dodge", "roll"]]:
		var w = _empty()
		w.step(_frame([], -1, [c[0]]))
		var f := Painter.body_frame(w.player, w.steps)
		if f.motion != c[1] or f.index != 0:
			out.append("pressing %s shows %s frame %d, not %s frame 0" % [c[0], f.motion, f.index, c[1]])
	var h = _empty()
	h.player.hurt(h.player.pos + Vector2.RIGHT)
	h.step(_frame([]))
	if Painter.body_frame(h.player, h.steps).motion != "hit":
		out.append("a hit swordsman does not show the hit motion")
	return out


## A3 checks itself (G4): frame lengths that disagree with Config are caught; the real ones are not.
static func _a3() -> Array:
	var md: Dictionary = Painter.TIMINGS.duplicate(true)
	var dok: Dictionary = Sprites.DOK_TIMING.duplicate(true)
	if not Painter.timing_problems(md, dok).is_empty():
		return ["A3 flagged the real frame lengths"]
	dok.attack[1] += 2
	if Painter.timing_problems(md, dok).filter(func(v): return v.contains("telegraph")).is_empty():
		return ["A3 missed a dokkaebi swing whose warning frames no longer last Config.DOKKAEBI.telegraph"]
	return []


## A3 also catches an archer whose release frame moved off its shot's fire step.
static func _a3_archer() -> Array:
	var t: Dictionary = Painter.TIMINGS.duplicate(true)
	t.ar.attack[0] += 1
	if Painter.timing_problems(t, Sprites.DOK_TIMING).filter(func(v): return v.contains("archer main")).is_empty():
		return ["A3 missed an archer attack whose frames no longer match its shot"]
	return []


## The ground's props (Painter.prop_spots): the same seed and segment put them in the same places, another segment
## somewhere else, and none stands where he starts or in the edge band the waves come in through.
static func _ground() -> Array:
	var out := []
	var a := Painter.prop_spots(1234)
	if a != Painter.prop_spots(1234):
		out.append("the props of one seed and segment stand in different places the second time")
	if a == Painter.prop_spots(1235):
		out.append("the props of two segments stand in the same places")
	if a.size() < Painter.PROPS - 2:
		out.append("only %d props found a place (of %d)" % [a.size(), Painter.PROPS])
	for salt in 40:
		for at in Painter.prop_spots(salt * 97):
			if at.distance_to(Config.PLAYER.start) < Painter.PROP_CLEAR - 1.0:
				out.append("a prop at %s is on his start" % at)
			if not Config.FIELD.grow(-Painter.PROP_BAND[0] + 1.0).has_point(at):
				out.append("a prop at %s is in the edge band the waves come in through" % at)
	var img := Painter.ground_image("sutgamagol", 0, 7, 2)
	if img.get_size() != Vector2i(Config.VIEW) or img.get_data() != Painter.ground_image("sutgamagol", 0, 7, 2).get_data():
		out.append("the same seed and segment do not paint the same ground")
	return out


## Hud.wrap_words: lines break at spaces only (a Korean word is never cut), every word is kept, and a line that fits is
## left alone.
static func _wrap() -> Array:
	var out := []
	var text := "보상의 질과 인연 2배 · 쓰러지면 1개만 남는다"
	var wrapped: String = Hud.wrap_words(text, Hud.SMALL, 120.0)
	if wrapped.replace("\n", " ") != text:
		out.append("wrapping changed the words: %s" % wrapped)
	if not wrapped.contains("\n"):
		out.append("a line wider than its width was not broken")
	for line in wrapped.split("\n"):
		if Hud.text_width(line, Hud.SMALL) > 120.0:
			out.append("a wrapped line is wider than its width: %s" % line)
	if Hud.wrap_words("가방 (6개)", Hud.SMALL, 400.0) != "가방 (6개)":
		out.append("a line that fits was broken")
	return out


## The HUD writes its words through the same breaking (a label with a width): the text it shows is the broken one.
static func _hud_label() -> Array:
	var hud = Hud.new()
	hud._label("보상의 질과 인연 2배 · 쓰러지면 1개만 남는다", Vector2.ZERO, Hud.SMALL, Hud.PAPER, 120.0, true)
	var shown: String = hud.labels[0].text if not hud.labels.is_empty() else ""
	hud.free()
	return [] if shown.contains("\n") and shown.replace("\n", " ") == "보상의 질과 인연 2배 · 쓰러지면 1개만 남는다" else ["the HUD's label does not show its words broken between words: '%s'" % shown]


## An enemy's radius follows the body it is drawn with (Config.BODY): BODY.share of half its width, the mean of its
## front and its side at rest, within BODY.slack px. So art that redraws one bigger or thinner fails here until its
## row's radius is set again. Those that grow by stage (그슨대, 어둑시니) and 이무기 (parts) have their own radii.
static func _bodies() -> Array:
	var out := []
	for k in Config.ENEMIES:
		var en: Dictionary = Config.ENEMIES[k]
		if not Painter.ENEMY_ART.has(en.art) or en.has("stages") or Painter.ENEMY_ART[en.art].get("float", false):
			continue
		var row: Dictionary = Painter.ENEMY_ART[en.art]
		var prefix: String = row.get("prefixes", [en.art]).back()
		var wide := 0.0
		for view in ["down", "side"]:
			wide += Sprites.image(Painter.BODY % [prefix, view, "idle", 0]).get_used_rect().size.x / 2.0
		var want: float = Config.BODY.share * wide / 2.0
		var have: float = Enemy.size_radius(en)
		if absf(have - want) > Config.BODY.slack:
			out.append("%s's radius is %.1f but its drawn body asks for %.1f (%.0f%% of half its width, front and side). Fix: set its radius in Config.ENEMIES, then ./verify --update-golden." % [k, have, want, Config.BODY.share * 100.0])
	return out


## A body stands where the world has it: the feet the painter draws it by are at the foot of its drawing (the lowest
## drawn row of its front view at rest, within FEET_SLACK px). So art that makes a body taller or moves it on its
## canvas (art-18.md) fails here until the painter's feet follow, not on the screen with its hooves under its ring.
const FEET_SLACK := 4.0

static func _feet() -> Array:
	var out := []
	var rows := {}
	for id in Config.CHARACTERS:
		rows[Config.CHARACTERS[id].art] = Painter.FEET
	for art in Painter.ENEMY_ART:
		var row: Dictionary = Painter.ENEMY_ART[art]
		if row.feet != null and not row.get("float", false):
			rows[row.get("prefixes", [art]).back()] = row.feet
	for prefix in rows:
		var foot: float = Sprites.image(Painter.BODY % [prefix, "down", "idle", 0]).get_used_rect().end.y - 1.0
		if absf(foot - rows[prefix].y) > FEET_SLACK:
			out.append("feet: %s is drawn down to row %.0f but the painter stands it at %.0f. Fix: set its feet in src/art/painter.gd (FEET for a character, ENEMY_ART for a yokai) to where its drawing stands." % [prefix, foot, rows[prefix].y])
	return out


## art-detail.md's parts are in use: every one is among the painter's names (A2: drawn), a metal chain shows as bolt
## links (with its spark) for about 8 ticks, and a 빠르게 blow leaves its marks where it landed.
static func _detail() -> Array:
	var out := []
	var names := Painter.names()
	for n in Painter.DETAIL_FX:
		if not names.has(n):
			out.append("detail: %s is not among the painter's names" % n)
	var w := World.new(1)
	var fx := Effects.new()
	w.events = [{ "kind": "chain", "from": Vector2(100, 100), "to": Vector2(160, 100) },
		{ "kind": "hit", "pos": Vector2(200, 200), "dir": Vector2.RIGHT, "what": "slash", "element": "fire", "form": "fast" }]
	fx.step(w)
	if fx.lines.size() != 1 or fx.marks.size() != 1:
		out.append("detail: a chain and a 빠르게 hit left %d bolts and %d marks" % [fx.lines.size(), fx.marks.size()])
	w.events = []
	for i in 9:
		fx.step(w)
	if not fx.lines.is_empty() or not fx.marks.is_empty():
		out.append("detail: the bolt or the marks outlasted their ticks")
	return out
