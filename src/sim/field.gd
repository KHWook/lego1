## Where a segment's objects and props stand (docs/CONCEPT.md, 맵 상호작용; 자는 동안 정한 것: props in a band round
## the field, the middle left clear). Pure: every spot is a hash of the run's seed and the segment, so the world (its
## objects, Config.OBJECTS) and the painter (the ground's props on the spots the objects leave) find the same ones
## without an rng. Config.FIELD_OBJECTS has the numbers.
extends RefCounted

const Config := preload("res://src/sim/config.gd")
const F := Config.FIELD_OBJECTS


static func mix(x: int, y: int) -> int:
	var h := (x * 73856093) ^ (y * 19349663)
	h = (h ^ (h >> 13)) * 1274126177
	return absi(h ^ (h >> 16))


## A segment's salt: the seed and the segment (segment_key: World.segment, + 100 in 저승 어귀).
static func salt(seed_value: int, segment_key: int) -> int:
	return mix(seed_value + 7, segment_key + 3) % 100000


## Where a segment's things stand, by its salt: in the band round the field, in from the edge where the waves come in
## (World._edge_point), away from where he starts and from each other. A try that fails any of these is passed over.
static func spots(salt_: int) -> Array:
	var f: Rect2 = Config.FIELD
	var out := []
	for n in F.spots * 12:
		if out.size() >= F.spots:
			break
		var along: float = (mix(salt_ + n, 1) % 1000) / 1000.0
		var inward: float = lerpf(F.band[0], F.band[1], (mix(salt_ + n, 2) % 1000) / 1000.0)
		var at: Vector2
		match mix(salt_ + n, 3) % 4:
			0:
				at = Vector2(lerpf(f.position.x, f.end.x, along), f.position.y + inward)
			1:
				at = Vector2(lerpf(f.position.x, f.end.x, along), f.end.y - inward)
			2:
				at = Vector2(f.position.x + inward, lerpf(f.position.y, f.end.y, along))
			_:
				at = Vector2(f.end.x - inward, lerpf(f.position.y, f.end.y, along))
		if not f.grow(-F.band[0]).has_point(at) or at.distance_to(Config.PLAYER.start) < F.clear:
			continue
		if out.any(func(o): return o.distance_to(at) < F.apart):
			continue
		out.append(at.round())
	return out


## The segment the 성황당 돌탑 stands in (from 1; never the first, never the boss's).
static func shrine_segment(seed_value: int) -> int:
	return 1 + mix(seed_value, 5) % F.shrine


## A segment's objects on ground (the place, or "jeo" in 저승 어귀): [{ kind, pos }], the place's own first, then the
## 돌탑 in its segment (not in 저승 어귀), then the 장독; each on the next spot, as long as there are spots.
static func layout(ground: String, seed_value: int, segment_key: int) -> Array:
	var kinds: Array = F.own.get(ground, []).duplicate()
	if ground != "jeo" and segment_key == shrine_segment(seed_value):
		kinds.append("shrine")
	for i in F.jars[0] + mix(seed_value + segment_key, 9) % (F.jars[1] + 1):
		kinds.append("jar")
	var at := spots(salt(seed_value, segment_key))
	var out := []
	for i in mini(kinds.size(), at.size()):
		out.append({ "kind": kinds[i], "pos": at[i] })
	return out
