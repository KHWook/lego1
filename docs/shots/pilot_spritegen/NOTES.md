# Pilot: sprite-gen walk cycle for the 도깨비 (side, facing right)

An experiment only. Nothing in the game was changed; `sprites.gd` was not touched. Everything here is output.

## Files

- `base_dokkaebi_side_8x.png`: the base still sent to the model (`dokkaebi_side_idle0`, 32x32, nearest 8x).
- `raw_spritegen_walk_sheet.png`: the raw strip as codex returned it (2170x725, magenta key, 8 poses).
- `snapped_strip_1x.png` / `_6x.png`: the strip after perfectpixel (detected grid 290x101, about 7.5x7.2 px per AI pixel).
- `ai_walk0..7.png`: converted 32x32 frames (full-palette quantization), feet at (16,30), drawn ground shadow added.
- `ai_walk_grids.txt`: the frames as sprites.gd-style text grids, two sets: `ai_dok_side_walk*` (nearest of all 183
  solid PALETTE colours) and `ai_dok_side_walk_dokcolours*` (nearest of the 20 colours the drawn walk already uses).
- `compare_walk_6x.png`: row 1 the drawn walk (`dokkaebi_side_walk0..7`), row 2 AI full palette, row 3 AI dokkaebi
  colours only. `compare_walk_anim.gif` plays the three rows together at the game's 5 ticks per frame.
- `convert_report.json`: grid, frame sizes, colours used.
- `forced_cell_8.9/`: the same conversion with the AI pixel forced to 8.9 px, so no second resize is needed (see below).

## Commands (all run from `C:\workspace\sprite-tools\pilot`, venv python/sprite-gen)

```
# 1. reference frames + palette (script outside the game repo; reads res://src/art/sprites.gd)
godot --headless --path C:\workspace\era2-game --script C:/workspace/sprite-tools/pilot/export_ref.gd -- C:/workspace/sprite-tools/pilot/ref
python -c "...Image.open('ref/dokkaebi_side_idle0.png').resize((256,256), NEAREST).save('base_dokkaebi_side_8x.png')"

# 2. sprite-gen row pipeline
sprite-gen prepare --out-dir .../pilot/run --character-id dokkaebi --base-image .../base_dokkaebi_side_8x.png \
  --request .../request.json --style pixel-art --description "Korean folklore dokkaebi goblin, teal skin, dark navy
  spiky hair, single ivory horn, red mouth, brown vest, holding a club; chunky 32x32 pixel art with dark outline" \
  --cell-size 128 --chroma-key "#FF00FF" --fit-resample nearest --fit-align-y bottom
  # request.json: states.walk = 8 frames, fps 12, loop, "walk cycle facing right, side view ..."
sprite-gen gen-set --run-dir .../pilot/run --provider codex --concurrency 1
sprite-gen extract --run-dir .../pilot/run

# 3. conversion (C:\workspace\sprite-tools\pilot\convert.py)
python convert.py run/raw/walk.png ref <this folder> run/frames/walk
PP_CELL=8.9 python convert.py run/raw/walk.png ref <this folder>/forced_cell_8.9
```

## Calls and time

- Generation calls: **1** (one `gen-set` row, provider codex, model gpt-6.1-terra, auth `codex-login`, i.e. the
  ChatGPT subscription). No API-key provider was used. No retries.
- Generation: 46 s. Extract: 2 s. Conversion: about 1 s. The whole pilot, including reading the docs and writing the
  script, took about 25 minutes.

## What worked

- Identity held well at the model's own resolution: mane, single horn, yellow eye, red mouth, teal skin, brown vest
  and club are all there in all 8 poses, facing right, and it did draw a walk (legs alternate, some body bob).
- The model kept the chunky pixel look; perfectpixel found a consistent grid across the whole strip on the first try.
- sprite-gen's extract cut 8 clean transparent frames with no chroma fringe (0 edge/chroma pixels in its report).

## What broke

- **Size.** The model redrew the dokkaebi at about 36-38 AI pixels tall instead of 31, and its pixels are not square
  (7.5 x 7.2 px). Fitting to 32x32 needs a second nearest resize (37 -> 30 rows), which eats the small face details:
  the eye, teeth and mouth come out as scrambled 1-2 px clusters. Forcing a coarser grid (8.9 px, `forced_cell_8.9/`)
  avoids the second resize but merges the same details. Either way the 32x32 result is softer than the drawn frames.
- **Palette.** Nearest-of-all-PALETTE pulls in 30+ unrelated keys (Cyrillic/Greek/Armenian chars that belong to other
  characters' ramps): see `ai_dok_side_walk0` in the grids. Restricting to the dokkaebi's own 20 colours is far
  cleaner, but still leaves stray pixels (a red pixel on the horn tip, odd blue/brown specks in the vest).
- **Jitter.** Each frame is a fresh redraw, so the head and mane change shape frame to frame (horn shifts, mane
  spikes move, mouth changes), not just the 1 px bob the drawn walk does. In the animated GIF this reads as boiling.
  The drawn walk changes only the legs, a 1 px body drop and the arms; the AI changes everything.
- **Leg read.** At 32x32 the AI legs are a blur of 2-3 px strokes; the stride poses are less clear than the drawn
  `dok_side_legs_stride/pass` parts. sprite-gen itself labels walk/run "experimental".
- **Structure.** The game builds the dokkaebi from parts (body, legs, arm, club) posed by numbers in `_dok()`, so one
  drawing serves idle, walk and attack in three views. AI output is whole frames: it cannot slot into that system
  without hand-cutting it back into parts, and it would need the ground shadow and feet fixed by hand anyway.

## Verdict

Not worth adopting for this game's 32x32 sprites. One call is cheap and the model is surprisingly faithful at its
own scale, but the hand-made part-based walk is already better than the converted output on every axis that matters
at 32 px (clean face, stable head, readable legs, palette keys), and fixing the AI frames by hand would take longer
than drawing the leg parts. It might be useful as rough pose reference for a new creature, or for much larger sprites
(64 px and up) where a second resize is not needed; not as a production path here.

## Round 2: the canvas fits the drawing, the head is locked, plus a boss and a character

Outputs are in `round2/A_dokkaebi`, `round2/B_hwama` and `round2/C_swordsman`. Each folder has:
- `compare_6x.png` (`compare_3x.png` for 화마) and `compare_2x_game_scale.png`. Row 1 is the drawn walk, row 2 the AI
  frames snapped only, row 3 the AI frames with the head locked.
- `compare_anim.gif`, which plays the three rows side by side at the game's 5 ticks per frame.
- `plain_walk*.png` and `locked_walk*.png`, `grids.txt` (text grids keyed to PALETTE), and `report.json`.
- The raw sheet and the base still, for B and C.

Script: `C:\workspace\sprite-tools\pilot\native_lock.py`. It snaps the strip with perfectpixel, using one square cell
size from its detector, and does not shrink it. It cuts the 8 frames at the 7 widest empty column gaps, which keeps
detached sparks with their frame. It quantizes to the colours the character's drawn walk already uses, then puts
every frame's lowest pixel on one shared feet line. Head lock: rows above the leg band come from one chosen frame.
Each frame keeps its own leg band, plus any of its own pixels that stick out of the locked body below head height
(arms, props). The bob is -1..1, taken from each frame's own height.

```
godot --headless --path C:\workspace\era2-game --script C:/workspace/sprite-tools/pilot/export_ref2.gd -- C:/workspace/sprite-tools/pilot/ref2 hwama_ md_swordsman_side_
sprite-gen prepare --out-dir .../run_hwama --character-id hwama --base-image .../base_hwama_side_4x.png --request .../request_hwama.json \
  --style pixel-art --description "화마, a fire horse boss: charcoal-black horse ..." --cell-size 256 --chroma-key "#00FF00" --fit-resample nearest --fit-align-y bottom
sprite-gen prepare --out-dir .../run_sword --character-id swordsman --base-image .../base_swordsman_side_8x.png --request .../request_sword.json \
  --style pixel-art --description "Joseon swordsman (검객): black wide-brim gat ..." --cell-size 128 --chroma-key "#FF00FF" --fit-resample nearest --fit-align-y bottom
sprite-gen gen-set --run-dir .../run_hwama --provider codex --concurrency 1     # run in parallel with the next one
sprite-gen gen-set --run-dir .../run_sword --provider codex --concurrency 1
python native_lock.py run/raw/walk.png       ref2 dokkaebi_side_walk     round2/A_dokkaebi  --key magenta --legs 0.22 --lock 0 --up 6
python native_lock.py run_hwama/raw/walk.png ref2 hwama_side_walk        round2/B_hwama     --key green   --legs 0.3  --lock 0 --up 3
python native_lock.py run_sword/raw/walk.png ref2 md_swordsman_side_walk round2/C_swordsman --key magenta --legs 0.4  --lock 1 --up 6
```

**Calls: 2 new** (화마 55 s, 검객 50 s, both run at once; codex, auth `codex-login`). A reused round 1's sheet.
The pilot has made 3 generation calls in total.

### A. 도깨비 at its own size (no new call)
The AI pixel is 7.48 px, square. The frames come out 28-32 wide and 36-38 tall, on a 36x40 canvas against the drawn
32x32. The head lock works: the face, horn and mane hold still, and the eye and mouth stay clean now that nothing is
shrunk. Remaining faults:
- A doubled shorts line at the seam in the two frames that bob down.
- A red stray pixel on the horn, inherited from the lock frame.
- No ground shadow.
- Arms that swing in front of the body are lost, because the locked body covers them.

**It does not beat the drawn walk at game scale.** It is a bit bigger and a bit busier, with a similar read. It
would also need a new canvas size and feet point in `ENEMY_ART`.

### B. 화마, boss size (1 call)
This one failed on size. Asked for 8 poses across one strip, the model drew the horse 41-42 px tall: 6 px cells over
a 2172 px wide image. The drawn 화마 is about 103 px tall on a 136x132 canvas. A single 8-frame row cannot hold a
128 px sprite at its own pixel size: the image is about 2170x725 and each slot is about 270 px wide. Scaling it up
2.5x would just be fat pixels. The motion itself is good: a real four-beat horse walk, the identity holds, and the
head barely boils. **It does not beat the current art.** To get native boss size you would need one call per 1-2
frames, which means 4-8 calls per animation per direction.

### C. 검객 (1 call)
The AI pixel is 6.5 px. The frames come out 32-35 wide and 47-49 tall, on a 39x51 canvas against the drawn 40x44.
The stride is much bolder and more readable than the drawn walk's: the robe swings and the feet clearly lift. With
lock frame 1 (frame 0 has a squinting eye), the gat, face and cord stay put. Remaining faults:
- The figure is 4-5 px taller than the drawn one.
- The sword hilt and sash knot shift between frames, inside the locked band from the AI's own frames, because the
  arms are in the leg band.
- The colours stay in the 검객's own 29.

**At game scale (the 2x strip) it reads as well as the drawn walk or better, as motion reference.** As a drop-in it
fails, for two reasons:
- The size is wrong. MD_SIZE 40x44 and LEGS_AT are fixed, and other characters share those parts.
- The 검객 is assembled from parts: legs, body offset and gat as separate layers, reused across 6 views and every
  action. A whole-frame walk replaces exactly one of those uses.

### Is this a basis for redrawing the bosses, characters and backgrounds in a new look?
Not as a production pipeline. Here is what it is good at:
- Keeping a character's identity across 8 poses.
- Proposing motion: the horse walk and the swordsman stride beat what we have drawn.
- Doing it cheaply, at 1 call and about 1 minute per row.

What works against it, structurally:
1. **Scale is set by the model, not by us.** Small sprites come out 10-20 % too tall, and bosses come out 2.5x too
   small.
2. **Every frame is a redraw**, so the head and props boil. A lock helps, but it is a hand heuristic with seams.
3. **The game builds sprites from parts** posed by numbers (`_dok()`, the MD layers, BOSS_GROW). Turning AI frames
   into reusable parts means cutting them up by hand. The legs would have to fit every view and action.
4. **Text-sprite format.** Quantizing to a character's own colours works, but the result is a grid nobody authored:
   its stray pixels and seam rows have to be cleaned by hand.

Backgrounds were not tried. Tiles and props with no motion avoid problems 2 and 3, and are the most promising use if
the size is controlled.

Suggested use: generate a pose or motion sheet as **reference**, then draw the parts by hand in `sprites.gd`. For a
whole new look, generate a few hi-res style stills to settle the direction, then draw it.
