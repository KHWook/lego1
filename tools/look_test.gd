## 화면 분위기 판 (docs/sessions/look-pass.md): the field's light is what its tables say, and the world does not know
## it is lit. Each place has its own colour, darker with depth and never so dark that the ground is lost; what burns
## or glows gives a light where it is, and what does not gives none; a crowd of lights keeps the heaviest.
## That the warnings and the HUD take no light is main.gd's node tree, seen on the screen (docs/shots/look_*.png).
extends RefCounted

const World := preload("res://src/sim/world.gd")
const Config := preload("res://src/sim/config.gd")
const Build := preload("res://src/sim/build.gd")
const Bot := preload("res://src/bot.gd")
const Light := preload("res://src/art/light.gd")
const Painter := preload("res://src/art/painter.gd")
const Effects := preload("res://src/art/effects.gd")
const Enemy := preload("res://src/sim/enemy.gd")
const Weather := preload("res://src/art/weather.gd")
const Decor := preload("res://src/art/decor.gd")
const Field := preload("res://src/sim/field.gd")
const Hud := preload("res://src/hud.gd")
const Menu := preload("res://src/menu.gd")

const NEVER := { "at": INF, "pos": Vector2.ZERO }
const DARKEST := 0.4 # no place's colour is darker than this on any channel: the ground still reads


static func scenes() -> Array:
	return [_ambient, _table, _props, _yokai, _fire, _hero, _crowd, _air, _clouds, _furnace, _decor, _decor_show, _intro, _faces, _unseen]


static func run() -> Array:
	var out := []
	for s in scenes():
		out.append_array(s.call())
	return out


static func _scene(kind := "", e_at := Vector2.ZERO, place := "sutgamagol") -> World:
	var w := World.new(1, Build.basic(), true, { "place": place })
	w.plan = [NEVER.duplicate()]
	w.boss_due = false
	w.enemies = []
	w.props = []
	if kind != "":
		w._come(kind, w.player.pos + e_at, 1.0)
	return w


## An object of this kind put on the field, ready.
static func _object(w: World, kind: String, at: Vector2):
	var o := Enemy.new(at, 1000 + w.props.size(), kind)
	o.state = "ready"
	w.props.append(o)
	return o


## The sources near a place (within px of it).
static func _near(all: Array, at: Vector2, px := 80.0) -> Array:
	return all.filter(func(s): return s.pos.distance_to(at) <= px)


## Every place has its colour; the four differ; deeper is darker; none loses the ground.
static func _ambient() -> Array:
	var out := []
	var seen := {}
	for place in Config.PLACES:
		if not Light.AMBIENT.has(place):
			out.append("ambient: %s has no colour" % place)
			continue
		seen[Light.AMBIENT[place]] = true
		var last := 2.0
		for depth in Light.DEPTH.size():
			var c: Color = Light.ambient_of(place, depth)
			if c.get_luminance() >= last:
				out.append("ambient: %s is not darker at depth %d" % [place, depth])
			last = c.get_luminance()
			if minf(c.r, minf(c.g, c.b)) < DARKEST:
				out.append("ambient: %s at depth %d is %s, darker than %.1f" % [place, depth, c, DARKEST])
	if seen.size() != Config.PLACES.size():
		out.append("ambient: two places share a colour")
	var warm: Color = Light.AMBIENT.sutgamagol
	var cold: Color = Light.AMBIENT.mulangae
	if warm.r <= warm.b or cold.b <= cold.r:
		out.append("ambient: 숯가마골 is not red or 물안개 나루 is not blue")
	return out


## Every row of the table is whole, and names something the game has.
static func _table() -> Array:
	var out := []
	var own := ["hero", "skill", "burning", "coal", "burn", "trail", "molten", "fire_trail", "spill", "burst"]
	var arts := {}
	for k in Config.ENEMIES:
		arts[Config.ENEMIES[k].art] = true
	for key in Light.GLOWS:
		var g: Dictionary = Light.GLOWS[key]
		if not (g.has("radius") or g.has("by")) or not g.has("energy") or not g.has("lift") or not g.has("flicker"):
			out.append("table: %s lacks a number" % key)
		if not g.has("colour"):
			out.append("table: %s has no colour" % key)
		var thing: String = key.split("/")[0]
		var painted: bool = Config.PLACES.values().any(func(pl): return pl.props.has(key))
		if not own.has(key) and not arts.has(thing) and not Config.OBJECTS.has(thing) and not painted:
			out.append("table: %s is neither a yokai's art, an object, nor a prop of a place" % key)
	return out


## A 숯가마 glows, more while it is about to burst and less once it has; a 돌장승 only while it is lit; a 장독 never.
static func _props() -> Array:
	var out := []
	var w := _scene()
	var at: Vector2 = w.player.pos + Vector2(300, 0)
	var kiln = _object(w, "kiln", at)
	var strengths := {}
	for state in ["ready", "warn", "cool"]:
		kiln.state = state
		var got := _near(Light.sources(w), at)
		if got.size() != 1:
			out.append("props: a 숯가마 (%s) gives %d lights" % [state, got.size()])
		else:
			strengths[state] = got[0].energy * got[0].radius
	if strengths.size() == 3 and not (strengths.warn > strengths.ready and strengths.ready > strengths.cool):
		out.append("props: the 숯가마 is not brightest about to burst and dimmest cooled: %s" % strengths)
	w.props = []
	var lamp = _object(w, "lamp", at)
	if not _near(Light.sources(w), at).is_empty():
		out.append("props: an unlit 돌장승 gives light")
	lamp.state = "lit"
	if _near(Light.sources(w), at).size() != 1:
		out.append("props: a lit 돌장승 gives no light")
	w.props = []
	_object(w, "jar", at)
	if not _near(Light.sources(w), at).is_empty():
		out.append("props: a 장독 gives light")
	return out


## 화마 and a 도깨비불 light the ground where they stand, 화마 much wider; a 도깨비 gives none until it burns; one
## under the water gives none.
static func _yokai() -> Array:
	var out := []
	var w := _scene("hwama", Vector2(250, 0))
	var bul = w._come("bul", w.player.pos + Vector2(-250, 0), 1.0)
	var dok = w._come("dokkaebi", w.player.pos + Vector2(0, 200), 1.0)
	var all := Light.sources(w)
	var big := _near(all, w.enemies[0].pos, 100.0)
	var small := _near(all, bul.pos)
	if big.size() != 1 or small.size() != 1:
		return ["yokai: 화마 gives %d lights and a 도깨비불 %d" % [big.size(), small.size()]]
	if big[0].radius < small[0].radius * 2.0:
		out.append("yokai: 화마's light (%.0f) is not much wider than a 도깨비불's (%.0f)" % [big[0].radius, small[0].radius])
	if not _near(all, dok.pos).is_empty():
		out.append("yokai: a 도깨비 that is not burning gives light")
	dok.burn_left = 60
	dok.burn_stacks = 1
	if dok.burning() and _near(Light.sources(w), dok.pos).size() != 1:
		out.append("yokai: a burning 도깨비 gives no light")
	w.enemies[0].hidden = true
	if not _near(Light.sources(w), w.enemies[0].pos, 100.0).is_empty():
		out.append("yokai: a hidden one gives light")
	return out


## Fire on the ground gives light: a burning patch by its size, a line of fire along its length, 들불 fading out.
static func _fire() -> Array:
	var out := []
	var w := _scene()
	var at: Vector2 = w.player.pos + Vector2(300, 0)
	w.hazards = [{ "shape": "circle", "pos": at, "radius": 30.0, "left": 60, "what": "burn" }]
	var burn := _near(Light.sources(w), at)
	if burn.size() != 1 or absf(burn[0].radius - 30.0 * Light.GLOWS.burn.by) > 0.01:
		out.append("fire: a burning patch of 30 does not give one light of %.0f" % (30.0 * Light.GLOWS.burn.by))
	w.hazards = [{ "shape": "line", "pos": at, "dir": Vector2.DOWN, "length": 180.0, "width": 20.0, "left": 60, "what": "trail" }]
	var line := Light.sources(w).filter(func(s): return absf(s.pos.x - at.x) < 1.0)
	if line.size() != Light.ALONG:
		out.append("fire: a line of fire gives %d lights, not %d along it" % [line.size(), Light.ALONG])
	w.hazards = [{ "shape": "ring", "pos": at, "radius": 140.0, "inner": 0.8, "left": 60, "what": "coil" }]
	if not _near(Light.sources(w), at, 200.0).is_empty():
		out.append("fire: 이무기's ring of water gives light")
	w.hazards = []
	var strong := 0.0
	for left in [120, 10]:
		w.zones = [{ "pos": at, "shape": "circle", "radius": 28.0, "left": left, "what": "fire_trail" }]
		var got := _near(Light.sources(w), at)
		if got.size() != 1:
			return out + ["fire: 들불 gives %d lights" % got.size()]
		if left == 120:
			strong = got[0].energy
		elif got[0].energy >= strong:
			out.append("fire: 들불 burning out is as bright as when it began")
	return out


## He carries a faint light, brighter for a moment as a skill starts; a burst the screen shows gives its own colour.
static func _hero() -> Array:
	var out := []
	var w := _scene()
	var plain := _near(Light.sources(w), w.player.pos)
	if plain.size() != 1:
		return ["hero: he gives %d lights standing" % plain.size()]
	w.player.action = "skill"
	w.player.act_t = 0
	var flash := _near(Light.sources(w), w.player.pos)
	if flash.size() != 2:
		out.append("hero: a skill starting gives no flash")
	w.player.act_t = Light.FLASH
	if _near(Light.sources(w), w.player.pos).size() != 1:
		out.append("hero: the flash outlasts its %d steps" % Light.FLASH)
	w.player.action = ""
	var fx := Effects.new()
	var at: Vector2 = w.player.pos + Vector2(300, 0)
	fx.rings = [{ "pos": at, "radius": 30.0, "left": Effects.RING_LIFE, "color": Color(0.2, 0.9, 0.3) }]
	var burst := _near(Light.sources(w, null, fx), at)
	if burst.size() != 1 or burst[0].colour != Color(0.2, 0.9, 0.3):
		out.append("hero: a burst does not give a light of its own colour")
	fx.rings = [{ "pos": at, "radius": 52.0, "left": Effects.RING_LIFE, "color": null }] # a burst of no spirit: Effects gives it no colour and draws it pale
	var pale := _near(Light.sources(w, null, fx), at)
	if pale.size() != 1 or pale[0].colour != Light.GLOWS.burst.get("colour"):
		out.append("hero: a burst of no spirit gives %d lights, not one of the table's pale colour" % pale.size())
	return out


## More lights than the renderer takes: the heaviest LIGHTS_MOST get a light, 화마's among them, in the same order
## every time.
static func _crowd() -> Array:
	var out := []
	var w := _scene("hwama", Vector2(250, 0))
	for i in 30:
		w._come("bul", w.player.pos + Vector2(-300 + i * 12, 150), 1.0)
	var all := Light.sources(w)
	var lit := Light.heaviest(all)
	if all.size() < 32 or lit.size() != Light.LIGHTS_MOST:
		return ["crowd: %d sources gave %d lights, not %d" % [all.size(), lit.size(), Light.LIGHTS_MOST]]
	if Light.LIGHTS_MOST > 15:
		out.append("crowd: the renderer lights one canvas item with 15 lights at most")
	if not lit.any(func(s): return s.radius == Light.GLOWS.hwama.radius):
		out.append("crowd: 화마's light was crowded out by small ones")
	if Light.heaviest(Light.sources(w)).map(func(s): return s.pos) != lit.map(func(s): return s.pos):
		out.append("crowd: the same crowd lit different lights the second time")
	return out


## Every place has its own air, as many drops and flecks as its table says, all on the screen (and its margin); the
## same step shows the same air; rain falls and ends in a ripple where it lands; ash sinks and sparks rise; between
## two steps nothing jumps (but the few that have just begun again somewhere else).
static func _air() -> Array:
	var out := []
	var seen := {}
	for place in Config.PLACES:
		var rows: Array = Weather.AIR.get(place, [])
		if rows.is_empty():
			out.append("air: %s has nothing in its air" % place)
			continue
		seen[rows.map(func(r): return [r.kind, r.colour])] = true
		var want := 0
		for r in rows:
			want += r.n
		var now := Weather.air(place, 1000.0)
		if now.size() != want:
			out.append("air: %s shows %d things, its table says %d" % [place, now.size(), want])
		if Weather.air(place, 1000.0).map(func(f): return f.pos) != now.map(func(f): return f.pos):
			out.append("air: %s is not the same air at the same step" % place)
		var reach: float = Weather.MARGIN + 220.0 # a drop begins above the screen by its fall
		for f in now:
			if not Rect2(Vector2.ZERO, Config.VIEW).grow(reach).has_point(f.pos):
				out.append("air: %s has something at %s, far off the screen" % [place, f.pos])
				break
		var next := Weather.air(place, 1001.0)
		var jumped := 0
		for i in now.size():
			if now[i].pos.distance_to(next[i].pos) > 12.0:
				jumped += 1
		if jumped > now.size() / 8:
			out.append("air: %d of %s's %d things jumped in one step" % [jumped, place, now.size()])
	if seen.size() != Config.PLACES.size():
		out.append("air: two places share their air")
	var rain: Dictionary = Weather.AIR.mulangae[0]
	var falling := 0
	var ripples := 0
	var a := Weather.air("mulangae", 500.0)
	var b := Weather.air("mulangae", 501.0)
	for i in a.size():
		if a[i].ripple > 0.0:
			ripples += 1
			if b[i].ripple > 0.0 and b[i].pos != a[i].pos:
				out.append("air: a ripple moved")
		elif b[i].ripple == 0.0 and b[i].pos.distance_to(a[i].pos) < 20.0:
			falling += 1
			if (b[i].pos - a[i].pos).distance_to(rain.vel) > 0.01:
				out.append("air: a raindrop fell %s in a step, not %s" % [b[i].pos - a[i].pos, rain.vel])
				break
	if falling == 0 or ripples == 0:
		out.append("air: 물안개 나루's rain shows %d falling and %d ripples" % [falling, ripples])
	for pair in [["sutgamagol", 0, 1.0], ["sutgamagol", 1, -1.0], ["soebu", 0, -1.0]]: # ash sinks; sparks rise
		if signf(Weather.AIR[pair[0]][pair[1]].vel.y) != pair[2]:
			out.append("air: %s's row %d goes the wrong way" % [pair[0], pair[1]])
	return out


## Cloud shadows pass over the open places and none under 저승 어귀's sky or 물안개 나루's mist; they drift slowly,
## stay faint, and one that has left comes in again from the other side, not across the middle of the screen.
static func _clouds() -> Array:
	var out := []
	if not Weather.clouds("jeo", 100.0).is_empty() or not Weather.clouds("mulangae", 100.0).is_empty():
		out.append("clouds: there are cloud shadows where there is no open sky")
	for place in Weather.CLOUDS:
		var row: Dictionary = Weather.CLOUDS[place]
		if row.dark > 0.3:
			out.append("clouds: %s's shadows are darker than 0.3" % place)
		for t in range(0, 40000, 157):
			var a := Weather.clouds(place, float(t))
			var b := Weather.clouds(place, float(t + 1))
			for i in a.size():
				var jump: float = a[i].pos.distance_to(b[i].pos)
				var on_screen: bool = Rect2(Vector2.ZERO, Config.VIEW).grow(a[i].size * 0.4).has_point(a[i].pos) and Rect2(Vector2.ZERO, Config.VIEW).grow(a[i].size * 0.4).has_point(b[i].pos)
				if jump > 1.0 and on_screen:
					return out + ["clouds: %s's shadow %d jumped %.0f px on the screen at step %d" % [place, i, jump, t]]
	return out


## 쇠부리터's small furnaces, painted into the ground, glow where they are painted; 숯가마골's woodpiles do not.
static func _furnace() -> Array:
	var out := []
	var w := _scene("", Vector2.ZERO, "soebu")
	var stood: Array = Painter.ground_props("soebu", w.seed_value, w.segment).filter(func(st): return st.name == "sbr_furnace")
	if stood.is_empty():
		return ["furnace: 쇠부리터's first ground has no furnace painted"]
	var all := Light.sources(w)
	for st in stood:
		if _near(all, st.pos, 4.0).size() != 1:
			out.append("furnace: the furnace painted at %s gives %d lights" % [st.pos, _near(all, st.pos, 4.0).size()])
	var plain := _scene()
	for st in Painter.ground_props("sutgamagol", plain.seed_value, plain.segment):
		if not _near(Light.sources(plain), st.pos, 4.0).is_empty():
			out.append("furnace: %s at %s gives light" % [st.name, st.pos])
	return out


## The decorations of a segment: the same every time for the same seed and segment and others for another; many
## round the rim and few in the middle, and those in the middle are the low ones; none on an object, a prop, the
## boss's ground or where he starts; every name is one its place's table has; every place has its own.
static func _decor() -> Array:
	var out := []
	for place in Config.PLACES:
		if not Decor.KINDS.has(place):
			out.append("decor: %s has no decorations" % place)
			continue
		var row: Dictionary = Decor.KINDS[place]
		var key := 100 if place == "jeo" else 0
		var laid := Decor.laid(place, 7, key + 4, true)
		if laid != Decor.laid(place, 7, key + 4, true):
			out.append("decor: %s's are not the same the second time" % place)
		if laid.map(func(d): return d.pos) == Decor.laid(place, 7, key + 2).map(func(d): return d.pos):
			out.append("decor: two of %s's segments have the same decorations" % place)
		var middle: Rect2 = Config.FIELD.grow(-Decor.MIDDLE_IN)
		var inside := laid.filter(func(d): return middle.grow(-20.0).has_point(d.pos))
		var rim := laid.filter(func(d): return not middle.has_point(d.pos))
		if rim.size() < 80 or inside.size() > rim.size() / 4:
			out.append("decor: %s has %d round the rim and %d in the middle" % [place, rim.size(), inside.size()])
		var taken := []
		for o in Field.layout(place, 7, key + 4) + Field.arena(place, 7 + key):
			taken.append(o.pos)
		for st in Painter.ground_props(place, 7, key + 4):
			taken.append(st.pos)
		for d in laid:
			var what: String = d.name.trim_prefix(row.prefix)
			if not d.name.begins_with(row.prefix) or not row[d.where].has(what):
				out.append("decor: %s is not in %s's table under %s" % [d.name, place, d.where])
				break
			if d.where == Decor.LOW and not row[Decor.LOW].has(what):
				out.append("decor: %s lies in the middle and is not a low thing" % d.name)
			if d.pos.distance_to(Config.PLAYER.start) < Decor.START_CLEAR:
				out.append("decor: %s stands where he starts" % d.name)
			for t in taken:
				if d.pos.distance_to(t) < Decor.CLEAR:
					out.append("decor: %s at %s stands on what is at %s" % [d.name, d.pos, t])
		for d in inside:
			if d.where != Decor.LOW and d.where != Decor.NEAR:
				out.append("decor: %s (%s) stands in the middle of the fight" % [d.name, d.where])
				break
	return out


## How a decoration shows: its feet are at the middle of its drawing a little above the bottom; one art has not
## drawn shows as itself (the painter draws a mound); a tall one hides a body standing behind it inside its
## drawing, and not one in front of it, beside it, or behind a low one; the names are for the painter's list.
static func _decor_show() -> Array:
	var out := []
	if Decor.feet(Vector2(40, 30)) != Vector2(20, 30 - Decor.FOOT):
		out.append("decor: the feet of a 40x30 drawing are at %s" % Decor.feet(Vector2(40, 30)))
	var d := { "name": "deco_none_here0", "pos": Vector2(300, 300), "where": Decor.EDGE }
	if Decor.drawn(d.name) or Decor.frame(d, 40) != d.name:
		out.append("decor: one that is not drawn shows as %s" % Decor.frame(d, 40))
	var tall := Vector2(40, 56)
	if not Decor.hides(d.pos, tall, d.pos + Vector2(6, -20)):
		out.append("decor: a body behind a tall one is not hidden by it")
	if Decor.hides(d.pos, tall, d.pos + Vector2(6, 10)) or Decor.hides(d.pos, tall, d.pos + Vector2(40, -20)) or Decor.hides(d.pos, Vector2(40, 20), d.pos + Vector2(6, -10)):
		out.append("decor: a body in front of, beside, or behind a low one counts as hidden")
	var names := Decor.names()
	if names.size() < 60 or names.any(func(n): return not n.begins_with("deco_")):
		out.append("decor: the table names %d drawings" % names.size())
	for n in names:
		if Decor.drawn(n) and not Painter.names().has(n):
			out.append("decor: %s is drawn and not among the painter's names" % n)
			break
	return out


## A boss's coming is shown once: the first time it stands on the field and not again, never for a yokai that is not
## a boss or for a boss that has fallen; it lasts INTRO steps, a press ends it early but not in its first moments,
## and the world is the same before and after (it is not stepped: main.gd only waits).
static func _intro() -> Array:
	var out := []
	var w := _scene("dokkaebi", Vector2(200, 0))
	var met := {}
	if Hud.newly_met(w, met) != null:
		out.append("intro: a 도깨비's coming was shown")
	var boss = w._come("hwama", w.player.pos + Vector2(250, 0), 1.0)
	boss.boss = true
	var first = Hud.newly_met(w, met)
	if first != boss:
		return out + ["intro: 화마's coming was not shown"]
	if Hud.newly_met(w, met) != null:
		out.append("intro: 화마's coming was shown twice")
	var fallen = w._come("gb", w.player.pos + Vector2(-250, 0), 1.0)
	fallen.boss = true
	fallen.dead = true
	if Hud.newly_met(w, met) != null:
		out.append("intro: a fallen boss's coming was shown")
	if Hud.intro_over(Hud.INTRO - 1, {}) or not Hud.intro_over(Hud.INTRO, {}):
		out.append("intro: it does not last %d steps" % Hud.INTRO)
	if Hud.intro_over(Hud.INTRO_FIRM - 1, { "attack": true }) or not Hud.intro_over(Hud.INTRO_FIRM, { "dodge": true }) or Hud.intro_over(Hud.INTRO_FIRM, { "left": true }):
		out.append("intro: a press does not end it after %d steps, or one ends it sooner, or walking ends it" % Hud.INTRO_FIRM)
	if Hud.INTRO > 120 or Hud.INTRO < 60:
		out.append("intro: it lasts %d steps, not one to two seconds" % Hud.INTRO)
	return out


## Every boss of every expedition and each of the inn's people has a face to show, by the name art A20 draws them
## under; one art has not drawn has none (the screens then show a plain plate).
static func _faces() -> Array:
	var out := []
	var bosses := {}
	for k in Config.ENEMIES:
		if Config.ENEMIES[k].get("boss", false):
			bosses[k] = true
	for k in bosses:
		if Hud.portrait(k) == "":
			out.append("faces: the boss %s has no portrait_%s" % [k, k])
	for who in Config.FOLK:
		if not Menu.FACES.has(who) or Hud.portrait(Menu.FACES[who]) == "":
			out.append("faces: %s of the inn has no portrait" % who)
	if Hud.portrait("nobody") != "":
		out.append("faces: someone not drawn has a portrait")
	return out


## The world does not know it is lit (D4): the same seed and the same bot end the same with the light read every step.
static func _unseen() -> Array:
	var ends := []
	for watched in [false, true]:
		var w := World.new(3, Build.basic())
		var bot := Bot.new()
		var fx := Effects.new()
		for i in 2400:
			w.step(bot.frame(w))
			if watched:
				fx.step(w)
				Light.heaviest(Light.sources(w, null, fx))
				Light.ambient_of(w.ground_place(), w.segs()[w.segment].depth)
				Weather.air(w.ground_place(), w.steps)
				Weather.clouds(w.ground_place(), w.steps)
				Decor.laid(w.ground_place(), w.seed_value, w.segment + (100 if w.deep else 0), w.segs()[w.segment].boss != "")
		ends.append([w.steps, w.ticks, w.phase, w.segment, w.player.pos, w.player.hp, w.enemies.size(), w.rng.state(),
			w.enemies.map(func(e): return [e.kind, e.pos, e.hp])])
	return [] if ends[0] == ends[1] else ["unseen: the lit world ended %s, the other %s" % [ends[1].slice(0, 7), ends[0].slice(0, 7)]]
