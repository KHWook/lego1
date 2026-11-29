## The air of each place (화면 분위기 판, docs/sessions/look-pass.md): 물안개 나루's rain, 숯가마골's ash and sparks,
## 쇠부리터's sparks and soot, 저승 어귀's pale motes, and the shadows of clouds passing over the open places.
## It keeps nothing: where every drop and fleck is comes from the step count alone (and a hash of its number), so the
## same step shows the same air, a pause holds it still, and the world never hears of it (D4).
## (The low mist of 물안개 나루 and 저승 어귀 is the painter's: Config.PLACES fog.)
extends RefCounted

const Config := preload("res://src/sim/config.gd")

const RAIN := "rain" # a short streak falling to its place on the ground, then a ripple there
const FLECK := "fleck" # a speck drifting
const SPARK := "spark" # a speck drifting that twinkles
## place -> what is in its air. n: how many at once; vel: px a step; life: steps one lasts; size: px; sway: px it
## wanders sideways; rain's length: the streak, in steps of its fall; ripple: the share of its life it is a ripple.
const AIR := {
	"sutgamagol": [
		{ "kind": FLECK, "n": 44, "colour": Color(0.8, 0.76, 0.72, 0.6), "vel": Vector2(-0.22, 0.3), "life": 440, "size": 2.0, "sway": 7.0 }, # ash
		{ "kind": SPARK, "n": 26, "colour": Color(1.0, 0.66, 0.24, 1.0), "vel": Vector2(0.12, -0.45), "life": 210, "size": 2.0, "sway": 5.0 }, # 불티
	],
	"mulangae": [
		{ "kind": RAIN, "n": 110, "colour": Color(0.8, 0.9, 1.0, 0.4), "vel": Vector2(-1.1, 6.0), "life": 48, "length": 1.6, "ripple": 0.22 },
	],
	"soebu": [
		{ "kind": SPARK, "n": 30, "colour": Color(1.0, 0.74, 0.32, 1.0), "vel": Vector2(0.3, -0.7), "life": 150, "size": 2.0, "sway": 4.0 }, # 불똥
		{ "kind": FLECK, "n": 24, "colour": Color(0.16, 0.13, 0.12, 0.5), "vel": Vector2(0.35, 0.12), "life": 520, "size": 2.0, "sway": 6.0 }, # soot
	],
	"jeo": [
		{ "kind": SPARK, "n": 26, "colour": Color(0.8, 0.76, 1.0, 0.65), "vel": Vector2(0.05, -0.16), "life": 600, "size": 2.0, "sway": 9.0 }, # pale motes
	],
}
## place -> the cloud shadows over it: how many, how big (px across, from - to), px a step, how dark at the middle.
const CLOUDS := {
	"sutgamagol": { "n": 3, "size": [320.0, 460.0], "vel": Vector2(0.14, 0.03), "dark": 0.26 },
	"soebu": { "n": 3, "size": [300.0, 420.0], "vel": Vector2(0.18, -0.02), "dark": 0.24 },
}
const MARGIN := 24.0 # the air reaches this far past the screen, so the view's lean shows no edge
const TWINKLE := 0.21 # radians a step
const RIPPLE := Vector2(7.0, 3.0) # a rain ripple's half size, grown
const CLOUD_FLAT := 0.55 # a cloud's shadow is this tall for its width: it lies on the ground

static var _shade: GradientTexture2D


## 0 to 1 from two whole numbers, the same every time.
static func _hash(a: int, b: int) -> float:
	var h := (a * 374761393 + b * 668265263) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return float(h ^ (h >> 16)) / 0x7fffffff


## Everything in a place's air at step t (a fraction between two steps is the picture between them):
## [{ kind, pos, colour, size, to (rain: the streak's other end), ripple (rain: 0 falling, else how far its ripple has spread) }].
static func air(place: String, t: float) -> Array:
	var out := []
	var area: Vector2 = Config.VIEW + Vector2.ONE * MARGIN * 2.0
	var rows: Array = AIR.get(place, [])
	for k in rows.size():
		var row: Dictionary = rows[k]
		for i in row.n:
			var phase: float = t / row.life + _hash(i, k * 7 + 1)
			var turn := int(floor(phase))
			var done: float = phase - turn
			var at := Vector2(_hash(i * 3 + turn, k * 7 + 2), _hash(i * 3 + turn, k * 7 + 3)) * area - Vector2.ONE * MARGIN
			var c: Color = row.colour
			if row.kind == RAIN: # at is where it lands
				var fall: float = 1.0 - row.ripple
				if done < fall:
					var left: float = (fall - done) * row.life
					var pos: Vector2 = at - row.vel * left
					out.append({ "kind": RAIN, "pos": pos, "to": pos - row.vel * row.length, "colour": c, "size": 1.0, "ripple": 0.0 })
				else:
					var spread: float = (done - fall) / row.ripple
					out.append({ "kind": RAIN, "pos": at, "to": at, "colour": Color(c, c.a * (1.0 - spread)), "size": 1.0, "ripple": maxf(spread, 0.01) })
				continue
			var pos2: Vector2 = at + row.vel * row.life * (done - 0.5) + Vector2(sin(done * TAU + i) * row.sway, 0.0)
			var a: float = c.a * sin(done * PI) # in and out softly
			if row.kind == SPARK:
				a *= 0.55 + 0.45 * sin(t * TWINKLE + i * 1.9)
			out.append({ "kind": row.kind, "pos": pos2, "to": pos2, "colour": Color(c, a), "size": row.size, "ripple": 0.0 })
	return out


## The cloud shadows over a place at step t: [{ pos (its middle), size, dark }]. They drift and come round again.
static func clouds(place: String, t: float) -> Array:
	var out := []
	if not CLOUDS.has(place):
		return out
	var row: Dictionary = CLOUDS[place]
	for i in row.n:
		var size: float = lerpf(row.size[0], row.size[1], _hash(i, 41))
		var span: Vector2 = Config.VIEW + Vector2.ONE * size * 2.0 # it leaves one side wholly before it comes in at the other
		var from := Vector2(_hash(i, 42), _hash(i, 43)) * span
		var at: Vector2 = (from + row.vel * t).posmodv(span) - Vector2.ONE * size
		out.append({ "pos": at, "size": size, "dark": row.dark })
	return out


## Draws the cloud shadows: on the ground, under everything that stands on it.
static func draw_clouds(canvas: CanvasItem, place: String, t: float) -> void:
	for c in clouds(place, t):
		var half := Vector2(c.size, c.size * CLOUD_FLAT) / 2.0
		canvas.draw_texture_rect(_shadow(), Rect2(c.pos - half, half * 2.0), false, Color(1, 1, 1, c.dark))


## Draws the air: over the bodies.
static func draw(canvas: CanvasItem, place: String, t: float) -> void:
	for f in air(place, t):
		if f.kind != RAIN:
			canvas.draw_rect(Rect2(f.pos.round(), Vector2.ONE * f.size), f.colour)
		elif f.ripple > 0.0:
			canvas.draw_set_transform(f.pos.round(), 0.0, Vector2(1.0, RIPPLE.y / RIPPLE.x))
			canvas.draw_arc(Vector2.ZERO, RIPPLE.x * f.ripple, 0.0, TAU, 12, f.colour, 1.0)
			canvas.draw_set_transform(Vector2.ZERO)
		else:
			canvas.draw_line(f.pos, f.to, f.colour, 1.0)


static func _shadow() -> GradientTexture2D:
	if _shade == null:
		var ramp := Gradient.new()
		ramp.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
		ramp.colors = PackedColorArray([Color(0, 0, 0, 1), Color(0, 0, 0, 0.7), Color(0, 0, 0, 0)])
		_shade = GradientTexture2D.new()
		_shade.gradient = ramp
		_shade.fill = GradientTexture2D.FILL_RADIAL
		_shade.fill_from = Vector2(0.5, 0.5)
		_shade.fill_to = Vector2(1.0, 0.5)
		_shade.width = 128
		_shade.height = 128
	return _shade
