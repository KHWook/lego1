## The swordsman, seen from above: walks in 8 directions with the keys, or any of Config.STICK_DIRECTIONS with a
## stick. face is the way it last walked. Stage 0 walks only; the other actions arrive and nothing answers them yet.
extends RefCounted

const Config := preload("res://src/sim/config.gd")

var P: Dictionary # its numbers (Config.PLAYER)
var pos: Vector2
var vel := Vector2.ZERO
var face := Vector2.DOWN
var walked := 0.0 # pixels walked so far: the painter steps its feet by it


func _init(stats: Dictionary = Config.PLAYER) -> void:
	P = stats
	pos = P.start


func step(_world, inp) -> void:
	var dir := heading(inp)
	vel = dir * P.speed
	if dir != Vector2.ZERO:
		face = dir
	var was := pos
	pos = (pos + vel * Config.STEP).clamp(Config.FIELD.position, Config.FIELD.end)
	walked += pos.distance_to(was)


## The way an InputFrame steers: a pushed stick at full speed whichever way it points, else the direction keys (two
## at once go diagonally, opposite keys cancel). A unit vector, or zero when nothing steers.
static func heading(inp) -> Vector2:
	if inp.stick >= 0:
		return Vector2.from_angle(TAU * inp.stick / Config.STICK_DIRECTIONS)
	return Vector2(
		(1.0 if inp.is_held("right") else 0.0) - (1.0 if inp.is_held("left") else 0.0),
		(1.0 if inp.is_held("down") else 0.0) - (1.0 if inp.is_held("up") else 0.0)).normalized()
