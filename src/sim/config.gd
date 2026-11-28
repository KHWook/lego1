## Numbers the whole simulation agrees on. Tuning values live here or in these tables, never inline in logic (N1).
## Top-down: x right, y down. The whole field is on screen at once.
extends RefCounted

const STEP := 1.0 / 60.0 # the fixed simulation step, in seconds (D5: project.godot runs physics at 60 Hz)
const VIEW := Vector2(960.0, 540.0) # the screen, in game pixels; project.godot's viewport must match (V1)
const FIELD := Rect2(24.0, 48.0, 912.0, 484.0) # where the player's feet can go: a 40x44 body stays on screen

## Every action the game knows (docs/CONCEPT.md, 조작). Stage 0 only walks: attack, skill and dodge reach the world
## in the InputFrame and nothing answers them yet; pause is answered outside the world (src/main.gd stops stepping).
const ACTIONS := ["left", "right", "up", "down", "attack", "skill", "dodge", "pause"]

## How many ways a stick can steer (InputFrame.stick): enough that a thumb or a pad stick feels free, few enough that
## the direction is a whole number the replay holds exactly.
const STICK_DIRECTIONS := 64

## The swordsman. pos is the middle of its feet. speed is twice era-game's 80 at twice its resolution, so it crosses
## the same share of the screen a second; stage 1 tunes it with the fight.
const PLAYER := {
	"start": Vector2(480.0, 300.0), "speed": 160.0, "radius": 10.0,
}
