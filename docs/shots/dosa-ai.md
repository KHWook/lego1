# dosa-ai: the 도사 as a woman, from AI generations

The 도사 is now a woman (`docs/CONCEPT.md`): 노도사's apprentice, of 무녀 blood, using bells and talismans. **All
seven of her motions** (idle, walk, attack, skill, roll, hit, fall) in the five drawn views are whole frames made from
AI generations and converted to text grids. Her portrait is redrawn too. The method is the archer's
(`archer-ai.md`).

Frame counts, `DO_TIMING` and `FIRES` (attack fires on frame 3, skill on frame 2) are unchanged, and the golden holds.
The parts the 검객 shares are untouched.

## Files

- `ref_ai/dosa_f/raw.png` and `clean_1x.png`: the design still, plus `compare_current_vs_ai.png`.
- `dosa_ai_views.png`: idle frame 0 in the five views at 4x. The top row is the old male 도사, the bottom row the new
  one.
- `dosa_ai_walk.gif`, `dosa_ai_attack.gif`, `dosa_ai_skill.gif`: old and new side by side in the down, side and up
  views, at twice the game's frame lengths.
- `dosa_ai_game.png`: a game screenshot (`--bot --build=도사 --seed=3 --shot-at=900`). The 도사 is left of centre,
  next to the support archer.

## How it is wired

- `SPRITES` gets 220 whole frames named `doai_<view>_<act><i>`: idle and walk at 40x50 with the feet on row 48, the
  rest at 64x66 with the body at `MD_ACT_AT`. They sit in one block between `# --- dosa-ai: begin/end ---`
  comments.
- `PALETTE` gets 19 new keys in a block with the same markers. Her palette is 32 colours: 30 k-means colours plus the
  eye's dark and white, 13 of them reusing existing keys.
- `_dosa_ai()` runs at the end of `_dosa()` and points `do_<view>_<act><i>` at those grids.
- `portrait_dosa` is replaced in place, at 119x144 with 28 colours.

## Method

1. **Design still (1 call).**
   - `sprite-gen gen --provider codex` with the archer and swordsman AI stills as style references (prompt in
     `sprite-tools/pilot/r7/design.txt`).
   - What it asked for: a white open 도포 over an indigo underlayer, a red sash with talismans, a brass bell on a red
     cord, a long braid with a red ribbon, no 갓.
   - The hem is knee length and split at the sides, so her legs and feet show when she walks.
2. **Portrait (1 call).** `gen --transparent` from the design still, with 주모's portrait as the style reference.
   It was converted with the round-4 converter (`portrait.py`). I gave the converter a fallback cell size for when
   perfectpixel finds no grid.
3. **Game frames.**
   1. `prepare --directions down,diag_down,side,diag_up,up` from the design still, with every state at once.
   2. `gen-set` stage 1 drew the five idle anchors (5 calls), then `extract` and `anchor` ran.
   3. `gen-set` stage 2 drew each row from its view's anchor:
      - walk, attack, skill and roll in all five views
      - hit and fall in down, side and up (the diagonals reuse down's and up's, as the archer did, to fit the budget)
   4. `extract` and `compose-atlas` followed.
4. **Bake** (`C:\workspace\sprite-tools\pilot\do_ai.py`, derived from the archer's `ar_ai2.py`):
   - Each row is snapped once on the model's grid to a 45-row body.
   - One head per view comes from idle frame 0: its head and body for idle and walk, its head for attack and skill.
     hit uses its own frame 0's head; roll and fall are not locked.
   - One shared palette, green fringe keyed out (she wears no green), and specks cleaned.
   - The ground shadow comes from the hand-drawn idle, set under the feet.

## Calls: 33 used of 34

| what | calls |
|---|---|
| design still | 1 |
| portrait | 1 |
| idle anchors | 5 |
| walk, attack, skill, roll, five views each | 20 |
| hit and fall, down/side/up | 5 succeeded, 1 failed |

**`up_fall` failed: the ChatGPT subscription hit its usage limit on that call** ("try again at Nov 30th, 2026
2:12 AM"). I did not retry it or switch to another provider. The up and diag_up falls use the down fall instead.
They should get their own row once the limit resets.

## Hand fixes (in the bake, so they can be run again)

- **Eyes.** In the down and diag_down views the eyes are redrawn on the locked head: 1x2 eyes with a white catch
  light in down (her face there is only 4-5 px wide), and 2x2 eyes in diag_down.
- **Cutting.** The up attack's two middle poses touched after the snap. That row is cut into the layout guide's nine
  equal slots instead.
- **Roll scale.** Only the down roll has a frame standing upright. The other views' rolls stay crouched, so they take
  down's cell size; without this they came out about 1.4x too big.
- **Shadows.** The old frames' shadows sat where the old body rolled to, so every frame takes the idle's ground
  shadow, under the feet.
- **The talisman** in her hand was not patched. It is 1-2 px at game size and drifts a little between frames.

## Still imperfect

- The front faces are very small. The eyes read, but there is no mouth to speak of.
- The braid and its red ribbon change shape a little in walk below the locked rows, and the sleeves flap freely.
- Dark fringe pixels remain at a few hair edges.
- The side view is closer to a 3/4 view than a true profile; the model drew it that way, as it did for the archer.
- up and diag_up use the down fall, and the diagonals use the down/up hit.
- The game logs `SCRIPT ERROR ... 'colour'` from `painter.gd` lines 694/708 while running this build. The same
  errors appear on origin/main without this change, so they come from the lighting code, not from this branch.
