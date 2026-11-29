# archer-ai: the 궁수 in the game, from AI generations

**Every motion of the archer** (idle, walk, attack, skill, roll, hit, fall) is now a whole frame made from AI image
generations and converted to text grids. They cover all five drawn views (down, diag_down, side, diag_up, up); the
left views are mirrored as before. Round 5 made idle, walk, attack and hit. Round 6 (below) polished them and added
skill, roll and fall. Nothing else changed: same frame counts,
same `AR_TIMING`, same `FIRES` (the release is still frame 4). The golden is unchanged and `./verify` passes,
including the walk and feet checks.

## Files

- `archer_ai_views.png`: idle frame 0 in the five views at 4x. Top row is the hand-drawn frames, bottom row the
  current AI frames.
- `archer_ai2_views.png`: round 5 against round 6, with idle frame 0 in the five views and then the down attack.
- `archer_ai_skill.gif`, `archer_ai_roll.gif`, `archer_ai_fall.gif`: the hand-drawn frames against the AI frames in
  the down, side and up views, at twice the game's frame lengths.
- `archer_ai_walk.gif`: the walk in the down, side and up views, as hand-drawn/AI pairs.
- `archer_ai_attack.gif`: the attack at `AR_TIMING`'s frame lengths (played at half speed), old/new pairs.
- `archer_ai_game.png`: a real game screenshot (`--bot --build=궁수 --seed=3 --shot-at=900`).

## How it is wired

- `SPRITES` gets 135 whole frames named `arai_<view>_<act><i>`. Idle and walk are 40x50 with the feet on row 48.
  Attack and hit are 64x66 with the body at `MD_ACT_AT`. All of them sit in one block between
  `# --- archer-ai: begin/end ---` comments.
- `PALETTE` gets 24 new keys in a block with the same markers. The archer palette is 30 colours, and 6 of them reuse
  existing keys.
- `_archer_ai()` runs at the end of `_archer()`. It points `ar_<view>_<act><i>` at those grids for idle, walk,
  attack and hit, so the painter's names are unchanged.
- The parts the 검객 and 도사 share are untouched. To undo, delete the call and the two blocks.

## Method: sprite-gen's own directional pipeline, from one image

The base is `docs/shots/ref_ai/archer/raw.png`, the AI still the user liked.

1. **prepare.** A single `prepare --directions down,diag_down,side,diag_up,up` with every state at once:
   `<view>_idle` (6 frames), `<view>_walk` (8), `<view>_attack` (9) and `<view>_hit` (4). It wrote the request, the
   layout guides, the prompts and a two-stage generation plan.
2. **gen-set, stage 1 (5 calls).** The five `<view>_idle` rows, all from the base. These are the direction anchors.
3. **extract, then anchor.** `extract` cut the frames, and `anchor --direction <view>` baked frame 0 of each idle row
   as that view's single-image anchor.
4. **gen-set, stage 2 (15 calls).** Walk, attack and hit for each view, each row drawn from its own view's anchor.
   gen-set attaches the anchor itself, so the base is retired after stage 1.
5. **Curation.** A `curation.json` written through sprite-gen's own curation module (`stamp_curation` and
   `write_curation_atomic`) reorders each attack row to `[1..8, 0]`. That puts the AI's release frame on the game's
   frame 4 (`FIRES.archer.main`) and the ready pose last. No frames were dropped, because every frame count is fixed
   by `AR_TIMING`.
6. **compose-atlas.** It built `sprite-sheet-alpha.png` and `manifest.json` (`frame_layout`, fps,
   `curation_applied: true`). These were used for QA. The bake reads the same curation order.
7. **Bake** (`C:\workspace\sprite-tools\pilot\ar_ai.py`):
   1. Each raw row is sampled once by perfectpixel (majority) on a cell that makes the row's body 45 rows tall.
   2. The row is cut into its frames, and crumbs are dropped.
   3. Every frame stands on the feet line with its upper body centred.
   4. Head lock, with a bob of -1..1:
      - idle: frame 0's head and torso
      - walk: frame 0's head
      - attack and hit: frame 0's head
   5. One shared palette (k-means to 30 colours in Lab, existing keys reused within dE 3), then speck cleaning.
   6. The old frame's see-through ground shadow is laid underneath.

Commands, run from `C:\workspace\sprite-tools\pilot`:
```
sprite-gen prepare --out-dir run_ar --character-id archer --base-image <ref_ai/archer/raw.png> --request request_archer.json \
  --style pixel-art --description "..." --cell-size 128 --chroma-key "#FF00FF" --fit-resample nearest --fit-align-y bottom \
  --directions down,diag_down,side,diag_up,up
sprite-gen gen-set --run-dir run_ar --provider codex --states down_idle,diag_down_idle,side_idle,diag_up_idle,up_idle --concurrency 5
sprite-gen extract --run-dir run_ar --states <the five idles>
sprite-gen anchor --run-dir run_ar --direction <view>        # x5
sprite-gen gen-set --run-dir run_ar --provider codex --states <the 15 walk/attack/hit rows> --concurrency 5
sprite-gen extract --run-dir run_ar
(curation.json via sprite_gen.curate.curation.stamp_curation / write_curation_atomic)
sprite-gen compose-atlas --run-dir run_ar
python ar_ai.py run_ar ref5 out5 <worktree>/src/art/sprites.gd --write
python ar_sheets.py ref5 game5 <worktree>/docs/shots
godot --path . -- --bot --build=궁수 --fast=4 --seed=3 --shot=docs/shots/archer_ai_game.png --shot-at=900
./verify
```

**Generation calls: 20** (22 allowed): 5 idle anchors plus 15 action rows. All were on codex with the ChatGPT
subscription. No retries, and no usage limit was hit.

## sprite-gen features used, skipped, and why

| feature | used? | why |
|---|---|---|
| `prepare --directions`, generation plan, stage 1 anchors, stage 2 rows | yes | the native way to get one identity in five views from one image |
| `anchor` (one-image direction anchors) | yes | gen-set attaches them to every row |
| `extract`, `compose-atlas`, `manifest.json` | yes | frames, atlas, fps and frame rectangles for QA |
| `curation.json` (order) | yes | to put the release on the game's firing frame |
| curation webview (`curation`) | no | it is an interactive browser tool, and the catalogue lists it as reaching xai (paid) for regeneration; the sidecar was written through the same module instead |
| `video` → `video-frames` → `video-loop` → `video-cycle-align`, `video-set`, `video-set-sheet` | no | `video`/`video-set` run only on Grok Imagine (`providers: xai, paid: true`), there is no grok login here, and an API key is billed per call. That is outside the subscription rule. A loop cut from one still would likely have boiled less. |
| `handed-check` | no | it needs a colour-marked item, and the bow's hand already holds across views (the game mirrors the left side anyway) |
| pixel-unfake inside extract | no | the bake samples the raw strip itself, to keep each AI pixel whole at 45 rows |

## Hand fixes

None to the grids. The bow is thin (1-2 px) after conversion and drifts a little between frames. The quiver is
steady in idle (locked) but wobbles a pixel in walk. Neither was hand-edited.

## Verdict at game size

- **Walk:** reads better than before. The stride is real, the knees lift, and the sash swings.
- **Idle and attack:** busier and muddier than the hand-drawn frames. The detail that makes the AI art attractive at
  6x turns into noise at 45 px. The bow draw is harder to read, because the hand-drawn bow is a clean 2 px arc and the
  AI one is a broken line.
- **Faces:** in the down and diag_down views they lose the hand-drawn version's clear eyes.
- **Seams:** the head lock removes the boiling, but it leaves a slightly odd topknot and feather seam in some walk
  frames.

## Round 6: polish, and skill, roll and fall

**Generation calls: 13** (14 allowed), all on codex with the ChatGPT subscription, with no retries. That makes 33 in
total for the archer.

The new rows come from a second run, `run_ar2`:
- `prepare --directions ...` with `<view>_skill` (6 frames), `<view>_roll` (7), and `down_fall`, `side_fall` and
  `up_fall` (4 each).
- **No new anchors.** Round 5's raw idle rows were copied in, then `extract` and `anchor` baked the same five
  anchors (`cmp` confirms the side anchor is byte-identical).
- `gen-set` drew 10 skill/roll rows and 3 fall rows, each from its view's anchor. The fallen body barely differs
  between the front and back views, so the diagonals use down's and up's fall (the hand-drawn set did the same).
  This kept the run inside the budget.
- After `gen-set`, `extract` and `compose-atlas` ran as before.

Skill's release lands on frame 2, as `FIRES.archer.skill` needs. Frame counts, `AR_TIMING` and `FIRES` are
unchanged, and the golden holds.

The bake is `C:\workspace\sprite-tools\pilot\ar_ai2.py`. Every fix below is made by that script on the grids,
so it can be run again:
- **One head per view.** Idle frame 0 gives the head and body for idle and walk, and the head for attack and skill.
  This stops the quiver wobble and the topknot seam, and keeps the face the same across motions. hit keeps its own
  frame 0's head. roll and fall keep their own frames, because the body turns over.
- **Eyes.** In the down and diag_down views, the eyes on that head are redrawn as 2x2 eyes: dark (`e`) with a white
  catch light (`W`). In diag_down a row of skin separates them from the brow. Both colours are fixed in the palette.
- **The bow.**
  - Standing (idle and walk), down, diag views and up: the AI's broken wooden pixels around its strongest bow column
    are erased. The hand-drawn edge-on bow (`ar_bow_edge`, with its string) goes in their place, on the AI's own bow
    position.
  - Side idle and walk, and every attack and skill frame: the hand-drawn set's bow, arrow and arm layers for the same
    frame are laid on, moved to the AI body. The AI's own bow pixels near them are erased first.
  - In the attack and skill, this makes the draw readable: arm back, string drawn, arrow visible.
  - Everything is quantized together afterwards, so the drawn parts take the AI palette.
- **Specks.** Pink chroma fringe is keyed out, and speck cleaning is harder (dE 28).
- **Shadows.** Only the ground shadow under the feet is taken from the hand-drawn frames. The roll's see-through
  afterimages are left out.

The palette is 32 colours: 30 k-means colours plus the eye's dark and white.

### Still imperfect
- The attack and skill are a hybrid. The drawn arm and bow sit on an AI body, so in some frames the AI's own arm is
  still partly visible under the drawn one, and the drawn arm's olive is slightly flatter than the AI jacket.
- In idle, walk and attack, the drawn bow is cleaner and darker than the rest of the AI art.
- The faces in the up views are unchanged (hair only). The side faces keep the AI eye, which is readable but small.
- The roll's middle frames are AI balls with some colour noise.
- Fall uses one row for each pair of views: diag_down uses down's, and diag_up uses up's.
