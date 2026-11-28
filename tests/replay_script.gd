## The play sessions the replay test runs: the bot (src/bot.gd) playing a whole expedition with a build on a fixed
## seed, taking cards, to its end (or STEPS). Change the bot or these sessions to cover new mechanics, then re-record
## the golden on purpose: ./verify --update-golden (and add a docs/DECISIONS.md entry).
extends RefCounted

## 1: the plain swordsman (slash, rush, roll; dokkaebi, 도깨비불, 숯장이, the elite's slam and charge, 화마; the
## cards it takes). 2: a dosa with gear and spirits in both slots: charms that burst wide, sharp, burning and stacking
## higher (숯불), three seals that chain metal twice (쇳소리), crits (the rng in a blow). 3: the swordsman with 들불
## (fire trail) in 쇠부리터 (불가사리, 쇠도깨비, 풀무 귀신, 거대 불가사리's layers and scraps), the archer beside him with 방울
## (엄호). 4: the swordsman with gear in 물안개 나루 (물귀신's hand, 그슨대, 자라 장군's shell, 이무기), the dosa beside him.
const SESSIONS := [
	{ "seed": 2, "build": "검객" },
	{ "seed": 3, "build": "도사,큰부채:급소상,화2:숯불,삼작노리개,금1:쇳소리" },
	{ "seed": 4, "build": "검객,큰부채,화1", "options": { "place": "soebu", "support": { "character": "archer", "slot": { "gear": "bell" } } } },
	{ "seed": 5, "build": "검객,방울,화2,큰부채,수1", "options": { "place": "mulangae", "support": { "character": "dosa", "slot": {} } } },
]
const STEPS := 60 * 60 * 25 # an expedition and 저승 어귀 after it (about 15 min) with room
