## Numbers the whole simulation agrees on. Tuning values live here or in these tables, never inline in logic (N1).
## Top-down: x right, y down. The whole field is on screen at once. Positions are where feet touch the ground.
## Times of actions are whole steps (1/60 s), so a motion's frames line up with them exactly: the steps that match a
## drawing's frame lengths (src/art/sprites.gd MD_TIMING, DOK_TIMING) are held to them by A3 (Painter.problems()).
extends RefCounted

const STEP := 1.0 / 60.0 # the fixed simulation step, in seconds (D5: project.godot runs physics at 60 Hz)
const VIEW := Vector2(960.0, 540.0) # the screen, in game pixels; project.godot's viewport must match (V1)
const FIELD := Rect2(24.0, 48.0, 912.0, 484.0) # where feet can go: a 40x44 body stays on screen

## Every action the game knows (docs/CONCEPT.md, 조작). Pause is answered outside the world (src/main.gd stops stepping).
const ACTIONS := ["left", "right", "up", "down", "attack", "skill", "dodge", "pause"]

## How many ways a stick can steer (InputFrame.stick): enough that a thumb or a pad stick feels free, few enough that
## the direction is a whole number the replay holds exactly.
const STICK_DIRECTIONS := 64

## The swordsman. speed: see docs/DECISIONS.md (stage 1): 2.7 body heights a second, twice a dokkaebi's.
## invuln: steps after a hit before the next can land. hurt: steps he staggers (the hit motion: 3+6+8), pushed back
## at knock px/s, slowing to nothing.
const PLAYER := {
	"start": Vector2(480.0, 300.0), "speed": 120.0, "radius": 10.0, "hp": 5,
	"invuln": 60, "hurt": 17, "knock": 150.0,
}

## The main attack: a half circle in front, toward PLAYER.aim. Steps: the motion is 43 long (attack 5+9+2+3+4+6+6+8);
## the blade cuts from hit_from to hit_until (the smear and the cut, frames 2 and 3); he is rooted until lock (the
## follow-through, through frame 4), after which walking ends the motion; a held or pressed attack starts the next at
## ready. reach: from his feet to the edge of the cut; half_arc: radians each side of the aim. push: knockback px/s.
const SLASH := {
	"steps": 43, "hit_from": 14, "hit_until": 19, "lock": 23, "ready": 30,
	"reach": 44.0, "half_arc": PI / 2.0, "damage": 1, "push": 220.0,
}

## The weak auto-aim (docs/CONCEPT.md, 조작): the nearest enemy within range px and cone radians of the facing pulls
## the aim toward it by at most bend radians. The dash looks farther (dash_range).
const AIM := { "range": 110.0, "dash_range": 170.0, "cone": deg_to_rad(50.0), "bend": deg_to_rad(25.0) }

## 발도 돌진, the skill: crouch for windup steps, rush for move steps at speed (unhurt while rushing), cutting every
## enemy within radius of him once for damage, then rise for recover steps (dash 8, 3+6, 4+8). cooldown: steps from
## its start until the next.
const DASH := {
	"windup": 8, "move": 9, "recover": 12, "speed": 420.0, "radius": 20.0, "damage": 2, "push": 260.0,
	"cooldown": 180,
}

## The roll: slides from step slide_from to slide_until at speed, unhurt until invuln; 26 steps in all (3+3+5+5+4+6).
## cooldown: steps from its start until the next (about 1.5 s, docs/CONCEPT.md).
const ROLL := {
	"steps": 26, "slide_from": 3, "slide_until": 16, "speed": 330.0, "invuln": 18, "cooldown": 90,
}

## The dokkaebi. It walks at speed toward the swordsman; within reach (from its feet to his) it raises the club.
## attack: 43 steps (8+14+2+6+5+8); the club lands at telegraph (0.4 s: docs/CONCEPT.md, the ground warning shows until
## then) on a circle smash_radius around smash_ahead px in front of it, fixed when it raised the club. Then it waits
## cooldown steps. A blow staggers it for stagger steps (its attack is broken), pushed back. At flee_at hp or less it
## runs from him at flee_speed for flee steps, then comes back. Enemies keep apart px between feet: one closer is
## pushed off at apart_push px/s for each pixel too close.
const DOKKAEBI := {
	"hp": 3, "speed": 60.0, "radius": 11.0, "reach": 34.0,
	"attack": 43, "telegraph": 24, "smash_ahead": 18.0, "smash_radius": 20.0, "damage": 1, "cooldown": 50,
	"stagger": 15, "flee_at": 1, "flee": 240, "flee_speed": 78.0, "apart": 22.0, "apart_push": 4.0,
}

## One segment's wave (docs/CONCEPT.md, 원정의 구조: 1.5 to 2 minutes). Dokkaebi come from the field's edges at
## times drawn from the seed: the first at first s, then gaps from gap_start s shrinking to gap_end s by the end,
## each stretched or shortened by up to jitter of itself. No more than alive_most are on the field: a due one waits.
## None come after length s; the segment is over ("clear") once those that came are all down.
const WAVE := {
	"length": 105.0, "first": 1.5, "gap_start": 4.5, "gap_end": 1.8, "jitter": 0.3, "alive_most": 7, "edge": 12.0,
}

## Hit-stop: the world stands still for this many steps when a blow lands (hit), when it kills (kill) and when the
## swordsman is hit (hurt). Presses during it are kept for the step after.
const FREEZE := { "hit": 3, "kill": 4, "hurt": 5 }
