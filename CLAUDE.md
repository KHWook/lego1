# era2-game

A real-time top-down action roguelite with persistent collection, set in a Joseon fantasy world: skills are built
from character × gear form × spirit, and short expeditions bring loot home. Godot 4.7 (GDScript), 960x540.
What the game is: `docs/CONCEPT.md`. The order it is built in, one session per stage: `docs/ROADMAP.md`.
The structure comes from `../era-game` (read it, never edit it).

Rules are enforced by code, not by this file: `docs/PRINCIPLES.md` explains each rule id that `tools/checks.gd` and the
tests report. Hooks run them for you (see `.claude/settings.json`).

- Done = `./verify` passes. Show the output, not a claim. `./verify --check` skips the replay (the edit hook runs it). `./verify --balance [--build=...]` shows how far the bot gets on whole expeditions over 20 seeds, with and without cards; `./verify --variety` compares the 12 form cells and the spirits (target 0.8-1.2, flagged outside 0.7-1.3); `./verify --progress` shows the bot growing one profile over 20 expeditions (everything should open by run 10-20).
- A skill is parts, never a combo with code of its own: a character's basic skill, a form cell, a spirit, a gear option, a trait, all rows in `src/sim/config.gd`, put together by `src/sim/skill.gd`. A new part gets a test in `tools/parts_test.gd`.
- A new rule of the fight: its numbers in `src/sim/config.gd`, and a scene in `tools/rules_test.gd` that shows it doing what it says (R1). A motion tied to a drawing keeps the drawing's frame lengths (A3).
- A change meant to alter gameplay: `./verify --update-golden`, then add an entry to `docs/DECISIONS.md`. Never make the golden match by editing it.
- A mistake that happened twice becomes a rule in `tools/checks.gd` (with the fix in its message and a `bad`/`good` selftest pair), not a new line here.
- Decisions and their reasons go in `docs/DECISIONS.md`, nowhere else. A design question that is not yours to settle goes under "아직 열린 것" in `docs/CONCEPT.md`.
- Run the game: `godot --path .` (editor: `godot -e --path .`; `-- --bot` lets the bot fight, `-- --seed=N` plays seed N, `-- --sharp` keeps the scaling whole, `-- --auto` attacks without holding J, `-- --build=검객,큰부채,화2,방울,목1` picks the character, gear and spirits: see `src/sim/build.gd`; dev: `-- --bot --segment=5 --fast=8 --shot=f.png --shot-at=boss` saves the screen when the boss first warns (`boss:3` the third time), also `offer`, `elite`, `resonance` (들불 burning), `choice` (after the first boss), `deep:2` (저승 어귀's 2nd segment), `hon`, `eod` (grown), `chasa:chain`/`chasa:write`/`chasa:cast`, `object:jar` (or `kiln`, `pool`, `bellows`, `cauldron`, `lamp`, `shrine`), `arena:crash` (or `coiled`, `wrap`, `erased`, `douse`) or a step count, `--place=mulangae` (or `soebu`) goes there; `-- --bot --fast=16 --runs=4 --screen=bag --shot=f.png --shot-at=menu` plays 4 expeditions then shoots a menu screen, `inn/jumo` with her line open). The profile is saved in `user://profile.json` (`src/save.gd`); delete it to start over.. Look at visual changes before calling them done; `godot --path . --write-movie /tmp/f.png --fixed-fps 60 --quit-after 200 -- --bot` renders frames to check.
- Before drawing, read `docs/ART.md` (pixel art principles: bias over downsampling, low-contrast ground and high-contrast actors, one light, consistent decisions).
- Art is text: each sprite is a character grid in `src/art/sprites.gd` (one character = one pixel), and `src/art/painter.gd` decides what is painted where. An art session may be editing `src/art/sprites.gd`: a code session does not edit it (it names the sprites it needs and draws plain shapes until they exist). After editing a sprite, look at it: `godot --headless --path . --script res://tools/art_sheet.gd -- /tmp/sprites.png`.

## pstack
pstack (`pstack@cursor-plugins`) is enabled for this project. Start rigorous work with `/pstack:poteto-mode`.
When pstack and `docs/PRINCIPLES.md` disagree, the checks in this repo win.
