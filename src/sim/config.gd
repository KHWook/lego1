## Numbers the whole simulation agrees on. Tuning values live here or in these tables, never inline in logic (N1).
## Top-down: x right, y down. The whole field is on screen at once. Positions are where feet touch the ground.
## Times of actions are whole steps (1/60 s), so a motion's frames line up with them exactly: the base skills' steps
## match their drawings' frame lengths (src/art/sprites.gd *_TIMING), held to them by A3 (Painter.problems()).
## Skills are assembled from parts (src/sim/skill.gd): CHARACTERS (what the skill does) × FORMS (the shape gear
## gives it) × SPIRITS (element and effect), with OPTIONS on the gear and TRAITS on the spirit. No code per combo.
extends RefCounted

const STEP := 1.0 / 60.0 # the fixed simulation step, in seconds (D5: project.godot runs physics at 60 Hz)
const VIEW := Vector2(960.0, 540.0) # the screen, in game pixels; project.godot's viewport must match (V1)
const FIELD := Rect2(24.0, 48.0, 912.0, 484.0) # where feet can go: a 40x50 body (feet at 48) stays on screen

## Every action the game knows (docs/CONCEPT.md, 조작), and the card offer's (pick_N takes card N, reroll draws again).
## Pause is answered outside the world (src/main.gd stops stepping).
const ACTIONS := ["left", "right", "up", "down", "attack", "skill", "dodge", "pause", "pick_1", "pick_2", "pick_3", "reroll"]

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
##   for end_damage at the end of its range; touch_burst: a pierce shot also bursts that wide (for damage) on each it
##   passes, sparing the one it hit.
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
			"burst": 0.0, "burst_damage": 0.0, "end_burst": 0.0, "end_damage": 0.0, "touch_burst": 0.0 },
		"skill": { "kind": "rain", "steps": 33, "fire": 18, "cooldown": 240, "damage": 2.0, "push": 60.0,
			"aim_range": 260.0, "reach": 260.0, "count": 1, "radius": 36.0, "delay": 30, "ahead": 120.0,
			"thorns": 0, "thorn_damage": 0.0, "tick": 30 },
	},
	"dosa": {
		"name": "도사", "art": "do", "skill_motion": "skill",
		"main": { "kind": "shot", "steps": 43, "fire": 16, "lock": 23, "ready": 32, "damage": 1.0, "push": 160.0,
			"aim_range": 220.0, "count": 1, "spread": 0.0, "speed": 150.0, "range": 260.0, "radius": 6.0,
			"burst": 26.0, "burst_damage": 1.0, "end_burst": 0.0, "end_damage": 0.0, "touch_burst": 0.0 },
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
			"skill": { "set": { "burst": 56.0, "burst_damage": 0.9 }, "mul": { "cooldown": 1.25 } },
		},
		"archer": {
			"main": { "time": 1.25, "set": { "burst": 22.0, "burst_damage": 0.6 } },
			"skill": { "mul": { "radius": 1.26, "cooldown": 1.25 } },
		},
		"dosa": {
			"main": { "time": 1.25, "mul": { "burst": 1.7, "speed": 0.75 } },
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
			"skill": { "set": { "count": 3 }, "mul": { "radius": 0.6, "damage": 0.45, "cooldown": 1.25 } },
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
			"main": { "set": { "pierce": true }, "mul": { "range": 1.25, "damage": 0.65 } }, # a cost (자는 동안 정한 것; 4단계 0.8 -> 0.65)
			"skill": { "set": { "pierce": true, "thorns": 120, "thorn_damage": 0.08 }, "mul": { "radius": 0.8 } },
		},
		"dosa": {
			"main": { "set": { "pierce": true, "burst": 0.0, "burst_damage": 0.0, "end_burst": 34.0, "end_damage": 1.0, "damage": 0.6, "touch_burst": 0.0 } }, # more on each it passes (자는 동안 정한 것: 0.4 -> 0.6)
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
	"vigor": { "name": "생기", "low": 8.0, "high": 4.0 }, # heals 1 every this many kills (하 8, 중 6, 상 4)
}
const GRADES := { "하": 0.0, "중": 0.5, "상": 1.0, "low": 0.0, "mid": 0.5, "high": 1.0 }

## Resonances (docs/CONCEPT.md, 공명 6): a named skill for one character + gear + spirit in one slot, keyed
## "character/gear/spirit". Each holds the same { time, mul, set } as a FORMS cell, laid over the basic reading
## (Skill.assemble), and its slot ("main" or "skill"). What its set's own keys do (World, Player):
## fire_trail: each sweep leaves a burning patch (radius, steps, damage) where it cut; blade: each sweep also flies as
## a piercing blade (speed, range, share of the blow); net: the arrows of one volley are joined by metal, and an
## enemy between two of them takes net_share of a blow once; ice_pierce: an arrow freezes what it goes through (an
## elite or a boss only slows) and bursts ice (radius, share) at the last one; pull: a seal draws enemies to its middle
## at this many px/s; and 불비 turns the dosa's charm into falling fire (a rain).
const RESONANCES := {
	"swordsman/fan/fire": { "name": "들불", "slot": "main", "text": "벤 자리에 불길이 남는다",
		"set": { "fire_trail": { "radius": 28.0, "steps": 120, "tick": 20, "damage": 0.1 } } },
	"swordsman/bell/wood": { "name": "솔바람 검", "slot": "main", "text": "베기가 바람 칼날로 날아간다",
		"set": { "blade": { "speed": 320.0, "range": 200.0, "radius": 10.0, "share": 0.5 } } },
	"archer/norigae/metal": { "name": "쇠그물", "slot": "main", "text": "갈래 화살 사이를 쇠 기운이 줄로 잇는다",
		"set": { "net": { "share": 0.25, "width": 10.0 } } },
	"archer/knife/water": { "name": "얼음살", "slot": "main", "text": "꿰뚫린 적이 얼고, 마지막 적에서 얼음이 터진다",
		"set": { "ice_pierce": { "freeze": 30, "radius": 32.0, "share": 0.35 } } },
	"dosa/fan/water": { "name": "소용돌이", "slot": "skill", "text": "부적진이 적을 가운데로 끌어당긴다",
		"set": { "pull": 50.0 } },
	"dosa/norigae/fire": { "name": "불비", "slot": "main", "text": "부적 대신 불덩이가 여러 개 떨어진다",
		"set": { "kind": "rain", "count": 2, "radius": 22.0, "delay": 20, "reach": 220.0, "ahead": 100.0, "damage": 0.3,
			"thorns": 0, "thorn_damage": 0.0, "tick": 30, "fireball": true } },
}
## Co-op resonances (협동 공명 3): the main character + the support character, keyed "main/support". cover: the
## support goes first for what the main one last cut; mark: an arrow that hits lays a small seal under the enemy
## (radius, steps, tick, damage; once every again steps per enemy); guard: the support keeps close and pushes harder.
const COOPS := {
	"swordsman/archer": { "name": "엄호", "text": "검객이 벤 적을 궁수가 먼저 노린다", "cover": true },
	"archer/dosa": { "name": "표적 부적", "text": "궁수가 맞힌 적 발밑에 작은 부적진이 깔린다",
		"mark": { "radius": 20.0, "steps": 90, "tick": 30, "damage": 0.25, "again": 90 } },
	"dosa/swordsman": { "name": "호위", "text": "검객이 도사 곁을 지키며 적을 밀어낸다", "guard": { "near": 40.0, "push": 2.0 } },
}

## The support character (docs/CONCEPT.md, 보조 캐릭터): one slot (its main attack) with one gear piece and no spirit,
## used by itself (src/sim/ally.gd). hp: what it can take; down: steps it lies after falling (든든한 동료: steady); it
## keeps within follow px of him, starts follow_from px off, and looks for enemies within look px of him.
const SUPPORT := { "hp": 3, "down": 900, "follow": 90.0, "look": 220.0, "start": Vector2(-30.0, 10.0) }

## The roll: slides from step slide_from to slide_until at speed, unhurt until invuln; 26 steps in all (3+3+5+5+4+6).
## cooldown: steps from its start until the next (about 1.5 s, docs/CONCEPT.md).
const ROLL := {
	"steps": 26, "slide_from": 3, "slide_until": 16, "speed": 330.0, "invuln": 18, "cooldown": 90,
}

## An enemy's radius is share of half the width of the body it is drawn with (the mean of its front and its side at
## rest), give or take slack px: tools/walk_test.gd's _bodies holds every row to it, so a redrawn body asks for its
## radius again. The radius is the circle at its feet: a taller drawing does not widen it.
const BODY := { "share": 0.8, "slack": 3.0 }

## The enemies (docs/CONCEPT.md, 요괴 15종). Each moves by move: "walk" up to him until reach px, "keep" (stays
## about keep px off and throws), "float" (drifts at him). art and ways name its drawings (Painter): 4 ways from three
## views, or 8 from five. armor: an elite or a boss, which never staggers and which ice only slows (자는 동안 정한 것).
## hard: the share of damage that gets through (1 = all); pierce ignores it. element: for 상극 and the place's
## affinity (PLACES). A blow before an attack's warning shows staggers a plain one for stagger steps and breaks it
## off; once the warning shows the attack goes through. At flee_at hp or less a plain one runs at flee_speed for flee
## steps. Enemies keep apart px between feet, pushed off at apart_push px/s for each pixel too close.
## attacks: what it does, tried each time it is ready (a random one among those that fit, drawn from the world's
## rng); each: do (how it hurts: "smash" a circle ahead, "burst" a circle round itself and it is gone, "throw" a coal
## that lands where he stood, "ring" a ring round itself, "charge" a rush along a line, "pillars" circles round
## itself, "summon" calls packs of 도깨비불), motion (its drawing), steps, telegraph (the steps the ground warning
## shows before the blow: 0.4 s for the plain ones, longer for elites, at least 0.8 s for a boss; pre: steps a boss
## holds still before its drawn wind-up, so its warning is long enough), within (it starts it only this near him) and
## beyond (and no nearer: a charge needs room to be seen coming), cooldown (steps before the same attack again), below
## (only at or below this share of its hp), damage
## (to him), and the shape's numbers: ahead, radius, inner (share of radius a ring leaves empty), length, width,
## count. A charge rushes move steps from telegraph on along its warning (its length in those steps) and leaves a
## fire trail; trail and burn are steps a burning patch stays on the ground (hurting him while he stands in it).
const ENEMIES := {
	"dokkaebi": {
		"name": "도깨비", "art": "dokkaebi", "ways": 4, "hp": 3.0, "speed": 60.0, "radius": 11.0, "hard": 1.0, "element": "",
		"armor": false, "move": "walk", "reach": 34.0, "keep": 0.0, "cooldown": 50, "stagger": 15, "flee_at": 1.0,
		"flee": 240, "flee_speed": 78.0, "apart": 22.0, "apart_push": 4.0,
		"attacks": [{ "id": "smash", "do": "smash", "motion": "attack", "steps": 43, "telegraph": 24, "within": 34.0,
			"cooldown": 0, "damage": 1, "ahead": 18.0, "radius": 20.0 }],
	},
	"bul": {
		"name": "도깨비불", "art": "bul", "ways": 4, "hp": 1.0, "speed": 62.0, "radius": 7.0, "hard": 1.0, "element": "fire",
		"armor": false, "move": "float", "reach": 20.0, "keep": 0.0, "cooldown": 0, "stagger": 8, "flee_at": 0.0,
		"flee": 0, "flee_speed": 0.0, "apart": 14.0, "apart_push": 3.0,
		"attacks": [{ "id": "burst", "do": "burst", "motion": "float", "steps": 24, "telegraph": 24, "within": 20.0,
			"cooldown": 0, "damage": 1, "radius": 18.0, "burn": 30 }],
	},
	"sut": {
		"name": "숯장이", "art": "sut", "ways": 4, "hp": 3.0, "speed": 50.0, "radius": 11.0, "hard": 1.0, "element": "fire",
		"armor": false, "move": "keep", "reach": 0.0, "keep": 170.0, "cooldown": 180, "stagger": 15, "flee_at": 0.0,
		"flee": 0, "flee_speed": 0.0, "apart": 22.0, "apart_push": 4.0,
		"attacks": [{ "id": "throw", "do": "throw", "motion": "attack", "steps": 44, "telegraph": 24, "within": 240.0,
			"cooldown": 0, "damage": 1, "radius": 18.0, "throw_at": 26, "flight": 36, "burn": 45 }],
	},
	"gama": {
		"name": "가마 도깨비", "art": "gama", "ways": 8, "hp": 14.0, "speed": 42.0, "radius": 18.0, "hard": 1.0, "element": "fire",
		"armor": true, "move": "walk", "reach": 60.0, "keep": 0.0, "cooldown": 90, "stagger": 0, "flee_at": 0.0,
		"flee": 0, "flee_speed": 0.0, "apart": 34.0, "apart_push": 4.0,
		"attacks": [
			{ "id": "slam", "do": "ring", "motion": "slam", "steps": 75, "telegraph": 44, "within": 80.0, "cooldown": 210,
				"damage": 1, "radius": 78.0, "inner": 0.5 },
			{ "id": "charge", "do": "charge", "motion": "charge", "steps": 62, "telegraph": 36, "within": 220.0, "beyond": 110.0, "cooldown": 330,
				"damage": 1, "length": 150.0, "width": 26.0, "move": 11, "trail": 60 },
		],
	},
	"hwama": {
		"name": "화마", "art": "hwama", "ways": 8, "hp": 85.0, "speed": 58.0, "radius": 37.0, "hard": 1.0, "element": "fire",
		"armor": true, "boss": true, "move": "walk", "reach": 110.0, "keep": 0.0, "cooldown": 30, "stagger": 0, "flee_at": 0.0,
		"flee": 0, "flee_speed": 0.0, "apart": 64.0, "apart_push": 4.0, "top": 90.0,
		"attacks": [
			{ "id": "summon", "do": "summon", "motion": "summon", "steps": 64, "telegraph": 48, "pre": 8, "within": 2000.0,
				"cooldown": 600, "below": 0.5, "damage": 0, "count": 2 },
			{ "id": "charge", "do": "charge", "motion": "charge", "steps": 77, "telegraph": 48, "pre": 18, "within": 320.0, "beyond": 120.0,
				"cooldown": 200, "damage": 1, "length": 240.0, "width": 72.0, "move": 17, "trail": 180 },
			{ "id": "pillars", "do": "pillars", "motion": "pillars", "steps": 76, "telegraph": 48, "pre": 12, "within": 150.0,
				"cooldown": 220, "damage": 1, "count": 8, "ahead": 120.0, "radius": 18.0, "burn": 30 },
		],
	},
	"bulgasari": {
		"name": "불가사리", "art": "gsr", "ways": 4, "hp": 5.0, "speed": 32.0, "radius": 13.0, "size_from": "gsr_down_idle0", "hard": 0.5, "element": "metal",
		"armor": false, "move": "walk", "reach": 36.0, "keep": 0.0, "cooldown": 70, "stagger": 10, "flee_at": 0.0,
		"flee": 0, "flee_speed": 0.0, "apart": 26.0, "apart_push": 4.0,
		"attacks": [{ "id": "roll", "do": "charge", "motion": "roll", "steps": 44, "telegraph": 24, "within": 180.0, "beyond": 50.0,
			"cooldown": 300, "damage": 1, "length": 130.0, "width": 26.0, "move": 12, "trail": 0 }],
	},
	"mul": {
		"name": "물귀신", "art": "mul", "ways": 4, "hp": 3.0, "speed": 38.0, "radius": 12.0, "hard": 1.0, "element": "water",
		"armor": false, "move": "walk", "reach": 110.0, "keep": 0.0, "cooldown": 120, "stagger": 15, "flee_at": 0.0,
		"flee": 0, "flee_speed": 0.0, "apart": 24.0, "apart_push": 4.0,
		"attacks": [{ "id": "pull", "do": "pull", "motion": "pull", "steps": 51, "telegraph": 24, "within": 140.0,
			"cooldown": 0, "damage": 1, "length": 150.0, "width": 20.0, "grab": 90, "pull": 90.0, "slow": 0.5 }],
	},
	"gsd": {
		"name": "그슨대", "art": "gsd", "ways": 4, "hp": 2.0, "speed": 45.0, "radius": 7.0, "hard": 1.0, "element": "water",
		"armor": false, "move": "float", "reach": 16.0, "keep": 0.0, "cooldown": 40, "stagger": 10, "flee_at": 0.0,
		"flee": 0, "flee_speed": 0.0, "apart": 18.0, "apart_push": 3.0,
		## it grows a stage every grow steps (three stages): radius, hp share of a stage-1's, speed, its blow's radius
		"grow": 480, "stages": [{ "radius": 7.0, "hp": 1.0, "speed": 45.0, "blow": 18.0 }, { "radius": 12.0, "hp": 2.2, "speed": 55.0, "blow": 26.0 },
			{ "radius": 18.0, "hp": 4.0, "speed": 64.0, "blow": 36.0 }],
		"attacks": [{ "id": "smash", "do": "smash", "motion": "float", "steps": 40, "telegraph": 24, "within": 20.0,
			"cooldown": 0, "damage": 1, "ahead": 0.0, "radius": 18.0 }],
	},
	"jara": {
		"name": "자라 장군", "art": "jara", "ways": 8, "hp": 22.0, "speed": 32.0, "radius": 17.0, "hard": 1.0, "element": "water",
		"armor": true, "move": "walk", "reach": 70.0, "keep": 0.0, "cooldown": 60, "stagger": 0, "flee_at": 0.0,
		"flee": 0, "flee_speed": 0.0, "apart": 34.0, "apart_push": 4.0,
		## its shell takes front blows: one that is not pierce from within shell radians of its facing does shell_damage
		## of itself; while it guards, none gets through
		"shell": deg_to_rad(70.0), "shell_damage": 0.2,
		"attacks": [
			{ "id": "guard", "do": "guard", "motion": "guard", "steps": 52, "telegraph": 8, "within": 70.0, "cooldown": 300, "damage": 0 },
			{ "id": "spit", "do": "spit", "motion": "spit", "steps": 60, "telegraph": 36, "within": 200.0, "cooldown": 150,
				"damage": 1, "length": 180.0, "width": 40.0, "push": 320.0 },
		],
	},
	"imugi": {
		"name": "이무기", "art": "imu", "ways": 8, "hp": 150.0, "speed": 70.0, "radius": 24.0, "hard": 1.0, "element": "water",
		"armor": true, "boss": true, "move": "walk", "reach": 140.0, "keep": 0.0, "cooldown": 40, "stagger": 0, "flee_at": 0.0,
		"flee": 0, "flee_speed": 0.0, "apart": 48.0, "apart_push": 4.0,
		## its body (이무기의 움직임): segments on the head's path, kept as a point every trail_px it moves (so the body
		## stays laid out when it stops), spacing points apart, each segment_radius (thinning to the tail). Its head snakes:
		## sideways by amp of its speed, a wave every wave_px it goes. It sinks and rises head first over sink steps.
		"segments": 20, "spacing": 4, "trail_px": 3.0, "segment_radius": [22.0, 16.0],
		"snake": { "amp": 0.9, "wave_px": 150.0 }, "sink": 18,
		"attacks": [
			{ "id": "dive", "do": "dive", "motion": "dive", "steps": 66, "telegraph": 48, "pre": 18, "within": 2000.0, "cooldown": 220,
				"damage": 1, "radius": 60.0 },
			{ "id": "jet", "do": "jet", "motion": "jet", "steps": 72, "telegraph": 48, "pre": 24, "within": 300.0, "cooldown": 120,
				"damage": 1, "length": 320.0, "width": 36.0 },
			{ "id": "coil", "do": "coil", "motion": "coil", "steps": 80, "telegraph": 54, "within": 220.0, "cooldown": 420,
				"damage": 1, "radius": 140.0, "inner": 0.82, "trap": 180 },
		],
	},
	"soe": {
		"name": "쇠도깨비", "art": "soe", "ways": 4, "hp": 4.0, "speed": 50.0, "radius": 12.0, "hard": 1.0, "element": "metal",
		"armor": false, "move": "keep", "reach": 0.0, "keep": 120.0, "cooldown": 210, "stagger": 15, "flee_at": 0.0,
		"flee": 0, "flee_speed": 0.0, "apart": 24.0, "apart_push": 4.0,
		"attacks": [{ "id": "spin", "do": "spin", "motion": "spin", "steps": 41, "telegraph": 24, "within": 170.0,
			"cooldown": 0, "damage": 1, "count": 5, "length": 150.0, "width": 14.0 }],
	},
	"pul": {
		"name": "풀무 귀신", "art": "pul", "ways": 8, "hp": 18.0, "speed": 40.0, "radius": 21.0, "hard": 1.0, "element": "metal",
		"armor": true, "move": "keep", "reach": 0.0, "keep": 140.0, "cooldown": 60, "stagger": 0, "flee_at": 0.0,
		"flee": 0, "flee_speed": 0.0, "apart": 30.0, "apart_push": 4.0,
		"attacks": [
			{ "id": "blow", "do": "blow", "motion": "blow", "steps": 57, "telegraph": 36, "within": 200.0, "cooldown": 160,
				"damage": 0, "radius": 170.0, "push": 380.0 },
			{ "id": "harden", "do": "harden", "motion": "harden", "steps": 50, "telegraph": 36, "within": 2000.0, "cooldown": 600,
				"damage": 0, "radius": 180.0, "harden": 360, "hard": 0.5 },
		],
	},
	"gb": {
		"name": "거대 불가사리", "art": "gb", "ways": 8, "hp": 50.0, "speed": 40.0, "radius": 38.2, "hard": 1.0, "element": "metal",
		"armor": true, "boss": true, "move": "walk", "reach": 100.0, "keep": 0.0, "cooldown": 40, "stagger": 0, "flee_at": 0.0,
		"flee": 0, "flee_speed": 0.0, "apart": 70.0, "apart_push": 4.0, "top": 60.0,
		## its armour: layers, each layer_hp of damage before the next; while any is on, damage is layer_take of itself but
		## from fire or pierce; a broken layer drops scraps it can eat to grow a layer back (eat_reach px from one).
		"layers": 3, "layer_hp": 12.0, "layer_take": 0.5, "scraps": 3, "eat_reach": 64.0,
		"attacks": [
			{ "id": "eat", "do": "eat", "motion": "eat", "steps": 30, "telegraph": 14, "within": 2000.0, "cooldown": 120, "damage": 0 },
			{ "id": "roll", "do": "charge", "motion": "roll", "steps": 70, "telegraph": 48, "pre": 12, "within": 320.0, "beyond": 100.0,
				"cooldown": 200, "damage": 1, "length": 260.0, "width": 74.0, "move": 12, "trail": 150, "trail_what": "molten" },
		],
	},
	## 저승 어귀 (stage 6). 혼: what a 저승 물든 enemy leaves; not struck within revive steps, it gets up again (World._hons).
	"hon": {
		"name": "혼", "art": "hon", "ways": 4, "hp": 0.01, "speed": 0.0, "radius": 8.0, "hard": 1.0, "element": "",
		"armor": false, "move": "walk", "reach": 9999.0, "keep": 0.0, "cooldown": 9999, "stagger": 0, "flee_at": 0.0,
		"flee": 0, "flee_speed": 0.0, "apart": 0.0, "apart_push": 0.0, "revive": 180, "revive_hp": 0.5, "attacks": [],
	},
	## 어둑시니: it grows a stage for every grow steps it stands within gaze radians of his facing, and shrinks back
	## a stage for every shrink steps it does not (stages 1-4: radius, hp share, speed, its pounce's radius and damage).
	## Its pounce warns through both raised-arm frames (0.6 s, art-6.md): longer than a plain one's (special).
	"eod": {
		"name": "어둑시니", "art": "eod", "ways": 4, "hp": 3.0, "speed": 40.0, "radius": 8.0, "hard": 1.0, "element": "",
		"armor": false, "special": true, "move": "walk", "reach": 34.0, "keep": 0.0, "cooldown": 50, "stagger": 12, "flee_at": 0.0,
		"flee": 0, "flee_speed": 0.0, "apart": 22.0, "apart_push": 4.0,
		"gaze": deg_to_rad(60.0), "grow": 120, "shrink": 90,
		"stages": [{ "radius": 8.0, "hp": 1.0, "speed": 40.0, "blow": 22.0, "damage": 1 }, { "radius": 11.0, "hp": 1.6, "speed": 48.0, "blow": 28.0, "damage": 1 },
			{ "radius": 15.0, "hp": 2.4, "speed": 56.0, "blow": 36.0, "damage": 2 }, { "radius": 20.0, "hp": 3.2, "speed": 62.0, "blow": 46.0, "damage": 2 }],
		"attacks": [{ "id": "pounce", "do": "pounce", "motion": "pounce", "steps": 40, "telegraph": 36, "within": 60.0,
			"cooldown": 0, "damage": 1, "ahead": 18.0, "radius": 22.0 }],
	},
	## 저승차사: the chain (a line; caught, he is pulled to it until he rolls), the name in its book (a mark over his
	## head; mark steps later it lands for mark_damage unless he is unhurtable then, as in a roll), and one skill of the
	## place it came through (place): 숯가마골 fire pillars, 물안개 나루 a water jet, 쇠부리터 scrap.
	"chasa": {
		"name": "저승차사", "art": "chasa", "ways": 8, "hp": 300.0, "speed": 42.0, "radius": 28.8, "hard": 1.0, "element": "",
		"armor": true, "boss": true, "move": "walk", "reach": 120.0, "keep": 0.0, "cooldown": 40, "stagger": 0, "flee_at": 0.0,
		"flee": 0, "flee_speed": 0.0, "apart": 58.0, "apart_push": 4.0, "top": 90.0,
		"attacks": [
			{ "id": "chain", "do": "chain", "motion": "chain", "steps": 79, "telegraph": 48, "pre": 12, "within": 240.0, "cooldown": 110,
				"damage": 2, "length": 250.0, "width": 18.0, "grab": 80, "pull": 120.0, "slow": 0.5 },
			{ "id": "write", "do": "write", "motion": "write", "steps": 52, "telegraph": 12, "within": 2000.0, "cooldown": 240,
				"damage": 0, "mark": 180, "mark_damage": 3, "radius": 30.0 },
			{ "id": "fire", "do": "pillars", "motion": "cast", "place": "sutgamagol", "steps": 62, "telegraph": 48, "pre": 6, "within": 160.0,
				"cooldown": 170, "damage": 2, "count": 5, "ahead": 80.0, "radius": 22.0, "burn": 40 },
			{ "id": "water", "do": "jet", "motion": "cast", "place": "mulangae", "steps": 62, "telegraph": 48, "pre": 6, "within": 300.0,
				"cooldown": 150, "damage": 2, "length": 300.0, "width": 24.0 },
			{ "id": "metal", "do": "spin", "motion": "cast", "place": "soebu", "steps": 62, "telegraph": 48, "pre": 6, "within": 200.0,
				"cooldown": 160, "damage": 2, "count": 6, "length": 170.0, "width": 14.0 },
		],
	},
}
const DOKKAEBI := ENEMIES.dokkaebi
## What ice does to an elite or a boss instead of freezing it (자는 동안 정한 것): it slows it this much for as long.
const ARMOR_ICE_SLOW := 0.6

## The places (docs/CONCEPT.md, 장소 3). strong: the element its enemies resist (damage from a skill of that spirit x
## resist); weak: the one they suffer (x suffer); "" for none. colour: its elite marker's ring. tier: its base
## difficulty (자는 동안 정한 것: 숯가마골 1, 물안개 나루 2, 쇠부리터 3; TIERS says what a tier changes). ground: the
## prefix of its ground art (<ground>_ground<depth>), decals and props its scattered drawings, fog its mist strips.
const PLACES := {
	"sutgamagol": { "name": "숯가마골", "strong": "fire", "weak": "water", "resist": 0.75, "suffer": 1.25,
		"colour": Color("#ff8a3a"), "tier": 1, "ground": "sut", "decals": ["sut_ash", "sut_coal", "sut_grass", "sut_ember", "sut_scorch"],
		"props": ["sut_woodpile", "sut_tree"], "fog": "" }, # no 숯가마 among them: only the one that answers a blow looks like one (맵 상호작용)
	"mulangae": { "name": "물안개 나루", "strong": "water", "weak": "", "resist": 0.75, "suffer": 1.25,
		"colour": Color("#6ac4ff"), "tier": 2, "ground": "naru", "decals": ["naru_reeds", "naru_plank", "naru_post", "naru_pebbles"],
		"props": [], "fog": "naru_fog" },
	"soebu": { "name": "쇠부리터", "strong": "metal", "weak": "fire", "resist": 0.75, "suffer": 1.25,
		"colour": Color("#d8dce6"), "tier": 3, "ground": "sbr", "decals": ["sbr_scrap", "sbr_crucible", "sbr_bellows"],
		"props": ["sbr_furnace"], "fog": "" },
	## 저승 어귀: the deep place every place leads to (더 깊이 가기), its own ground; its affinity is the place he came from.
	"jeo": { "name": "저승 어귀", "strong": "", "weak": "", "resist": 1.0, "suffer": 1.0,
		"colour": Color("#b8a6ff"), "tier": 4, "ground": "jeo", "decals": ["jeo_reeds", "jeo_crack", "jeo_grit"],
		"props": ["jeo_jangseung", "jeo_sotdae"], "fog": "jeo_fog" },
}
## What each tier does to a place's waves: the enemies' hp, the gaps between them (shorter is more), how many more
## can be up at once.
const TIERS := { 1: { "hp": 1.0, "gap": 0.8, "alive": 2 }, 2: { "hp": 1.4, "gap": 0.81, "alive": 2 }, 3: { "hp": 1.08, "gap": 0.78, "alive": 1 },
	4: { "hp": 1.8, "gap": 0.65, "alive": 4 } }

## One expedition (docs/CONCEPT.md, 원정의 구조): 5 segments, the last with the boss. Each segment's wave: enemies
## come from the field's edges at times drawn from the seed, the first at WAVE.first s, then gaps from gap[0] s
## shrinking to gap[1] s by length s, each stretched or shortened by up to WAVE.jitter of itself; mix: how often each
## kind comes (a 도깨비불 comes as a pack of WAVE.pack); no more than alive at once. hp: what the enemies' hp is
## multiplied by (and the place's tier on top). The elite comes at WAVE.elite_at of the wave. The last segment's boss
## comes when its wave is done. depth: the ground's palette (segments 1-3, 4, 5). A segment is over once its wave has
## come and is all down; the expedition, once the boss is.
const PLACE := "sutgamagol"
const SEGMENTS := [
	{ "depth": 0, "length": 90.0, "gap": [4.6, 2.8], "alive": 5, "hp": 1.0, "mix": { "dokkaebi": 1.0 }, "elite": "gama", "boss": "" },
	{ "depth": 0, "length": 90.0, "gap": [4.4, 2.7], "alive": 5, "hp": 1.1, "mix": { "dokkaebi": 0.7, "bul": 0.3 }, "elite": "gama", "boss": "" },
	{ "depth": 0, "length": 95.0, "gap": [4.4, 2.8], "alive": 6, "hp": 1.2, "mix": { "dokkaebi": 0.6, "bul": 0.25, "sut": 0.15 }, "elite": "gama", "boss": "" },
	{ "depth": 1, "length": 95.0, "gap": [4.2, 2.6], "alive": 6, "hp": 1.3, "mix": { "dokkaebi": 0.5, "bul": 0.3, "sut": 0.2 }, "elite": "gama", "boss": "" },
	{ "depth": 2, "length": 70.0, "gap": [3.9, 2.4], "alive": 6, "hp": 1.4, "mix": { "dokkaebi": 0.45, "bul": 0.3, "sut": 0.25 }, "elite": "gama", "boss": "hwama" },
]
const EXPEDITIONS := {
	"sutgamagol": SEGMENTS,
	"mulangae": [
		{ "depth": 0, "length": 90.0, "gap": [4.6, 2.8], "alive": 6, "hp": 1.3, "mix": { "dokkaebi": 0.7, "mul": 0.3 }, "elite": "jara", "boss": "" },
		{ "depth": 0, "length": 90.0, "gap": [4.4, 2.7], "alive": 6, "hp": 1.4, "mix": { "dokkaebi": 0.5, "mul": 0.25, "gsd": 0.25 }, "elite": "jara", "boss": "" },
		{ "depth": 0, "length": 95.0, "gap": [4.4, 2.8], "alive": 7, "hp": 1.5, "mix": { "dokkaebi": 0.45, "mul": 0.3, "gsd": 0.25 }, "elite": "jara", "boss": "" },
		{ "depth": 1, "length": 95.0, "gap": [4.2, 2.6], "alive": 7, "hp": 1.6, "mix": { "dokkaebi": 0.4, "mul": 0.3, "gsd": 0.3 }, "elite": "jara", "boss": "" },
		{ "depth": 2, "length": 70.0, "gap": [3.9, 2.4], "alive": 7, "hp": 1.7, "mix": { "dokkaebi": 0.35, "mul": 0.3, "gsd": 0.35 }, "elite": "jara", "boss": "imugi" },
	],
	"soebu": [
		{ "depth": 0, "length": 90.0, "gap": [4.6, 2.8], "alive": 5, "hp": 1.0, "mix": { "dokkaebi": 0.7, "bulgasari": 0.3 }, "elite": "pul", "boss": "" },
		{ "depth": 0, "length": 90.0, "gap": [4.4, 2.7], "alive": 5, "hp": 1.1, "mix": { "dokkaebi": 0.5, "bulgasari": 0.25, "soe": 0.25 }, "elite": "pul", "boss": "" },
		{ "depth": 0, "length": 95.0, "gap": [4.4, 2.8], "alive": 6, "hp": 1.2, "mix": { "dokkaebi": 0.45, "bulgasari": 0.3, "soe": 0.25 }, "elite": "pul", "boss": "" },
		{ "depth": 1, "length": 95.0, "gap": [4.2, 2.6], "alive": 6, "hp": 1.3, "mix": { "dokkaebi": 0.4, "bulgasari": 0.3, "soe": 0.3 }, "elite": "pul", "boss": "" },
		{ "depth": 2, "length": 70.0, "gap": [3.9, 2.4], "alive": 6, "hp": 1.4, "mix": { "dokkaebi": 0.35, "bulgasari": 0.3, "soe": 0.35 }, "elite": "pul", "boss": "gb" },
	],
}
## 저승 어귀 (더 깊이 가기): three segments after the first boss, 저승차사 at the end of the last. Their yokai are
## the place's (its last segment's mix, 저승 물든: they leave 혼) with 어둑시니 among them at eod of the weight;
## the elite is the place's.
const DEEP := [
	{ "depth": 0, "length": 80.0, "gap": [4.2, 2.6], "alive": 6, "hp": 1.0, "eod": 0.15, "boss": "" },
	{ "depth": 1, "length": 85.0, "gap": [4.0, 2.5], "alive": 6, "hp": 1.1, "eod": 0.2, "boss": "" },
	{ "depth": 2, "length": 70.0, "gap": [3.8, 2.4], "alive": 7, "hp": 1.2, "eod": 0.25, "boss": "chasa" },
]
## What falls in 저승 어귀 (보상의 질): spirit levels drawn from levels (2-3 far likelier), gear with two options.
const DEEP_LOOT := { "levels": [0.5, 0.4, 0.1], "options": 2 }
## 저승차사 downed through a place the first time gives that place's first resonance secret (공명 비결: the codex
## shows that resonance's parts), the second time its second. Each goes with what falls there most (Config.PLACE_LIST):
## its spirit or its gear. All six resonances have a secret.
const SECRETS := { "sutgamagol": ["swordsman/fan/fire", "dosa/norigae/fire"], "mulangae": ["dosa/fan/water", "archer/knife/water"],
	"soebu": ["archer/norigae/metal", "swordsman/bell/wood"] }

const WAVE := { "first": 1.5, "jitter": 0.3, "edge": 12.0, "pack": 3, "elite_at": 0.5, "pack_spread": 18.0 }

## Hit-stop: the world stands still for this many steps when a blow lands (hit), when it kills (kill) and when he is
## hit (hurt). Presses during it are kept for the step after. Damage over time (burn, seals, thorns) does not stop it.
const FREEZE := { "hit": 3, "kill": 4, "hurt": 5 }

## The cards (docs/CONCEPT.md, 강화 카드 37장): offer cards to choose from, on killing the segment's elite and at its
## end. slots: how many cards each side holds (main: his; support: the support character's, closed until stage 5:
## support_open); a combined card takes none. A card taken again goes up a level, to max_level. rerolls: offers drawn
## again in an expedition. rare_weight, combo_weight: how likely such a card is drawn against 1.
const PICKS := { "offer": 3, "slots": { "main": 6, "support": 3 }, "max_level": 3, "rerolls": 2,
	"rare_weight": 0.5, "combo_weight": 5.0, "support_open": true }
## Each card: kind ("stat", "rule", "build", "support", "combo"; its frame colour in the art), side (whose slots),
## text (its levels: one line each; a card with one line has one level), values (its number at each level), rare,
## locked (★: opened by the innkeeper, stage 4; never offered until then), only (a build card: offered only when the
## build has that character, form or spirit), needs (a combined card: offered only while both are held). The other
## keys are the card's own numbers. The ★ cards' and the support cards' effects come with what opens them.
const CARDS := {
	"edge": { "name": "날 세우기", "kind": "stat", "side": "main", "values": [0.15, 0.25, 0.35], "text": ["주 공격 피해 +15%", "주 공격 피해 +25%", "주 공격 피해 +35%"] },
	"breath": { "name": "숨 고르기", "kind": "stat", "side": "main", "values": [0.15, 0.25, 0.35], "text": ["보조 기술 대기시간 -15%", "보조 기술 대기시간 -25%", "보조 기술 대기시간 -35%"] },
	"quick_hand": { "name": "빠른 손", "kind": "stat", "side": "main", "values": [0.12, 0.21, 0.30], "text": ["공격 속도 +12%", "공격 속도 +21%", "공격 속도 +30%"] },
	"wide": { "name": "넓은 품", "kind": "stat", "side": "main", "values": [0.15, 0.25, 0.35], "text": ["범위 +15%", "범위 +25%", "범위 +35%"] },
	"light_foot": { "name": "가벼운 발", "kind": "stat", "side": "main", "values": [0.08, 0.14, 0.20], "text": ["이동속도 +8%", "이동속도 +14%", "이동속도 +20%"] },
	"sturdy": { "name": "단단한 몸", "kind": "stat", "side": "main", "values": [0.20, 0.35, 0.50], "text": ["최대 체력 +20%", "최대 체력 +35%", "최대 체력 +50%"] },
	"roll_master": { "name": "구르기 달인", "kind": "stat", "side": "main", "values": [0.25, 0.37, 0.50], "text": ["회피 대기시간 -25%", "회피 대기시간 -37%", "회피 대기시간 -50%"] },
	"herb_pouch": { "name": "약재 주머니", "kind": "stat", "side": "main", "values": [0.30, 0.45, 0.60], "text": ["구간이 끝나면 체력 30% 회복", "구간이 끝나면 체력 45% 회복", "구간이 끝나면 체력 60% 회복"] },
	"grudge_burst": { "name": "터지는 원한", "kind": "rule", "side": "main", "rare": true, "values": [1.0], "radius": 32.0, "text": ["처치한 적이 작게 터진다"] },
	"rolled_ground": { "name": "구른 자리", "kind": "rule", "side": "main", "rare": true, "values": [0.3], "radius": 26.0, "duration": 120, "tick": 20, "text": ["구른 자리에 잠깐 장판, 주 공격의 정령을 따른다"] },
	"double_roll": { "name": "두 번 구르기", "kind": "rule", "side": "main", "rare": true, "locked": true, "values": [2], "text": ["회피를 2번 연속으로 쓸 수 있다"] },
	"first_strike": { "name": "첫 일격", "kind": "rule", "side": "main", "rare": true, "locked": true, "values": [0.5], "text": ["다치지 않은 적에게 피해 +50%"] },
	"overflow": { "name": "넘치는 기운", "kind": "rule", "side": "main", "rare": true, "locked": true, "values": [0.4], "text": ["보조 기술 뒤 주 공격 3번 피해 +40%"] },
	"cornered": { "name": "궁지", "kind": "rule", "side": "main", "rare": true, "locked": true, "values": [0.3], "text": ["체력 30% 이하일 때 공격 속도 +30%"] },
	"charm_shield": { "name": "부적 방패", "kind": "rule", "side": "main", "rare": true, "locked": true, "values": [4.0], "text": ["4초마다 받는 피해를 한 번 막는다"] },
	"counter_element": { "name": "상극 꿰뚫기", "kind": "rule", "side": "main", "rare": true, "locked": true, "values": [0.3], "text": ["약점 속성인 적에게 피해 +30%"] },
	"riposte": { "name": "되받아치기", "kind": "build", "side": "main", "only": { "character": "swordsman" }, "values": [2.0], "within": 60, "text": ["회피 직후 베기 피해 2배"] },
	"iai_chain": { "name": "발도 연계", "kind": "build", "side": "main", "only": { "character": "swordsman" }, "values": [1.0], "reach": 52.0, "text": ["돌진이 끝나면 넓은 베기가 한 번 공짜로"] },
	"one_more": { "name": "한 발 더", "kind": "build", "side": "main", "only": { "character": "archer" }, "values": [1.0], "range": 110.0, "text": ["편전이 맞으면 옆 적에게 1발이 더 튄다"] },
	"range": { "name": "거리 재기", "kind": "build", "side": "main", "only": { "character": "archer" }, "values": [0.4], "near": 60.0, "far": 260.0, "text": ["멀리 있는 적일수록 피해가 크다(최대 +40%)"] },
	"charm_stack": { "name": "부적 겹치기", "kind": "build", "side": "main", "only": { "character": "dosa" }, "values": [0.5], "text": ["부적진 위에서 터진 부적은 피해 +50%"] },
	"charm_store": { "name": "부적 비축", "kind": "build", "side": "main", "only": { "character": "dosa" }, "values": [2], "text": ["부적진을 2번까지 모아 둔다"] },
	"wider": { "name": "더 넓게", "kind": "build", "side": "main", "only": { "form": "wide" }, "values": [0.2], "text": ["범위가 더 넓어지고 속도 손해는 절반"] },
	"fork": { "name": "갈래 +1", "kind": "build", "side": "main", "only": { "form": "multi" }, "values": [1], "text": ["갈래가 하나 더"] },
	"pierce_burst": { "name": "끝에서 터짐", "kind": "build", "side": "main", "only": { "form": "pierce" }, "values": [1.0], "radius": 30.0, "text": ["마지막으로 뚫은 적에게서 폭발"] },
	"fifth_blow": { "name": "다섯 번째 강타", "kind": "build", "side": "main", "only": { "form": "fast" }, "values": [3.0], "every": 5, "text": ["5번째 공격마다 피해 3배"] },
	"fire": { "name": "화", "kind": "build", "side": "main", "only": { "spirit": "fire" }, "values": [1.5], "stacks": 3, "radius": 30.0, "text": ["화상이 3번 겹치면 폭발"] },
	"water": { "name": "수", "kind": "build", "side": "main", "only": { "spirit": "water" }, "values": [2.0], "text": ["얼어붙은 적을 치면 깨지며 피해 2배"] },
	"wood": { "name": "목", "kind": "build", "side": "main", "only": { "spirit": "wood" }, "values": [0.6], "speed": 90.0, "text": ["밀려난 적이 벽이나 다른 적에 부딪히면 피해"] },
	"metal": { "name": "금", "kind": "build", "side": "main", "only": { "spirit": "metal" }, "values": [1.0], "text": ["연쇄가 튈 때 피해가 줄지 않는다"] },
	"in_step": { "name": "손발 맞추기", "kind": "support", "side": "support", "values": [0.2], "text": ["보조 캐릭터의 공격 속도 +20%"] },
	"copycat": { "name": "따라 하기", "kind": "support", "side": "support", "values": [1], "text": ["보조 기술을 쓰면 보조 캐릭터도 한 번 공격"] },
	"steady_friend": { "name": "든든한 동료", "kind": "support", "side": "support", "values": [7.0], "text": ["보조 캐릭터가 7초 뒤에 일어난다"] },
	"flurry": { "name": "연격", "kind": "combo", "side": "main", "needs": ["edge", "quick_hand"], "values": [3], "text": ["주 공격 3번마다 한 번 더 나간다"] },
	"flower_path": { "name": "꽃길", "kind": "combo", "side": "main", "needs": ["rolled_ground", "double_roll"], "values": [1], "text": ["구르며 지나간 길 전체가 장판"] },
	"diamond_guard": { "name": "금강", "kind": "combo", "side": "main", "needs": ["sturdy", "charm_shield"], "values": [1], "text": ["피해를 막을 때 주변 적을 밀어낸다"] },
	"second_wind": { "name": "기사회생", "kind": "combo", "side": "main", "needs": ["cornered", "herb_pouch"], "values": [1], "text": ["원정마다 한 번, 쓰러질 피해를 체력 1로 버틴다"] },
}
## What fills an offer when too few cards can come (era-game's fillers): each acts once, now, and takes no slot.
const FILLERS := {
	"rest": { "name": "숨 돌리기", "text": "체력 1 회복", "heal": 1 },
	"whetstone": { "name": "숫돌", "text": "주 공격 피해 +5%", "damage": 0.05 },
	"sandals": { "name": "짚신", "text": "이동속도 +3%", "speed": 0.03 },
}

## 맵 상호작용 (docs/CONCEPT.md): what stands in the field and answers a blow. An object is parts like a skill: its
## row here (radius, cool: steps before it can be used again, and its reaction's numbers) and, by the element of the
## spirit that struck it, a row laid over them (spirit: multipliers, and set for numbers it gives outright). react: "break" (a 장독: heal_chance of the time a
## heal when he is hurt, else a 혼불 조각), "burst" (a warning of warn steps, then fire round it: damage, burn steps of burn_dps),
## "pool" (enemies standing in it slowed by slow; struck by water: frozen freeze steps), "gust" (enemies within reach
## in front of it, away from him, pushed at push), "spill" (an enemy-only molten pool: left steps, tick, damage),
## "lamp" (lit for lit steps: within reach no 혼 gets up and 어둑시니 shrinks), "shrine" (stood on stand steps: three
## blessings to choose from, once an expedition). The kinds are drawn plainly until art draws them (docs/shots/map-objects.md).
const OBJECTS := {
	"jar": { "name": "장독", "react": "break", "radius": 10.0, "cool": 0, "heal": 1, "heal_chance": 0.2, "spirit": {} },
	"shrine": { "name": "성황당 돌탑", "react": "shrine", "radius": 22.0, "cool": 0, "stand": 120, "spirit": {} },
	"kiln": { "name": "숯가마", "react": "burst", "radius": 16.0, "cool": 600, "warn": 36, "reach": 70.0, "damage": 2.0,
		"burn": 180, "burn_dps": 0.5, "spirit": { "fire": { "reach": 1.5, "damage": 1.5 } } },
	"pool": { "name": "물웅덩이", "react": "pool", "radius": 30.0, "cool": 480, "slow": 0.4, "freeze": 0, "reach": 34.0,
		"ice": 600, "spirit": { "water": { "set": { "freeze": 150 } } } }, # ice: steps it stays frozen once water froze it (no 이무기 dives in it)
	"bellows": { "name": "풀무", "react": "gust", "radius": 14.0, "cool": 360, "reach": 160.0, "push": 360.0, "half_arc": deg_to_rad(40.0),
		"spirit": { "wood": { "push": 1.6, "reach": 1.3 } } },
	"cauldron": { "name": "쇳물 통", "react": "spill", "radius": 14.0, "cool": 720, "reach": 46.0, "left": 300, "tick": 20, "damage": 0.5,
		"spirit": { "metal": { "left": 2.0 } } },
	"lamp": { "name": "돌장승", "react": "lamp", "radius": 12.0, "cool": 720, "lit": 360, "reach": 120.0, "shrink": 4.0, "spirit": {} },
	## 보스전의 지형 (CONCEPT): stood in the middle of a boss's segment, solid (they stop bodies and shots). 물독: struck,
	## it breaks and water spreads (splash px round it, lasting puddle steps); 화마 in it leaves no fire for douse steps.
	## 말뚝 and the 용광로 벽 answer no blow; they are there to be run into or wound round (Config.CRASH, ARENA).
	"waterjar": { "name": "물독", "react": "douse", "radius": 15.0, "cool": 0, "splash": 70.0, "puddle": 480, "douse": 300, "spirit": {} },
	"post": { "name": "말뚝", "react": "none", "radius": 10.0, "cool": 0, "spirit": {} },
	"wall": { "name": "무너진 용광로 벽", "react": "none", "radius": 26.0, "cool": 0, "spirit": {} },
}
## Which objects stand in each place (its own besides the 장독 and, once an expedition, the 성황당 돌탑), how many 장독
## a segment (jars[0] + 0..jars[1] by the seed), the segment the 돌탑 stands in (1 + 0..shrine by the seed, never
## the boss's), and where they go: in from the field's edge by band px (clear of where the waves come in), not within
## clear of where he starts nor apart of one another, spots of them (the ground's props take the ones left).
const FIELD_OBJECTS := { "own": { "sutgamagol": ["kiln"], "mulangae": ["pool"], "soebu": ["bellows", "cauldron"], "jeo": ["lamp"] },
	"jars": [1, 1], "shrine": 2, "band": [44.0, 130.0], "clear": 150.0, "apart": 110.0, "spots": 9 }
## 보스전의 지형 (docs/CONCEPT.md): what stands in the middle of a boss's segment, by its ground (Config.OBJECTS kinds):
## solid ones stop bodies and shots (2-4); flat ones lie on the ground. They go by the seed (Field.arena) in from the
## edge by inset px, clear of where he starts and where the boss comes (by clear), apart px from one another.
const ARENAS := {
	"sutgamagol": { "solid": ["kiln", "kiln", "kiln", "waterjar"], "flat": [] },
	"mulangae": { "solid": ["post", "post", "post", "post"], "flat": ["pool", "pool", "pool"] },
	"soebu": { "solid": ["wall", "wall"], "flat": ["bellows"] },
	"jeo": { "solid": ["lamp", "lamp", "lamp", "lamp"], "flat": [] },
}
const ARENA_FIELD := { "inset": 120.0, "clear": 140.0, "apart": 150.0 } # apart: room for the biggest boss (거대 불가사리, 38 px) between two walls (26 px)
## A rush (an attack that does "charge") that runs into something solid ends there: the one rushing reels stun steps
## (a boss's super armour lifts while it reels), loses layer armour layers, and the thing it hit does prop ("cool": it
## must wait, "crack": a wall shows its cracks). By who rushes and what it hits (parts); "*" for anything else.
const CRASH := {
	"hwama": { "kiln": { "stun": 90, "prop": "cool" }, "*": { "stun": 45 } },
	"gb": { "wall": { "stun": 90, "layer": 1, "prop": "crack" }, "*": { "stun": 40 } },
	"*": { "*": { "stun": 20 } },
}
## The bosses' other uses of the ground: 이무기 dives and comes up only in a pool not frozen (when there are pools);
## its coil caught round a 말뚝 (within coil_catch px of the ring; one 말뚝 a coil at most) binds it coil_stun steps; 저승차사's chain wound round
## a solid thing between it and him ends there; standing in a lit 돌장승's light wipes its name out.
const ARENA := { "coil_catch": 8.0, "coil_stun": 150 }
## The 성황당 돌탑's blessings (for the expedition): speed (his speed, like 짚신), cooldown (his skill's, a share
## less), hp (his most hp, and that much healed).
const BLESSINGS := {
	"windward": { "name": "바람결", "text": "이동속도 +10%", "speed": 0.1 },
	"clear_breath": { "name": "맑은 숨", "text": "보조 기술 대기시간 -20%", "cooldown": 0.2 },
	"stone_guard": { "name": "돌탑의 가호", "text": "체력 상한 +1", "hp": 1 },
}
## 혼불 조각 from a 장독: 인연 each, brought home whatever happens.
const SHARD := 3

## What an expedition brings home (docs/CONCEPT.md, 귀환, 장비 무작위 옵션, 정령 레벨과 개성). drops: how many
## things fall on killing the segment's elite, at a segment's end and from the boss. A drop is a spirit (spirit
## share of the time) or a gear piece; the place's own (PLACE_LOOT) is favour times as likely as each other kind.
## A spirit's level is drawn by levels (1, 2, 3; never above the profile's cap), its trait from the six it can have
## (the four common and its two). A gear piece's option is one of the eight, its grade by grades (하, 중, 상). melt:
## 인연 a gear piece melted gives (겹친 물건 처리); release: what a spirit sent back gives (자는 동안 정한 것).
const LOOT := { "drops": { "elite": 1, "segment": 0, "boss": 1 }, "spirit": 0.5, "favour": 2.0,
	"levels": [0.8, 0.2, 0.0], "grades": [0.6, 0.3, 0.1], "melt": 5, "release": 3 }
## The places by id: their names, and what falls there most (docs/CONCEPT.md, 장소 3). Only 숯가마골 has a fight so
## open: whether it can be chosen once unlocked (all three since stage 5).
const PLACE_LIST := {
	"sutgamagol": { "name": "숯가마골", "spirit": "fire", "gear": "fan", "open": true },
	"mulangae": { "name": "물안개 나루", "spirit": "water", "gear": "norigae", "open": true },
	"soebu": { "name": "쇠부리터", "spirit": "metal", "gear": "knife", "open": true },
}
## 인연 points an expedition earns (인연 포인트 버는 방법): each segment passed, the boss, each new codex entry (a
## spirit or a gear form first brought home), each resonance (or co-op resonance) first set off. Kills earn nothing. A
## fall keeps what was earned until then.
const INYEON := { "segment": 10, "boss": 30, "codex": 20, "resonance": 50, "deep": 1.5 } # deep: what 저승 어귀 multiplies it by (rounded)
## What is open before anything is earned (해금): the swordsman and the archer, 숯가마골, spirits up to level 2.
const STARTING := { "characters": ["swordsman", "archer"], "places": ["sutgamagol"], "spirit_cap": 2 }
## The inn's people and their lines (해금: 주막 사람들과의 인연): art names their drawings, spot their place in the
## yard (Sprites.INN_SPOTS).
const FOLK := {
	"jumo": { "name": "주모", "art": "jumo", "spot": 0, "line": "강화 카드 풀을 넓힌다" },
	"bob": { "name": "보부상", "art": "bob", "spot": 1, "line": "새 장소를 알려 준다" },
	"old": { "name": "노도사", "art": "old", "spot": 2, "line": "동료를 데려오고 정령의 상한을 올린다" },
}
## The unlocks: who sells it, its place in that person's line (order: a line opens in order), its cost in 인연, what
## it opens: a place, a character, the spirit cap, or ★ cards (CARDS locked).
const UNLOCKS := {
	"mulangae": { "name": "물안개 나루", "who": "bob", "order": 0, "cost": 125, "place": "mulangae" },
	"soebu": { "name": "쇠부리터", "who": "bob", "order": 1, "cost": 260, "place": "soebu" },
	"card_tier1": { "name": "카드 풀 1단계", "who": "jumo", "order": 0, "cost": 120, "cards": ["double_roll", "first_strike"] },
	"card_tier2": { "name": "카드 풀 2단계", "who": "jumo", "order": 1, "cost": 220, "cards": ["overflow", "cornered"] },
	"card_tier3": { "name": "카드 풀 3단계", "who": "jumo", "order": 2, "cost": 360, "cards": ["charm_shield", "counter_element"] },
	"dosa": { "name": "도사", "who": "old", "order": 0, "cost": 280, "character": "dosa" },
	"spirit_cap3": { "name": "정령 상한 3레벨", "who": "old", "order": 1, "cost": 360, "cap": 3 },
}
