## The play session the replay test runs: the bot (src/bot.gd) fighting one segment on a fixed seed, to its end.
## Change the bot or these numbers to cover new mechanics, then re-record the golden on purpose:
## ./verify --update-golden (and add a docs/DECISIONS.md entry).
extends RefCounted

## Seed 1: the bot clears the wave having been hit; it slashes, rushes and rolls (from a warning and from a crowd), and
## dokkaebi swing, stagger and flee. STEPS covers the segment and a little of the ending after it.
const SEED := 1
const STEPS := 60 * 130
