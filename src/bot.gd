## A simple deterministic player for `--bot` demo runs and tools/bot_test.gd: it wanders the field, walking from one
## point of ROUTE to the next with the stick, standing still a moment at each. Fighting comes in stage 1.
## It reads the world and returns the InputFrame a player would produce; it never changes the world. What it remembers
## (which point is next, how long it has stood) is its own.
extends RefCounted

const InputFrame := preload("res://src/sim/input_frame.gd")
const Config := preload("res://src/sim/config.gd")

## Points across the field, in the order it visits them, looping: every way of walking (the four straight ways, the
## diagonals, the sides) comes up in one round.
const ROUTE := [
	Vector2(480.0, 140.0), Vector2(820.0, 140.0), Vector2(820.0, 460.0), Vector2(480.0, 460.0),
	Vector2(140.0, 460.0), Vector2(140.0, 140.0), Vector2(480.0, 300.0), Vector2(700.0, 380.0),
]
const ARRIVE := 6.0 # pixels from a point that count as there
const REST := 40 # steps it stands at each point, so the idle pose shows too

var next := 0 # the index in ROUTE it walks to
var rested := 0 # steps it has stood at the point it reached


func frame(w) -> InputFrame:
	var f := InputFrame.new()
	var p = w.player
	var to: Vector2 = ROUTE[next] - p.pos
	if to.length() <= ARRIVE:
		rested += 1
		if rested >= REST:
			rested = 0
			next = (next + 1) % ROUTE.size()
		return f
	f.stick = posmod(roundi(to.angle() / (TAU / Config.STICK_DIRECTIONS)), Config.STICK_DIRECTIONS)
	return f
