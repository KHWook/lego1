# archer-ai: the 궁수 in the game, from AI generations

The archer's **idle, walk, attack and hit** frames are now whole frames made from AI image generations and converted
to text grids. They cover all five drawn views (down, diag_down, side, diag_up, up); the left views are mirrored as
before. **skill, roll and fall** keep the hand-drawn part-assembled frames. Nothing else changed: same frame counts,
same `AR_TIMING`, same `FIRES` (the release is still frame 4). The golden is unchanged and `./verify` passes,
including the walk and feet checks.

## Files

- `archer_ai_views.png`: idle frame 0 in the five views at 4x. Top row is the old frames, bottom row the new ones.
- `archer_ai_walk.gif`: the walk in the down, side and up views, each as an old/new pair, at 5 ticks per frame.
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
