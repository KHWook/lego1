## The simulation: one expedition's world. Pure data (S1): no nodes, no engine input, no clock.
## Same seed + same inputs = same game, step for step (tools/replay_test.gd holds us to it).
## Stage 0 is an empty field the swordsman walks on; the rules of the fight come in stage 1 (docs/ROADMAP.md).
##
## events is how the world tells whoever shows it what happened in the last step. The rules only add to it and
## never read it (E1). Nothing happens yet that the screen must hear, so no kind is told yet.
extends RefCounted

const Config := preload("res://src/sim/config.gd")
const SimRng := preload("res://src/sim/rng.gd")
const Player := preload("res://src/sim/player.gd")

var seed_value: int
var rng
var time := 0.0 # seconds into the run
var steps := 0
var schedule: Array = [] # [{ "at": time, "fn": Callable }]: things that happen later (D3)
var player
var events: Array = [] # what happened in the last step; see the top of this file


func _init(seed_value_: int = 1) -> void:
	seed_value = seed_value_
	reset()


func reset() -> void:
	rng = SimRng.new(seed_value)
	time = 0.0
	steps = 0
	schedule = []
	events = []
	player = Player.new(Config.PLAYER)


## Run fn after delay seconds. Never use engine timers in the simulation.
func later(delay: float, fn: Callable) -> void:
	schedule.append({ "at": time + delay, "fn": fn })


func step(inp) -> void:
	steps += 1
	events = []
	time += Config.STEP
	if not schedule.is_empty():
		var due := schedule.filter(func(s): return s.at <= time)
		schedule = schedule.filter(func(s): return s.at > time)
		for s in due:
			s.fn.call()
	player.step(self, inp)
