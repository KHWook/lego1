## How the picture moves between the world's steps (부드러운 움직임). The world steps 60 times a second; a screen
## may show 120 or 144 pictures in that second. Motion remembers where every body was before the last step and where
## it is now, and gives the painter the place between the two (blend: how far the frame is into the next step), so
## a faster screen shows new places, not the same picture twice. It reads the world and is never read by it (D4):
## the fight, the replay and the golden do not know it exists.
## It also keeps what only the eye needs: the view's small lean (ahead of his walk, toward a boss), the way a body
## is shown facing (held a little past the line between two views, so it does not flick back and forth), 이무기's
## body laid between the points of its path, and the short squash of a body that was hit or has landed.
## A body that jumped (came in, rose somewhere else, a new segment) is not slid across the field: it is shown there.
extends RefCounted

const Config := preload("res://src/sim/config.gd")

const SNAP := 32.0 # px in one step: farther than anything walks, rolls or rushes (7 px), so it was put there
const LOOK := 5.0 # px the view leans the way he walks
const BOSS_PULL := 0.03 # the share of the way from the middle to a boss that the view leans to it
const BOSS_MOST := 4.0 # px, at most
const EASE := 0.06 # the share of the way to its lean the view goes in a step (about 0.3 s to settle)
const TURN_HOLD := 0.14 # radians past the line between two views before the body is shown turned (8 degrees)
const SQUASH := 6 # steps a hit body stays pressed, easing back
const SQUASH_BY := 0.14 # how far: this much wider and this much shorter at its most
const BIG_SHARE := 0.4 # an elite or a boss, hit many times a second, gives this share of it
const LAND := 5 # steps he is pressed after a roll or a rush ends
const LAND_BY := 0.1
const BOB := 1.0 # px a walking body rises between its footfalls, and a floating one drifts up and down
const BOB_ABOVE := 0.7 # the share of the stride's swing above which it is up
const FLOAT_SPEED := 0.07 # radians a step

var blend := 1.0 # how far this frame is into the next step, 0 to 1 (main.gd sets it every frame)
var was := {} # body id -> where it was before the last step
var now := {} # body id -> where it is
var shots := [] # [the world's shot, where it was, where it is]
var paths_was := {} # 이무기 id -> its head and segments' places before the last step
var paths_now := {}
var ways := {} # "id/ways" -> the way it is shown facing
var bends := {} # "id/segment" -> whether that segment shows bent
var upright := {} # body id -> whether its roll shows the ball seen from the front (Painter.rolls_upright)
var pressed := {} # body id -> { left, total, by }: its squash
var hps := {} # body id -> its hp after the last step
var acts := {} # body id -> its action after the last step
var view_was := Vector2.ZERO
var view_now := Vector2.ZERO
var ticks_was := 0
var ticks_now := 0


## Call when a physics tick passes without the world stepping (paused, a menu, --shot holding still): nothing is
## between two places any more.
func hold() -> void:
	was = now
	paths_was = paths_now
	view_was = view_now
	ticks_was = ticks_now
	for s in shots:
		s[1] = s[2]


## Call after every world step.
func capture(world) -> void:
	hold()
	var ran: bool = world.ticks != ticks_now
	ticks_now = world.ticks
	now = {}
	paths_now = {}
	var seen := {}
	for b in bodies(world):
		var id: int = b.get_instance_id()
		seen[id] = true
		now[id] = b.pos
		if not was.has(id) or was[id].distance_to(b.pos) > SNAP:
			was[id] = b.pos
		for n in [4, 8]:
			var key := "%d/%d" % [id, n]
			ways[key] = held_way(ways.get(key, -1), b.face, n)
		if b.get("trail") != null and not b.trail.is_empty():
			paths_now[id] = path(b)
			if not paths_was.has(id) or paths_was[id].size() != paths_now[id].size() or paths_was[id][0].distance_to(b.pos) > SNAP:
				paths_was[id] = paths_now[id]
		_press(b, id, ran)
	for key in ways.keys():
		if not seen.has(int(key.split("/")[0])):
			ways.erase(key)
	for key in bends.keys():
		if not seen.has(int(key.split("/")[0])):
			bends.erase(key)
	for id in hps.keys():
		if not seen.has(id):
			pressed.erase(id)
			upright.erase(id)
			hps.erase(id)
			acts.erase(id)
	var flown := []
	for sh in world.shots:
		var from: Vector2 = sh.pos
		for s in shots:
			if is_same(s[0], sh) and s[2].distance_to(sh.pos) <= SNAP:
				from = s[2]
		flown.append([sh, from, sh.pos])
	shots = flown
	view_now += (lean(world) - view_now) * EASE


## Everything that walks the field: the enemies, him, and the support character.
static func bodies(world) -> Array:
	var out: Array = world.enemies.duplicate()
	out.append(world.player)
	if world.ally != null:
		out.append(world.ally)
	return out


## Where the view wants to lean: ahead of his walk, and a little toward a boss, so a big one is not cut by the edge.
static func lean(world) -> Vector2:
	var out := Vector2.ZERO
	var p = world.player
	if p.vel != Vector2.ZERO and not p.dead():
		out = p.vel.normalized() * LOOK
	for e in world.enemies:
		if e.boss and not e.dead and not e.hidden:
			out += ((e.pos - Config.VIEW / 2.0) * BOSS_PULL).limit_length(BOSS_MOST)
			break
	return out


## The way a body is shown facing, of n ways counted clockwise from right: the nearest to its facing, but the one
## it showed (shown, or -1 for none yet) is kept until the facing is TURN_HOLD past the line between the two.
static func held_way(shown: int, face: Vector2, n: int) -> int:
	var sector := TAU / n
	var near := posmod(roundi(face.angle() / sector), n)
	if shown < 0 or near == shown:
		return near
	return near if absf(angle_difference(shown * sector, face.angle())) > sector / 2.0 + TURN_HOLD else shown


## A squash begins when a body loses hp, or when he comes out of a roll or a rush; it runs down only on steps the
## world ran (hit-stop holds it pressed).
func _press(b, id: int, ran: bool) -> void:
	var hp: float = b.hp
	var act: String = b.action if b.get("action") != null else ""
	if pressed.has(id) and ran:
		pressed[id].left -= 1
		if pressed[id].left <= 0:
			pressed.erase(id)
	if hps.has(id) and hp < hps[id]:
		var big: bool = b.get("boss") == true or b.get("elite") == true
		pressed[id] = { "left": SQUASH, "total": SQUASH, "by": SQUASH_BY * (BIG_SHARE if big else 1.0) }
	elif acts.get(id, "") != act and landed(acts.get(id, ""), act, b):
		pressed[id] = { "left": LAND, "total": LAND, "by": LAND_BY }
	hps[id] = hp
	acts[id] = act


## Whether going from one action to the next is a landing: out of a roll, or out of a skill that rushed.
static func landed(from: String, to: String, b) -> bool:
	if to == "hurt" or to == "dead":
		return false
	if from == "roll":
		return true
	return from == "skill" and b.skills.size() > 1 and b.skills[1].kind == "rush"


## Where to draw a body now.
func pos(b) -> Vector2:
	var id: int = b.get_instance_id()
	if not now.has(id):
		return b.pos
	return was[id].lerp(now[id], blend)


## Where to draw a shot now.
func shot_pos(sh: Dictionary) -> Vector2:
	for s in shots:
		if is_same(s[0], sh):
			return s[1].lerp(s[2], blend)
	return sh.pos


## The facing to draw a body by: the middle of the way it is shown (of n).
func face(b, n: int) -> Vector2:
	var key := "%d/%d" % [b.get_instance_id(), n]
	if not ways.has(key):
		return b.face
	return Vector2.from_angle(ways[key] * TAU / n)


## How a body is stretched now: (1, 1) unless it was just hit or has just landed.
func squash(b) -> Vector2:
	var s = pressed.get(b.get_instance_id())
	if s == null:
		return Vector2.ONE
	var k: float = s.by * float(s.left) / s.total
	return Vector2(1.0 + k, 1.0 - k)


## How many steps behind the world the picture is now (0 to 1; 0 while the world's own clock stands still): what
## flies by the world's ticks (a thrown coal, falling arrows) is drawn that much earlier on its way.
func lag() -> float:
	return 1.0 - blend if ticks_now != ticks_was else 0.0


## Where the view is now, before it is rounded to a whole pixel (the field is drawn moved the other way).
func view() -> Vector2:
	return view_was.lerp(view_now, blend)


## 이무기's head and segments now, between where they were and where they are.
func imugi(e) -> Array:
	var id: int = e.get_instance_id()
	if not paths_now.has(id):
		return path(e)
	var out := []
	for i in paths_now[id].size():
		out.append(paths_was[id][i].lerp(paths_now[id][i], blend))
	return out


## Whether a segment shows bent: it bends once its turn is past on, and straightens only below off.
func bent(e, i: int, turn: float, on: float, off: float) -> bool:
	var key := "%d/%d" % [e.get_instance_id(), i]
	var is_bent: bool = absf(turn) > (off if bends.get(key, false) else on)
	bends[key] = is_bent
	return is_bent


## 이무기's head and the places of its segments along its path. The world keeps a point of the path every trail_px
## the head goes, and a segment's hits are at one of them (Enemy.parts). Drawn at those points the whole body would
## hop a point forward each time a new one is laid; drawn here each segment is the share of the way to its next
## point that the head has gone since the last one was laid, so the body slides after the head.
static func path(e) -> Array:
	var out := [e.pos]
	var last: int = e.trail.size() - 1
	var gone: float = clampf(e.pos.distance_to(e.trail[0]) / e.T.trail_px, 0.0, 1.0) if last >= 0 else 0.0
	for i in e.T.segments:
		var k: int = mini(last, (i + 1) * e.T.spacing)
		out.append(e.trail[k].lerp(e.trail[maxi(0, k - 1)], gone) if last >= 0 else e.pos)
	return out


## How far a walking body is lifted (px, up is negative), ticks steps into a stride of period steps: up between
## its two footfalls.
static func bob(ticks: int, period: int) -> float:
	if period <= 0:
		return 0.0
	return -BOB if absf(sin(TAU * ticks / period)) > BOB_ABOVE else 0.0


## How far a floating body drifts up or down (px): a slow wave, each one in its own time.
static func drift(steps: int, id: int) -> float:
	return roundf(BOB * sin(steps * FLOAT_SPEED + id * 1.7))
