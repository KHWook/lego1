## Where the ground's decorations stand (화면 분위기 판, docs/sessions/look-pass.md; the drawings are art A19's
## deco_<place>_<what><n>, docs/shots/art-19.md). They are walked through: the world does not have them, no blow
## lands on them, and nothing here is read by the world (D4). Where each stands is a hash of the run's seed and the
## segment (Field.salt), like the objects and props, so a segment looks the same every time it is drawn.
## Thick round the field's rim (EDGE and the clumps round them), a few by each object and prop (NEAR), and thin in
## the middle where the fight is (LOW only: things lower than a shin), none on an object or where he starts.
extends RefCounted

const Config := preload("res://src/sim/config.gd")
const Field := preload("res://src/sim/field.gd")
const Sprites := preload("res://src/art/sprites.gd")

const EDGE := "edge" # big things for the rim
const CLUMP := "clump" # what gathers round a rim thing
const NEAR := "near" # what lies by an object or a prop
const LOW := "low" # low things that may lie anywhere
## place -> the drawings' prefix and which stand where (art-19.md's 놓일 곳: 가장자리, 무리, 소품 둘레·길가, 어디든).
const KINDS := {
	"sutgamagol": { "prefix": "deco_sut_",
		EDGE: ["grass2", "bush1", "pine0", "pine1", "wall0", "wall1", "stump1", "rock2", "bush0", "rock1"],
		CLUMP: ["grass0", "grass1", "grass2", "bush0", "stump0", "rock0", "rock1", "coal0"],
		NEAR: ["sack0", "sack1", "coal0", "coal1"],
		LOW: ["grass0", "grass1", "stump0", "rock0"] },
	"mulangae": { "prefix": "deco_mul_",
		EDGE: ["reed2", "reed1", "boat0", "rock2", "drift1", "cattail1", "post1", "boat1"],
		CLUMP: ["reed0", "reed1", "cattail0", "cattail1", "rock0", "rock1", "drift0", "weed0", "weed1"],
		NEAR: ["post0", "trap0", "oar0", "weed1"],
		LOW: ["weed0", "weed1", "rock0"] },
	"soebu": { "prefix": "deco_soe_",
		EDGE: ["slag2", "cart0", "ore1", "flag0", "weed1", "cart1", "slag1"],
		CLUMP: ["slag0", "slag1", "ore0", "weed0", "weed1", "mould0", "iron1", "basket0"],
		NEAR: ["iron0", "iron1", "mould0", "mould1", "tool0", "basket0", "basket1", "ore0"],
		LOW: ["slag0", "weed0", "ore0"] },
	"jeo": { "prefix": "deco_jeo_",
		EDGE: ["tree0", "tree1", "cairn2", "sotdae0", "grass2", "flag0", "lantern0", "lantern2", "stele0", "cairn1"],
		CLUMP: ["grass0", "grass1", "grass2", "cairn0", "cairn1", "bones0", "jar0", "sotdae1"],
		NEAR: ["lantern1", "stele1", "flag1", "cairn0", "jar0"],
		LOW: ["grass0", "grass1", "bones0"] },
}
const RIM_STEP := [30.0, 54.0] # px from one rim thing to the next along the screen's edge
const RIM_IN := [6.0, 60.0] # how far in from the screen's edge a rim thing stands
const CLUMPS := [1, 3] # how many gather round a rim thing
const CLUMP_OUT := [12.0, 30.0] # px from it
const NEARS := [1, 2] # how many lie by an object or a prop
const NEAR_OUT := [28.0, 44.0] # px from it: outside its ring
const CELL := 104.0 # the middle is cut in cells this wide, a low thing in some of them
const LOW_CHANCE := 0.5
const MIDDLE_IN := 84.0 # the middle begins this far in from the field's edge
const CLEAR := 26.0 # no decoration this near an object's or a prop's feet (but those laid by it)
const START_CLEAR := 64.0 # or this near where he starts
const FOOT := 3.0 # a drawing's feet are this far above its bottom row, at its middle (art-19.md)
const TALL := 34.0 # a drawing taller than this may hide a body behind it
const SWAY := "_sway%d"
const SWAY_FRAMES := [0, 1, 2, 1]
const SWAY_TICK := 16 # steps a sway frame shows
const STAND_IN := { EDGE: Vector2(38, 22), CLUMP: Vector2(22, 12), NEAR: Vector2(26, 14), LOW: Vector2(14, 8) } # until art has drawn one


## 0 to 1 from the salt and two numbers.
static func _roll(salt: int, n: int, k: int) -> float:
	return (Field.mix(salt + n * 31, k) % 1000) / 1000.0


static func _pick(list: Array, salt: int, n: int, k: int) -> String:
	return list[Field.mix(salt + n * 31, k) % list.size()]


## What stands where on a segment's ground: [{ name, pos (its feet), where }], the same for the same seed and segment.
## ground: the place, or "jeo" in 저승 어귀; boss: the segment has the boss's ground laid in its middle (Field.arena).
static func laid(ground: String, seed_value: int, segment_key: int, boss := false) -> Array:
	var out := []
	if not KINDS.has(ground):
		return out
	var row: Dictionary = KINDS[ground]
	var salt := Field.salt(seed_value, segment_key)
	var taken := [] # the feet of what the world and the ground have standing
	for o in Field.layout(ground, seed_value, segment_key):
		taken.append(o.pos)
	var props: Array = Field.spots(salt).slice(taken.size()) if not Config.PLACES[ground].props.is_empty() else []
	taken.append_array(props)
	var by: Array = taken.duplicate() # things lie by these
	if boss:
		for a in Field.arena(ground, seed_value + (100 if ground == "jeo" else 0)):
			taken.append(a.pos)
	var free := func(at: Vector2, near := 0.0) -> bool:
		if at.distance_to(Config.PLAYER.start) < START_CLEAR:
			return false
		return not taken.any(func(t): return t.distance_to(at) < maxf(CLEAR, near))
	var put := func(what: String, at: Vector2, where: String) -> void:
		out.append({ "name": row.prefix + what, "pos": at.round(), "where": where })
	# the rim: round the screen's four sides
	var view: Vector2 = Config.VIEW
	var n := 0
	for side in 4:
		var long: float = view.x if side < 2 else view.y
		var s: float = _roll(salt, side, 40) * RIM_STEP[0]
		while s < long:
			n += 1
			var inward: float = lerpf(RIM_IN[0], RIM_IN[1], _roll(salt, n, 41))
			var at: Vector2 = [Vector2(s, inward), Vector2(s, view.y - inward * 0.6), Vector2(inward, s), Vector2(view.x - inward, s)][side]
			if free.call(at):
				put.call(_pick(row[EDGE], salt, n, 42), at, EDGE)
				for c in CLUMPS[0] + int(_roll(salt, n, 43) * (CLUMPS[1] - CLUMPS[0] + 1)):
					var off := Vector2.from_angle(_roll(salt, n * 7 + c, 44) * TAU) * lerpf(CLUMP_OUT[0], CLUMP_OUT[1], _roll(salt, n * 7 + c, 45))
					if free.call(at + off) and Rect2(Vector2.ZERO, view).has_point(at + off):
						put.call(_pick(row[CLUMP], salt, n * 7 + c, 46), at + off, CLUMP)
			s += lerpf(RIM_STEP[0], RIM_STEP[1], _roll(salt, n, 47))
	# by each object and prop
	for i in by.size():
		for c in NEARS[0] + int(_roll(salt, i, 50) * (NEARS[1] - NEARS[0] + 1)):
			var off := Vector2.from_angle(_roll(salt, i * 5 + c, 51) * TAU) * lerpf(NEAR_OUT[0], NEAR_OUT[1], _roll(salt, i * 5 + c, 52))
			if free.call(by[i] + off, NEAR_OUT[0] - 1.0) and Config.FIELD.has_point(by[i] + off):
				put.call(_pick(row[NEAR], salt, i * 5 + c, 53), by[i] + off, NEAR)
	# the middle: low things, thin
	var middle: Rect2 = Config.FIELD.grow(-MIDDLE_IN)
	for cy in int(middle.size.y / CELL) + 1:
		for cx in int(middle.size.x / CELL) + 1:
			var k := cy * 97 + cx
			if _roll(salt, k, 60) >= LOW_CHANCE:
				continue
			var at := middle.position + Vector2(cx + _roll(salt, k, 61), cy + _roll(salt, k, 62)) * CELL
			if middle.has_point(at) and free.call(at):
				put.call(_pick(row[LOW], salt, k, 63), at, LOW)
	return out


## Whether art has drawn it.
static func drawn(name: String) -> bool:
	return Sprites.SPRITES.has(name) or Sprites.HALVES.has(name) or Sprites.frames().has(name)


## The drawing to show for a decoration at a step: its sway frame where art drew them (grass, reeds: 0 1 2 1, each
## in its own time by where it stands), else itself.
static func frame(d: Dictionary, steps: int) -> String:
	if not drawn(d.name + SWAY % 0):
		return d.name
	var i: int = (steps / SWAY_TICK + int(d.pos.x) * 3 + int(d.pos.y)) % SWAY_FRAMES.size()
	return d.name + SWAY % SWAY_FRAMES[i]


## Where its feet are in a drawing of this size: the middle, FOOT above the bottom.
static func feet(size: Vector2) -> Vector2:
	return Vector2(floorf(size.x / 2.0), size.y - FOOT)


## Whether a body at pos stands behind a decoration of this size (its feet at at) and inside its drawing: a tall
## one is then shown half through, so nothing fights unseen behind it.
static func hides(at: Vector2, size: Vector2, pos: Vector2) -> bool:
	return size.y > TALL and pos.y < at.y and pos.y > at.y - size.y and absf(pos.x - at.x) < size.x / 2.0


## Every drawing the table names, for the painter's names (A2 holds those art has drawn).
static func names() -> Array:
	var out := []
	for place in KINDS:
		var seen := {}
		for where in [EDGE, CLUMP, NEAR, LOW]:
			for what in KINDS[place][where]:
				seen[KINDS[place].prefix + what] = true
		out.append_array(seen.keys())
	return out
