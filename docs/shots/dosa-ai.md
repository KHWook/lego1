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

## Round 8: face detail and steadier details (no new generation)

The ChatGPT usage limit was still in force, so every change below is a script edit to the grids:
`C:\workspace\sprite-tools\pilot\do_ai.py`, plus the new `dosa_face.py`. Frame counts, `DO_TIMING` and `FIRES` are
unchanged, the golden holds, and `./verify` passes.

- **The head is hand-drawn.** Each view's head is drawn as a small text stamp (`dosa_face.py`, 10-13 px wide, 12 rows)
  following the design still and the portrait. It is stamped onto idle frame 0, which every locked motion takes its
  head from: idle, walk, attack, skill, and now hit too. So the face is identical in every motion of a view.
  - **down and diag_down:** a face 1-2 px wider than before, framed by bangs from a centre part. Each eye has a dark
    lash line over a purple iris and a white catch light. Also brows, a pink blush on each cheek, a soft nose
    shadow and a 2 px mouth.
  - **side:** the eye has a lash line, an iris and a highlight, plus a brow, a mouth corner and a blush.
  - **diag_up and up:** the back of the head, with the braid gathered at the nape.
  - **Every view:** the flower pin, with its gold bead and red tassel, on the back-left of the head, as in the design
    still.
  - 18 colours are fixed for the head and the talisman. The rest of the body is k-means to 16, so the palette is 34
    colours, 15 of them reusing existing keys.
- **Braid.** The walk now locks idle frame 0 down to 68% of the body height, which takes in the braid's length.
  Before, it stopped at 62%, so the braid swayed with the AI's noise. The ribbon end below the lock still moves a
  little.
- **Talisman.**
  - In idle and walk, the AI's yellow blob by her face becomes one clean 3x4 talisman (yellow paper, shaded corners,
    a red mark down the middle).
  - In the attack and skill frames, every talisman-yellow blob away from her body's middle column is redrawn the same
    way. Bits a few pixels apart count as one talisman. The sash's tucked talismans are left as they are.
- **Hair edges.** Dark green fringe pixels are now keyed out as well (green leading red and blue by 5 or more, with
  both under 90).

New images:
- `dosa_ai2_face.png`: the five heads at 8x. The top row is round 7, the bottom row round 8.
- `dosa_ai2_views.png`: the five idle views at 4x, round 7 against round 8.
- `dosa_ai_views.png`, `dosa_ai_walk.gif`, `dosa_ai_attack.gif`, `dosa_ai_skill.gif`, `dosa_ai_game.png`: refreshed
  (the old male 도사 against the current frames).

### Still imperfect / left over
- **`up_fall` still has to be generated** once the usage limit resets. The up and diag_up falls still use the down
  fall.
- roll and fall frames are not locked, because the body turns over. Their faces are the AI's own small ones.
- The ribbon end and the sleeve edges still move a little in the walk below the locked rows.
- The talisman stamp is 3x4. At game size it reads as a yellow card rather than showing its mark.
- The head stamps are fixed pixels on a 45-row body, so retuning the body height means redrawing them.

## Round 9: the AI head is back

The user found the round-8 hand-drawn heads flatter than the AI's own. So every view's locked head is once again
idle frame 0 exactly as the AI drew it: its hair strands, braid texture and face. There is still one head per view,
so nothing boils.

The only touches, in `do_ai.py` `TOUCH`:
- **down:** a 1 px catch light on top of each 1x2 eye, and 1 px of mouth.
- **diag_down:** a 1 px catch light beside each single-pixel eye, inside the face, and 1 px of mouth.
- **side, diag_up and up:** untouched, apart from the green-fringe keying all frames get.

Kept from round 8: the clean talismans, the dark-green fringe keying, the walk lock down to 68% (now over the AI
braid), and hit taking the idle head. `dosa_face.py` is no longer used.

The palette is 27 colours: 22 k-means colours plus white, mouth red and the talisman's three colours. Frame counts,
`DO_TIMING` and `FIRES` are unchanged, the golden holds, and `./verify` passes.

- `dosa_ai3_face.png`: the five heads at 8x, with one row each for round 7, round 8 and round 9.
- `dosa_ai3_views.png`: the five idle views at 4x for the same three rounds.
- `dosa_ai_views.png`, `dosa_ai_walk.gif`, `dosa_ai_attack.gif`, `dosa_ai_skill.gif`: refreshed.

The leftover from round 7 stands: `up_fall` still needs its own row once the usage limit resets.
