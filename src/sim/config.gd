## Numbers the whole simulation agrees on. Tuning values live here or in these tables, never inline in logic (N1).
## Top-down: x right, y down. The whole field is on screen at once. Positions are where feet touch the ground.
## Times of actions are whole steps (1/60 s), so a motion's frames line up with them exactly: the base skills' steps
## match their drawings' frame lengths (src/art/sprites.gd *_TIMING), held to them by A3 (Painter.problems()).
## Skills are assembled from parts (src/sim/skill.gd): CHARACTERS (what the skill does) × FORMS (the shape gear
## gives it) × SPIRITS (element and effect), with OPTIONS on the gear and TRAITS on the spirit. No code per combo.
extends RefCounted

const STEP := 1.0 / 60.0 # the fixed simulation step, in seconds (D5: project.godot runs physics at 60 Hz)
const VIEW := Vector2(960.0, 540.0) # the screen, in game pixels; project.godot's viewport must match (V1)
const FIELD := Rect2(24.0, 48.0, 912.0, 484.0) # where feet can go: a 40x44 body stays on screen

## Every action the game knows (docs/CONCEPT.md, 조작). Pause is answered outside the world (src/main.gd stops stepping).
const ACTIONS := ["left", "right", "up", "down", "attack", "skill", "dodge", "pause"]

## How many ways a stick can steer (InputFrame.stick): enough that a thumb or a pad stick feels free, few enough that
## the direction is a whole number the replay holds exactly.
const STICK_DIRECTIONS := 64

## The one he plays. speed: see docs/DECISIONS.md (stage 1): 2.7 body heights a second, twice a dokkaebi's.
## invuln: steps after a hit before the next can land. hurt: steps he staggers (the hit motion: 3+6+8), pushed back
## at knock px/s, slowing to nothing. All three characters share these until they get their own.
const PLAYER := {
	"start": Vector2(480.0, 300.0), "speed": 120.0, "radius": 10.0, "hp": 5,
	"invuln": 60, "hurt": 17, "knock": 150.0,
}

## The weak auto-aim (docs/CONCEPT.md, 조작): the nearest enemy within a skill's aim_range px and cone radians of the
## facing pulls the aim toward it by at most bend radians.
const AIM := { "cone": deg_to_rad(50.0), "bend": deg_to_rad(25.0) }

## The three characters and their two skills in basic form (docs/CONCEPT.md, 장비 형태 × 캐릭터): the verb.
## Every skill: kind (what runs it: "melee", "rush", "shot", "rain", "seal"), steps (its motion), and for the main
## attack lock (rooted until then; walking after it ends the motion) and ready (a held attack starts the next then);
## for the skill cooldown (steps from its start). damage is a blow's, push its knockback px/s. aim_range: how far the
## auto-aim looks. art and motion name the drawings (Painter): the swordsman's skill is drawn as "dash".
## melee: sweeps, each { from, until (the steps it cuts), angle (off the aim), reach (px from his feet), half_arc,
##   share (of damage) }; each sweep cuts each enemy once.
## rush: crouch windup steps, then dashes times: rush move steps at speed (unhurt), cutting what comes within radius,
##   gap steps between dashes (he may steer); rise recover steps. burst: a circle cut where the last dash ends.
## shot: at fire, count shots spread radians apart fly at speed for range px, radius wide. A shot that is not pierce
##   stops at the first enemy; on stopping (or at the end of its range) it bursts burst px round for burst_damage
##   (not again on the one it hit). A pierce shot goes through everything for damage each and bursts end_burst px
##   for end_damage at the end of its range.
## rain: at fire, count marks fall on the nearest enemies within reach (or ahead of him), radius px, landing delay
##   steps later for damage; thorns: steps a stuck patch stays, cutting thorn_damage every tick steps.
## seal: at fire, count seals are laid (a circle radius px on the nearest enemy within reach, or ahead; "band": a strip
##   length by width from him along the aim) that last duration steps and cut damage every tick steps.
## pierce (any kind): ignores hardness (ENEMIES hard).
const CHARACTERS := {
	"swordsman": {
		"name": "검객", "art": "md_swordsman", "skill_motion": "dash",
		"main": { "kind": "melee", "steps": 43, "lock": 23, "ready": 30, "damage": 1.0, "push": 220.0, "aim_range": 110.0,
			"sweeps": [{ "from": 14, "until": 19, "angle": 0.0, "reach": 44.0, "half_arc": PI / 2.0, "share": 1.0 }] },
		"skill": { "kind": "rush", "steps": 29, "windup": 8, "move": 9, "gap": 0, "dashes": 1, "recover": 12,
			"speed": 420.0, "radius": 20.0, "damage": 2.0, "push": 260.0, "cooldown": 180, "aim_range": 170.0,
			"burst": 0.0, "burst_damage": 0.0 },
	},
	"archer": {
		"name": "궁수", "art": "ar", "skill_motion": "skill",
		"main": { "kind": "shot", "steps": 48, "fire": 27, "lock": 31, "ready": 36, "damage": 1.2, "push": 120.0,
			"aim_range": 260.0, "count": 1, "spread": 0.0, "speed": 360.0, "range": 300.0, "radius": 4.0,
			"burst": 0.0, "burst_damage": 0.0, "end_burst": 0.0, "end_damage": 0.0 },
		"skill": { "kind": "rain", "steps": 33, "fire": 18, "cooldown": 240, "damage": 2.0, "push": 60.0,
			"aim_range": 260.0, "reach": 260.0, "count": 1, "radius": 36.0, "delay": 30, "ahead": 120.0,
			"thorns": 0, "thorn_damage": 0.0, "tick": 30 },
	},
	"dosa": {
		"name": "도사", "art": "do", "skill_motion": "skill",
		"main": { "kind": "shot", "steps": 43, "fire": 16, "lock": 23, "ready": 32, "damage": 1.0, "push": 160.0,
			"aim_range": 220.0, "count": 1, "spread": 0.0, "speed": 150.0, "range": 260.0, "radius": 6.0,
			"burst": 26.0, "burst_damage": 1.0, "end_burst": 0.0, "end_damage": 0.0 },
		"skill": { "kind": "seal", "steps": 34, "fire": 18, "cooldown": 360, "damage": 0.6, "push": 0.0,
			"aim_range": 200.0, "reach": 200.0, "count": 1, "shape": "circle", "radius": 36.0, "ahead": 80.0,
			"length": 0.0, "width": 0.0, "duration": 240, "tick": 30 },
	},
}

## The steps of a skill that a speed change stretches or squeezes (FORMS time, OPTIONS light).
const TIMED := ["steps", "fire", "lock", "ready", "windup", "recover"]

## The four gear pieces (docs/CONCEPT.md, 장비 4): any character can wear any; each gives its slot a form.
const GEAR := {
	"fan": { "name": "큰부채", "form": "wide" },
	"norigae": { "name": "삼작노리개", "form": "multi" },
	"knife": { "name": "은장도", "form": "pierce" },
	"bell": { "name": "방울", "form": "fast" },
}

## The 12 cells (docs/CONCEPT.md, 장비 형태 × 캐릭터): how each form reads for each character's two skills, as data
## laid over the basic skill (Skill.assemble): time (a factor on TIMED steps and sweeps), mul (factors), set (values).
## Common rules (장비 형태: 공통 규칙): wide ~1.6x area, 20% slower; multi 3 parts at 45-60% each; pierce goes
## through and ignores hardness, narrower; fast ~1.6x as often, 35% less a blow.
const FORMS := {
	"wide": {
		"name": "넓게",
		"swordsman": {
			"main": { "time": 1.25, "set": { "sweeps": [{ "from": 18, "until": 24, "angle": 0.0, "reach": 44.0, "half_arc": deg_to_rad(150.0), "share": 1.0 }] } }, # the cut at its time x1.25
			"skill": { "set": { "burst": 56.0, "burst_damage": 1.5 }, "mul": { "cooldown": 1.25 } },
		},
		"archer": {
			"main": { "time": 1.25, "set": { "burst": 22.0, "burst_damage": 0.6 } },
			"skill": { "mul": { "radius": 1.26, "cooldown": 1.25 } },
		},
		"dosa": {
			"main": { "mul": { "burst": 1.7, "speed": 0.75 } },
			"skill": { "mul": { "radius": 1.26, "cooldown": 1.25 } },
		},
	},
	"multi": {
		"name": "여러 갈래",
		"swordsman": {
			"main": { "set": { "steps": 58, "lock": 44, "ready": 46, "sweeps": [
				{ "from": 14, "until": 19, "angle": deg_to_rad(-45.0), "reach": 44.0, "half_arc": deg_to_rad(55.0), "share": 0.55 },
				{ "from": 26, "until": 31, "angle": deg_to_rad(45.0), "reach": 44.0, "half_arc": deg_to_rad(55.0), "share": 0.55 },
				{ "from": 38, "until": 42, "angle": 0.0, "reach": 60.0, "half_arc": deg_to_rad(18.0), "share": 0.6 }] } },
			"skill": { "set": { "dashes": 3, "move": 5, "gap": 8 }, "mul": { "damage": 0.55 } },
		},
		"archer": {
			"main": { "set": { "count": 3, "spread": deg_to_rad(15.0) }, "mul": { "damage": 0.5 } },
			"skill": { "set": { "count": 3 }, "mul": { "radius": 0.6, "damage": 0.55 } },
		},
		"dosa": {
			"main": { "set": { "count": 3, "spread": deg_to_rad(18.0) }, "mul": { "burst_damage": 0.5, "damage": 0.5 } },
			"skill": { "set": { "count": 3 }, "mul": { "radius": 0.6, "damage": 0.5 } },
		},
	},
	"pierce": {
		"name": "꿰뚫기",
		"swordsman": {
			"main": { "set": { "pierce": true, "sweeps": [{ "from": 14, "until": 19, "angle": 0.0, "reach": 88.0, "half_arc": deg_to_rad(16.0), "share": 1.0 }] } },
			"skill": { "set": { "pierce": true, "move": 18 } },
		},
		"archer": {
			"main": { "set": { "pierce": true }, "mul": { "range": 1.5 } },
			"skill": { "set": { "pierce": true, "thorns": 180, "thorn_damage": 0.3 }, "mul": { "radius": 0.8 } },
		},
		"dosa": {
			"main": { "set": { "pierce": true, "burst": 0.0, "burst_damage": 0.0, "end_burst": 34.0, "end_damage": 1.0, "damage": 0.4 } },
			"skill": { "set": { "pierce": true, "shape": "band", "length": 160.0, "width": 28.0 } },
		},
	},
	"fast": {
		"name": "빠르게",
		"swordsman": {
			"main": { "time": 0.625, "mul": { "damage": 0.65, "reach": 0.9 } },
			"skill": { "mul": { "cooldown": 0.5, "damage": 0.65 }, "set": { "move": 5 } },
		},
		"archer": {
			"main": { "time": 0.625, "mul": { "damage": 0.65 } },
			"skill": { "mul": { "cooldown": 0.5, "radius": 0.8, "damage": 0.65 } },
		},
		"dosa": {
			"main": { "time": 0.625, "mul": { "damage": 0.65, "burst_damage": 0.65, "burst": 0.8, "speed": 1.6 } },
			"skill": { "mul": { "duration": 0.5, "tick": 0.5 } },
		},
	},
}

## The four spirits (docs/CONCEPT.md, 정령 4). element: for 상극 (BEATS). Each effect's numbers are at level 1;
## LEVELS scales them. fire: each blow adds a burn stack (at most stacks), every stack burning dps a second for time
## steps (a new stack renews them). water: slows by slow (at most slow_most) for time steps; freeze_hits blows while
## slowed freeze it still for freeze steps. wood: pushes push px/s harder, and quickens him by haste for haste_time
## steps. metal: chains share of the blow to the nearest other enemy within range px, jumps times.
const SPIRITS := {
	"fire": { "name": "화", "element": "fire", "color": Color("#ff7a3a"), "dps": 0.25, "stacks": 5, "time": 180 },
	"water": { "name": "수", "element": "water", "color": Color("#5ab8ff"), "slow": 0.3, "slow_most": 0.7, "time": 120,
		"freeze_hits": 3, "freeze": 60 },
	"wood": { "name": "목", "element": "wood", "color": Color("#7ad46a"), "push": 140.0, "haste": 0.1, "haste_time": 120 },
	"metal": { "name": "금", "element": "metal", "color": Color("#e8e2c8"), "share": 0.4, "jumps": 1, "range": 70.0 },
}
## Spirit levels (정령 레벨과 개성): effect strength and base damage. Level 3 opens with the old dosa (stage 4).
const LEVELS := { 1: { "strength": 1.0, "damage": 1.0 }, 2: { "strength": 1.5, "damage": 1.1 }, 3: { "strength": 2.0, "damage": 1.2 } }
## 오행 상극: which element each element beats.
const BEATS := { "water": "fire", "fire": "metal", "metal": "wood", "wood": "earth", "earth": "water" }

## The 12 traits (정령 레벨과 개성). spirit: the one it belongs to, "" for any.
const TRAITS := {
	"lasting": { "name": "끈질김", "spirit": "", "time": 1.5 }, # its effects last longer
	"spread": { "name": "번짐", "spirit": "", "range": 80.0 }, # an affected enemy's effects pass on when it dies
	"hunter": { "name": "상극사냥", "spirit": "", "damage": 1.25 }, # more damage to an enemy its element beats
	"support": { "name": "뒷받침", "spirit": "", "strength": 1.4 }, # stronger in the skill slot
	"ember": { "name": "불씨터짐", "spirit": "fire", "radius": 30.0, "damage": 0.6 }, # a burning enemy bursts on death
	"charcoal": { "name": "숯불", "spirit": "fire", "stacks": 2 }, # burn stacks higher
	"frostbreak": { "name": "서리깨짐", "spirit": "water", "radius": 50.0 }, # a thawing enemy slows those round it
	"deep": { "name": "깊은물", "spirit": "water", "slow": 1.5 }, # slows harder
	"root": { "name": "뿌리", "spirit": "wood", "root": 40 }, # holds in place instead of pushing
	"forest": { "name": "숲기운", "spirit": "wood", "kills": 4 }, # every kills kills heals 1
	"magnet": { "name": "자석", "spirit": "metal", "pull": 12.0 }, # a chain pulls its target in
	"clang": { "name": "쇳소리", "spirit": "metal", "jumps": 1 }, # a chain jumps once more
}

## The 8 gear options (장비 무작위 옵션), each low to high by grade (하 0, 중 0.5, 상 1). key: what it changes.
const OPTIONS := {
	"sharp": { "name": "날카로움", "low": 0.10, "high": 0.20 }, # damage +
	"light": { "name": "가벼움", "low": 0.10, "high": 0.15 }, # attack speed +
	"long": { "name": "긴손", "low": 0.10, "high": 0.20 }, # reach and range +
	"breath": { "name": "짧은숨", "low": 0.10, "high": 0.20 }, # cooldown -
	"vital": { "name": "급소", "low": 0.08, "high": 0.15, "crit": 1.5 }, # crit chance, crits do crit times
	"finish": { "name": "마무리", "low": 0.20, "high": 0.30, "below": 0.5 }, # damage + to enemies at or below half hp
	"step": { "name": "발걸음", "low": 0.05, "high": 0.10 }, # his speed +
	"vigor": { "name": "생기", "low": 1.0, "high": 2.0 }, # hp healed per kill
}
const GRADES := { "하": 0.0, "중": 0.5, "상": 1.0, "low": 0.0, "mid": 0.5, "high": 1.0 }

## Resonances (공명, stage 5): a named skill for one character + gear + spirit. Each will be keyed
## "character/gear/spirit" and hold the same { time, mul, set } as a FORMS cell, laid over the basic reading. None yet.
const RESONANCES := {}

## The roll: slides from step slide_from to slide_until at speed, unhurt until invuln; 26 steps in all (3+3+5+5+4+6).
## cooldown: steps from its start until the next (about 1.5 s, docs/CONCEPT.md).
const ROLL := {
	"steps": 26, "slide_from": 3, "slide_until": 16, "speed": 330.0, "invuln": 18, "cooldown": 90,
}

## The enemies. Each walks at speed toward him; within reach it raises its weapon. attack: 43 steps (8+14+2+6+5+8);
## the blow lands at telegraph (0.4 s: docs/CONCEPT.md, the ground warning shows until then) on a circle smash_radius
## around smash_ahead px in front of it, fixed when it raised it. Then it waits cooldown steps. A blow before the
## warning shows staggers it for stagger steps and breaks its attack; once the warning shows the attack goes through
## (docs/CONCEPT.md, 자는 동안 정한 것). At flee_at hp or less it runs at flee_speed for flee steps, then comes back.
## Enemies keep apart px between feet: one closer is pushed off at apart_push px/s for each pixel too close.
## hard: the share of damage that gets through (1 = all); pierce ignores it. element: for 상극 (BEATS).
## The bulgasari is a test enemy for hardness (its drawing comes with 쇠부리터, stage 5; drawn as a grey dokkaebi).
const ENEMIES := {
	"dokkaebi": {
		"hp": 3.0, "speed": 60.0, "radius": 11.0, "reach": 34.0, "hard": 1.0, "element": "",
		"attack": 43, "telegraph": 24, "smash_ahead": 18.0, "smash_radius": 20.0, "damage": 1, "cooldown": 50,
		"stagger": 15, "flee_at": 1.0, "flee": 240, "flee_speed": 78.0, "apart": 22.0, "apart_push": 4.0,
	},
	"bulgasari": {
		"hp": 6.0, "speed": 35.0, "radius": 13.0, "reach": 36.0, "hard": 0.5, "element": "metal",
		"attack": 43, "telegraph": 24, "smash_ahead": 20.0, "smash_radius": 22.0, "damage": 1, "cooldown": 70,
		"stagger": 10, "flee_at": 0.0, "flee": 0, "flee_speed": 0.0, "apart": 26.0, "apart_push": 4.0,
	},
}
const DOKKAEBI := ENEMIES.dokkaebi

## One segment's wave (docs/CONCEPT.md, 원정의 구조: 1.5 to 2 minutes). Dokkaebi come from the field's edges at
## times drawn from the seed: the first at first s, then gaps from gap_start s shrinking to gap_end s by the end,
## each stretched or shortened by up to jitter of itself. No more than alive_most are on the field: a due one waits.
## None come after length s; the segment is over ("clear") once those that came are all down.
const WAVE := {
	"length": 105.0, "first": 1.5, "gap_start": 4.5, "gap_end": 1.8, "jitter": 0.3, "alive_most": 7, "edge": 12.0,
}

## Hit-stop: the world stands still for this many steps when a blow lands (hit), when it kills (kill) and when he is
## hit (hurt). Presses during it are kept for the step after. Damage over time (burn, seals, thorns) does not stop it.
const FREEZE := { "hit": 3, "kill": 4, "hurt": 5 }
