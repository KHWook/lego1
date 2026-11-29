## The screen's own effects, read from world.events (E1) and never fed back: sparks where a blow lands, a burst where
## a dokkaebi falls, dust where feet push off (roll, dash) and where a club lands, and the screen's shake. Hit-stop
## and the white flash are not here: hit-stop is a world rule (World.freeze) and the painter flashes a body it reads
## as just hit. Its scatter comes from its own little generator, never the world's rng (D1), and the same events give
## the same effects.
extends RefCounted

const Config := preload("res://src/sim/config.gd")
const Sprites := preload("res://src/art/sprites.gd")

const SPARK := Color("#fff4c8")
const SPARK_HOT := Color("#ffd34d")
const DUST := Color("#c9b994")
const BURST := Color("#9fd6c0") # a dokkaebi's skin colour, bursting
const HURT := Color("#ffffff")
const FROST := Color("#bfe8ff")
const HEAL := Color("#9cf08a")
const RING_LIFE := 0.22 # s a burst's ring shows, growing to its radius
const LINE_LIFE := 8.0 / 60.0 # s a metal chain shows (art-detail.md: fx_el_bolt, about 8 ticks; fx_el_spark where it lands)
const FAST_LIFE := 6.0 / 60.0 # s a 빠르게 blow's marks show where it landed (fx_form_fast)
const BOLT := 16.0 # px a bolt link covers
const RING := Color(1.0, 0.96, 0.85)
## kind -> [how many, speed px/s from, to, life s from, to, size px, drag a step, colours, spread radians either side]
const KINDS := {
	"spark": [7, 90.0, 220.0, 0.12, 0.28, 2.0, 0.86, [SPARK, SPARK_HOT], 0.7],
	"burst": [14, 50.0, 170.0, 0.25, 0.5, 2.0, 0.9, [BURST, SPARK, DUST], PI],
	"dust": [6, 20.0, 60.0, 0.25, 0.45, 2.0, 0.9, [DUST], PI],
	"hurt": [10, 80.0, 200.0, 0.15, 0.3, 2.0, 0.85, [HURT, SPARK], PI],
	"frost": [8, 30.0, 80.0, 0.3, 0.5, 2.0, 0.9, [FROST, HURT], PI],
	"heal": [8, 20.0, 50.0, 0.4, 0.6, 2.0, 0.92, [HEAL], 0.8],
}
## event kind -> how hard it shakes the screen (px), and how fast the shake dies (share kept a step)
const SHAKE := { "hurt": 5.0, "kill": 2.5, "smash": 1.2 }
const SHAKE_KEEP := 0.82
const STEP := 1.0 / 60.0

var particles: Array = [] # { pos, vel, life, left, size, drag, color }
var rings: Array = [] # { pos, radius, left, color }: where something burst
var lines: Array = [] # { from, to, left }: metal chains
var marks: Array = [] # { pos, dir, left, color }: where a 빠르게 blow landed
var textures := {}
var shake := 0.0
var moved := false # the particles flew on the last step (not held by hit-stop)
var _seed := 12345


func _next() -> float:
	_seed = (_seed * 1103515245 + 12345) & 0x7fffffff
	return float(_seed) / 0x7fffffff


## Call after every world step.
func step(world) -> void:
	moved = false
	if world.freeze > 0 and world.events.is_empty():
		return # hit-stop holds the sparks in the air too
	moved = true
	for ev in world.events:
		match ev.kind:
			"hit":
				_burst("spark", ev.pos, ev.dir, _colour(ev.element))
				if ev.get("form", "") == "fast":
					marks.append({ "pos": ev.pos, "dir": ev.dir, "left": FAST_LIFE, "color": _colour(ev.element) })
			"kill":
				_burst("burst", ev.pos, ev.dir)
				_burst("spark", ev.pos, ev.dir)
			"hurt":
				_burst("hurt", ev.pos, ev.dir)
			"roll", "dash":
				_burst("dust", ev.pos, -ev.dir)
			"smash", "rain":
				_burst("dust", ev.pos, Vector2.UP)
			"burst":
				rings.append({ "pos": ev.pos, "radius": ev.radius, "left": RING_LIFE, "color": _colour(ev.element) })
			"chain":
				lines.append({ "from": ev.from, "to": ev.to, "left": LINE_LIFE })
			"freeze":
				_burst("frost", ev.pos, Vector2.UP)
			"healed":
				_burst("heal", ev.pos, Vector2.UP)
		shake = maxf(shake, SHAKE.get(ev.kind, 0.0))
	shake *= SHAKE_KEEP
	var kept: Array = []
	for p in particles:
		p.left -= STEP
		if p.left <= 0.0:
			continue
		p.pos += p.vel * STEP
		p.vel *= p.drag
		kept.append(p)
	particles = kept
	for r in rings:
		r.left -= STEP
	for l in lines:
		l.left -= STEP
	for m in marks:
		m.left -= STEP
	marks = marks.filter(func(m): return m.left > 0.0)
	rings = rings.filter(func(r): return r.left > 0.0)
	lines = lines.filter(func(l): return l.left > 0.0)


## The colour a spirit gives its sparks and rings, or null for the plain ones.
func _colour(element):
	return Config.SPIRITS[element].color if element != null and element != "" else null


func _burst(kind: String, at: Vector2, dir: Vector2, colour = null) -> void:
	var k: Array = KINDS[kind]
	for i in k[0]:
		var angle: float = dir.angle() + (_next() * 2.0 - 1.0) * k[8]
		var life := lerpf(k[3], k[4], _next())
		particles.append({ "pos": at + Vector2(0.0, -8.0), "vel": Vector2.from_angle(angle) * lerpf(k[1], k[2], _next()),
			"life": life, "left": life, "size": k[5], "drag": k[6], "color": colour if colour != null and i % 2 == 0 else k[7][i % k[7].size()] })


## Where the screen sits this frame: shaken by up to shake px.
func offset() -> Vector2:
	if shake < 0.3:
		return Vector2.ZERO
	return (Vector2(_next() * 2.0 - 1.0, _next() * 2.0 - 1.0) * shake).round()


## lag: how many steps behind the world the picture is (Motion.lag): a particle is drawn that far back on its way.
func draw(canvas: CanvasItem, lag := 0.0) -> void:
	var back: float = lag * STEP if moved else 0.0
	for p in particles:
		canvas.draw_rect(Rect2((p.pos - p.vel * back).round(), Vector2.ONE * p.size), Color(p.color, clampf(p.left / p.life * 1.5, 0.0, 1.0)))
	for r in rings:
		var done: float = 1.0 - r.left / RING_LIFE
		var c: Color = r.color if r.color != null else RING
		canvas.draw_set_transform(r.pos.round(), 0.0, Vector2(1.0, 0.6))
		canvas.draw_arc(Vector2.ZERO, r.radius * (0.4 + 0.6 * done), 0.0, TAU, 32, Color(c, 1.0 - done), 2.0)
		canvas.draw_set_transform(Vector2.ZERO)
	for l in lines: # the metal chain: bolt links from one to the next, a spark on the one it reached
		var a: Vector2 = l.from + Vector2(0.0, -10.0)
		var b: Vector2 = l.to + Vector2(0.0, -10.0)
		var frame: int = int((1.0 - l.left / LINE_LIFE) * 2.0) % 2
		var bolt := _texture("fx_el_bolt%d" % frame)
		canvas.draw_set_transform(a.round(), (b - a).angle())
		for i in maxi(1, int(a.distance_to(b) / BOLT)):
			canvas.draw_texture(bolt, Vector2(i * BOLT, -bolt.get_height() / 2.0))
		canvas.draw_set_transform(Vector2.ZERO)
		canvas.draw_texture(_texture("fx_el_spark%d" % frame), (b - Vector2(5.0, 5.0)).round())
	for m in marks: # 빠르게: two short lines where the blow landed, the spirit's colour on the white
		canvas.draw_set_transform((m.pos + Vector2(0.0, -10.0)).round(), m.dir.angle())
		var fast := _texture("fx_form_fast")
		canvas.draw_texture(fast, -fast.get_size() / 2.0, Color.WHITE.lerp(m.color, 0.5) if m.color != null else Color.WHITE)
		canvas.draw_set_transform(Vector2.ZERO)


func _texture(name: String) -> ImageTexture:
	if not textures.has(name):
		textures[name] = ImageTexture.create_from_image(Sprites.image(name))
	return textures[name]
