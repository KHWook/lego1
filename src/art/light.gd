## The field's light (화면 분위기 판, docs/sessions/look-pass.md): each place lays its own colour over the whole field,
## darker the deeper the segment, and what burns or glows lights the ground and the bodies round it. It reads the
## world and is never read by it (D4): the fight, the replay and the golden do not know it exists.
## It is Godot's 2D light: a CanvasModulate for the place's colour, a PointLight2D for each of the heaviest sources
## (LIGHTS_MOST: the renderer lights one canvas item with 15 at most), and over the bodies a faint halo of its own
## colour added on every source (the glow), so a small flame crowded out of the lights still glows.
## Warnings and the HUD are not lit: main.gd draws the warnings on a node that takes no light, and the HUD and the
## menus are on their own layer.
extends Node2D

const Config := preload("res://src/sim/config.gd")
const Painter := preload("res://src/art/painter.gd")

## place -> the colour laid over its field (what white becomes where no light falls)
const AMBIENT := {
	"sutgamagol": Color(0.80, 0.60, 0.56), # a red evening
	"mulangae": Color(0.58, 0.72, 0.86), # blue mist
	"soebu": Color(0.82, 0.66, 0.52), # the orange of hot iron
	"jeo": Color(0.56, 0.52, 0.84), # violet and indigo
}
const DEPTH := [1.0, 0.95, 0.9] # by the segment's depth: how much of that colour's brightness is left
const FIRE := Color(1.0, 0.62, 0.28)
const EMBER := Color(1.0, 0.48, 0.2)
const IRON := Color(1.0, 0.7, 0.3)
const LAMP := Color(1.0, 0.86, 0.55)
const PALE := Color(0.62, 0.78, 1.0)
const WHITE := Color(1.0, 0.95, 0.86)
## What gives light: its reach (radius px, or by: times the thing's own radius), colour, strength (energy), how
## high over its feet the light sits (lift), and how far it flickers (the share of its strength).
const GLOWS := {
	"hero": { "radius": 100.0, "colour": WHITE, "energy": 0.3, "lift": 18.0, "flicker": 0.0 }, # so he is never lost in the dark
	"skill": { "radius": 150.0, "colour": WHITE, "energy": 0.9, "lift": 18.0, "flicker": 0.0 }, # a skill's flash as it starts
	"kiln": { "radius": 120.0, "colour": FIRE, "energy": 0.9, "lift": 8.0, "flicker": 0.1 },
	"kiln/warn": { "radius": 160.0, "colour": FIRE, "energy": 1.4, "lift": 8.0, "flicker": 0.2 },
	"kiln/cool": { "radius": 60.0, "colour": EMBER, "energy": 0.35, "lift": 8.0, "flicker": 0.05 },
	"cauldron": { "radius": 110.0, "colour": IRON, "energy": 0.9, "lift": 12.0, "flicker": 0.06 },
	"cauldron/cool": { "radius": 52.0, "colour": EMBER, "energy": 0.3, "lift": 12.0, "flicker": 0.0 },
	"lamp/lit": { "radius": 190.0, "colour": LAMP, "energy": 1.2, "lift": 26.0, "flicker": 0.05 },
	"sbr_furnace": { "radius": 56.0, "colour": EMBER, "energy": 0.45, "lift": 0.0, "flicker": 0.1 }, # 쇠부리터's small furnaces, painted into the ground
	"bul": { "radius": 72.0, "colour": FIRE, "energy": 0.8, "lift": 10.0, "flicker": 0.15 },
	"sut": { "radius": 48.0, "colour": EMBER, "energy": 0.4, "lift": 12.0, "flicker": 0.1 },
	"gama": { "radius": 110.0, "colour": FIRE, "energy": 0.7, "lift": 30.0, "flicker": 0.1 },
	"hwama": { "radius": 230.0, "colour": FIRE, "energy": 1.1, "lift": 60.0, "flicker": 0.08 },
	"pul": { "radius": 84.0, "colour": IRON, "energy": 0.5, "lift": 24.0, "flicker": 0.1 },
	"gb": { "radius": 150.0, "colour": IRON, "energy": 0.5, "lift": 40.0, "flicker": 0.0 }, # a boss is never lost in the dark either
	"imu": { "radius": 130.0, "colour": PALE, "energy": 0.45, "lift": 0.0, "flicker": 0.0 },
	"chasa": { "radius": 130.0, "colour": PALE, "energy": 0.5, "lift": 60.0, "flicker": 0.0 },
	"hon": { "radius": 56.0, "colour": PALE, "energy": 0.5, "lift": 12.0, "flicker": 0.1 },
	"burning": { "radius": 60.0, "colour": FIRE, "energy": 0.5, "lift": 6.0, "flicker": 0.2 }, # any yokai on fire
	"coal": { "radius": 56.0, "colour": EMBER, "energy": 0.7, "lift": 0.0, "flicker": 0.1 }, # a thrown coal in the air
	"burn": { "by": 2.4, "colour": FIRE, "energy": 0.8, "lift": 4.0, "flicker": 0.15 }, # a patch left burning
	"trail": { "radius": 90.0, "colour": FIRE, "energy": 0.7, "lift": 4.0, "flicker": 0.15 }, # along 화마's rush
	"molten": { "radius": 90.0, "colour": IRON, "energy": 0.7, "lift": 2.0, "flicker": 0.05 },
	"fire_trail": { "by": 2.6, "colour": FIRE, "energy": 0.7, "lift": 4.0, "flicker": 0.15 }, # 들불
	"spill": { "by": 2.0, "colour": IRON, "energy": 0.9, "lift": 2.0, "flicker": 0.05 }, # a 쇳물 통 tipped over
	"burst": { "by": 2.2, "colour": WHITE, "energy": 0.9, "lift": 6.0, "flicker": 0.0 }, # where something burst: in the burst's own colour (a spirit's), or this pale one where it has none
}
const ALONG := 3 # lights along a line of fire or molten iron
const FLASH := 10 # steps a skill's flash lasts
const FLICKER_SPEED := 0.31 # radians a step
const LIGHTS_MOST := 14 # point lights at once, the heaviest first (radius x energy); the rest keep their halo
const HALO := 0.16 # the glow: a halo this strong (of the source's energy) added over the bodies
const HALO_REACH := 0.55 # of the source's radius
const TEXTURE := 256 # the light's picture: a round falloff this many px across
const HEIGHT := 24.0 # how high the lights hang over the ground, for nothing but the renderer's sums

static var _stood := {} # the glowing props painted into the ground now: their key -> [{ name, pos }]

var ambient: CanvasModulate
var lamps: Array = [] # the PointLight2D nodes, made as they are needed, LIGHTS_MOST at most
var halos: Node2D
var shown: Array = [] # the sources on the screen now
var falloff: GradientTexture2D


## The colour laid over a place's field at a depth.
static func ambient_of(place: String, depth: int) -> Color:
	var c: Color = AMBIENT.get(place, Color.WHITE)
	var k: float = DEPTH[clampi(depth, 0, DEPTH.size() - 1)]
	return Color(c.r * k, c.g * k, c.b * k)


## Everything that gives light now: [{ pos, radius, colour, energy }]. With a Motion bodies are where it shows them;
## with the screen's Effects, the bursts it shows give light too.
static func sources(world, moving = null, effects = null) -> Array:
	var out := []
	var p = world.player
	var at := func(b) -> Vector2: return moving.pos(b) if moving != null else b.pos
	if not p.dead():
		_add(out, "hero", at.call(p), world.steps, 0)
		if p.action == "skill" and p.act_t < FLASH:
			_add(out, "skill", at.call(p), world.steps, 0, 0.0, 1.0 - float(p.act_t) / FLASH)
	for o in world.props:
		var key: String = "%s/%s" % [o.kind, o.state]
		if not GLOWS.has(key):
			key = o.kind if o.state == "ready" else ""
		if GLOWS.has(key):
			_add(out, key, o.pos, world.steps, o.id)
	var segment_key: int = world.segment + (100 if world.deep else 0)
	var stood_key := "%s/%d/%d" % [world.ground_place(), world.seed_value, segment_key]
	if not _stood.has(stood_key):
		_stood = { stood_key: Painter.ground_props(world.ground_place(), world.seed_value, segment_key).filter(func(st): return GLOWS.has(st.name)) }
	for st in _stood[stood_key]:
		_add(out, st.name, st.pos, world.steps, int(st.pos.x))
	for e in world.enemies:
		if e.dead or e.hidden:
			continue
		if GLOWS.has(e.T.art):
			_add(out, e.T.art, at.call(e), world.steps, e.id)
		elif e.burning():
			_add(out, "burning", at.call(e), world.steps, e.id)
	for c in world.coals:
		var done: float = clampf(1.0 - float(c.at - world.ticks) / c.flight, 0.0, 1.0)
		_add(out, "coal", c.from.lerp(c.to, done), world.steps, int(c.to.x))
	for h in world.hazards:
		if h.what == "burn":
			_add(out, "burn", h.pos, world.steps, int(h.pos.x), h.radius)
		elif h.shape == "line" and GLOWS.has(h.what):
			for i in ALONG:
				_add(out, h.what, h.pos + h.dir * h.length * (i + 0.5) / ALONG, world.steps, int(h.pos.x) + i)
	for z in world.zones:
		if GLOWS.has(z.what):
			_add(out, z.what, z.pos, world.steps, int(z.pos.x), z.radius, clampf(z.left / 40.0, 0.0, 1.0))
	if effects != null:
		for r in effects.rings:
			_add(out, "burst", r.pos, world.steps, 0, r.radius, clampf(r.left / effects.RING_LIFE, 0.0, 1.0), r.color)
	return out


static func _add(out: Array, key: String, pos: Vector2, steps: int, id: int, size := 0.0, share := 1.0, colour = null) -> void:
	var g: Dictionary = GLOWS[key]
	var flick: float = 1.0 + g.flicker * sin(steps * FLICKER_SPEED + id * 2.3)
	var energy: float = g.energy * share * flick
	if energy <= 0.01:
		return
	out.append({ "pos": pos + Vector2(0.0, -g.lift), "radius": g.radius if g.has("radius") else g.by * size,
		"colour": g.colour if colour == null else colour, "energy": energy })


## The sources that get a real light: the LIGHTS_MOST heaviest (the widest and strongest), in a steady order.
static func heaviest(all: Array) -> Array:
	if all.size() <= LIGHTS_MOST:
		return all
	var order := range(all.size())
	order.sort_custom(func(a, b):
		var wa: float = all[a].radius * all[a].energy
		var wb: float = all[b].radius * all[b].energy
		return wa > wb if wa != wb else a < b)
	var out := []
	for i in LIGHTS_MOST:
		out.append(all[order[i]])
	return out


func _init() -> void:
	ambient = CanvasModulate.new()
	add_child(ambient)
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	ramp.colors = PackedColorArray([Color.WHITE, Color(0.62, 0.62, 0.62), Color(0.2, 0.2, 0.2), Color.BLACK])
	falloff = GradientTexture2D.new()
	falloff.gradient = ramp
	falloff.fill = GradientTexture2D.FILL_RADIAL
	falloff.fill_from = Vector2(0.5, 0.5)
	falloff.fill_to = Vector2(1.0, 0.5)
	falloff.width = TEXTURE
	falloff.height = TEXTURE
	halos = Node2D.new()
	var glow := CanvasItemMaterial.new()
	glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	halos.material = glow
	halos.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	halos.draw.connect(_halos)
	add_child(halos)


## Call every frame the field shows: sets the place's colour and puts the lights where the sources are.
func show_world(world, moving = null, effects = null) -> void:
	ambient.color = ambient_of(world.ground_place(), world.segs()[world.segment].depth)
	shown = sources(world, moving, effects)
	var lit := heaviest(shown)
	while lamps.size() < lit.size():
		var l := PointLight2D.new()
		l.texture = falloff
		l.height = HEIGHT
		add_child(l)
		lamps.append(l)
	for i in lamps.size():
		var l: PointLight2D = lamps[i]
		l.visible = i < lit.size()
		if l.visible:
			l.position = lit[i].pos
			l.color = lit[i].colour
			l.energy = lit[i].energy
			l.texture_scale = lit[i].radius * 2.0 / TEXTURE
	halos.queue_redraw()


func _halos() -> void:
	for s in shown:
		var r: float = s.radius * HALO_REACH
		halos.draw_texture_rect(falloff, Rect2(s.pos - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(s.colour, minf(1.0, HALO * s.energy)))
