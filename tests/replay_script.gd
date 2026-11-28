## The play session the replay test runs: a seed and a walk, part by part. Each part holds keys (or pushes the stick
## one way) for a number of steps and presses the actions it names on its first step. Change it to cover new
## mechanics, then re-record the golden on purpose: ./verify --update-golden (and add a docs/DECISIONS.md entry).
extends RefCounted

## The walk: the four ways on the keys, a stand, two diagonals, opposite keys that cancel, the stick a few ways,
## into the top-left corner until the field stops it, and the actions that do nothing yet pressed on the way (they
## must change nothing). [steps, held actions, stick or -1, pressed actions]
const SEED := 7
const PARTS := [
	[60, ["right"], -1, []],
	[60, ["down"], -1, []],
	[60, ["left"], -1, ["attack"]],
	[60, ["up"], -1, []],
	[45, [], -1, ["skill"]],
	[50, ["down", "right"], -1, []],
	[50, ["up", "left"], -1, ["dodge"]],
	[30, ["left", "right"], -1, []],
	[40, [], 8, []],
	[40, ["up"], 40, []],
	[40, [], 23, []],
	[240, ["up", "left"], -1, []],
	[30, [], -1, ["attack", "skill", "dodge"]],
]


static func steps() -> int:
	var n := 0
	for part in PARTS:
		n += part[0]
	return n
