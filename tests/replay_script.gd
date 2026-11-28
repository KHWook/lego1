## The play sessions the replay test runs: the bot (src/bot.gd) fighting one segment with a build on a fixed seed.
## Change the bot or these sessions to cover new mechanics, then re-record the golden on purpose:
## ./verify --update-golden (and add a docs/DECISIONS.md entry).
extends RefCounted

## 1: the plain swordsman (slash, rush, roll, a dokkaebi's swing going through once warned, stagger, flee).
## 2: a dosa with gear and spirits in both slots: charms that burst wide, sharp, burning and stacking higher (숯불),
## three seals that chain metal twice (쇳소리), crits (the rng in a blow).
const SESSIONS := [
	{ "seed": 1, "build": "검객" },
	{ "seed": 2, "build": "도사,큰부채:급소상,화2:숯불,삼작노리개,금1:쇳소리" },
]
const STEPS := 60 * 130
