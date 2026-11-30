# dosa-hand: the 도사 redrawn by hand, the way the archer's round 3 was done

Brief: `docs/sessions/hand-redraw.md` (H2). The reference is the AI still `ref_ai/dosa_f/raw.png`. **All 220 frames
(seven motions, five views) are now put together from hand-drawn parts. None of the AI frames' pixels are left.**
The way of working is `docs/ART.md`'s: shrinking is an unbiased sample and pixel art is a bias, so the head, the
braid and its ribbon, the talisman and the sleeves are drawn larger than their share, and what does not read at 47 px
is left out. The original is close to a side view; the game's views stay as `docs/CONCEPT.md` has them.

These stay the same: canvas (40x50, the actions 64x66), the feet row, the ground shadow's row, frame names and
counts, `DO_TIMING`, `DOAI_ACTS`, `FIRES`. Only the `doai_*` grids inside the dosa-ai block changed, plus her lines in
`ArtChecks.KEEP`. The golden holds:

```
art checks: 599 of 3249 pictures meet A5-A7 (the rest held at their baseline); 220 got better than their baseline (./verify --update-art-baseline to keep it); PALETTE has 66 near pairs (reported) (selftest ok)
replay: deterministic and matches golden (검객: won in segment 5 at 629.6s, hp 2, 240 down, 10 cards; 도사,큰부채:급소상,화2:숯불,삼작노리개,금1:쇳소리: dead in segment 2 at 179.8s, hp 0, 73 down, 3 cards; ...)
screen: PASS
verify: PASS
```

Before this branch 379 pictures met A5-A7; the 220 more are hers. `tools/art_baseline.json` is not touched, as the
brief asks: her lines still allow the old counts until the baseline is lowered after the merge.

## Files

Every sheet has the original first, then the frames before (dosa-ai round 9), then the hand-drawn ones.

- `dosa_hand_views.png`: the original at the figures' height, then idle frame 0 in the five views at 4x (before on
  top, hand-drawn below). `dosa_hand_views_1x.png` is the same at game size.
- `dosa_hand_side.png`: the side view alone at 8x: original, before, hand-drawn.
- `dosa_hand_with_archer.png`: the archer's round 3 and the 도사 side by side (down, side, up): one game.
- `dosa_hand_walk.gif`, `dosa_hand_attack.gif`, `dosa_hand_skill.gif`, `dosa_hand_roll.gif`, `dosa_hand_hit.gif`,
  `dosa_hand_fall.gif`: down, side and up as before / hand-drawn pairs, at twice the game's frame lengths.
  `dosa_hand_walk_side.gif` has the original's walk row beside the side walk. `dosa_hand_walk.png`,
  `dosa_hand_attack.png`, `dosa_hand_skill.png` and `dosa_hand_fall.png` are stills of the same.
- `dosa_hand_game_crop.png`: the 도사 from `--bot --build=도사 --seed=3` at steps 300, 600, 900, 1200 and 1500, the
  same moments before (top) and now (below), at 2x of the screenshot, with the original at the same height on the
  left. The bottom strip is the screenshot's own size. `dosa_hand_game.png` is the whole screen at step 900.
- `dosa_hand_grounds.png`: on a light and on a dark ground, the last three tiles flipped.
  `dosa_hand_silhouette.png`: the original, the five views and three attack and skill poses in one colour.

## How it is built (`C:\workspace\sprite-tools\pilot\do_hand.py`)

Command: `python do_hand.py hd/r <worktree>/src/art/sprites.gd --write` (the Python of `sprite-tools/.venv`).
`do_hand_lib.py` is a copy of the archer's `hand3_lib.py` (which is not modified) with her colours and one addition:
a section can be written as picture rows (`= y`, then `|....kkhh...` one row per line), which is easier to draw a
whole figure in than `y x text` runs. `hand_do/*.txt` is the hand-drawn layer: one file per view, `common.txt` (one
leg in four poses) and `fall.txt` (the figure lying on the ground). That is 7596 hand-placed pixels. `do_hand_docs.py`
makes the pictures above; `do_hand_sheets.py` and `win.py` are what the rounds of looking used. A copy of all of it is
in the sessions' shared notes folder under `dosa-hand/`.

Each view has these parts, painted in this order: `back` (what hangs behind: the ribbon in the front views, the braid
in profile), the legs, `body` (head, torso, skirt; no arms), `front` (the braid over her back in the back views), and
an arm set. A frame names its arm set and how the upper body sits over the legs:

| motion | how a frame is made |
|---|---|
| idle | the standing arms (`arms`): one sleeve hanging, the other hand holding a talisman up. The body sinks one pixel on the breath out; the legs stay. |
| walk | walking legs under the same body, with a 1 px bob. The braid's end and its ribbon swing a pixel a beat after the step. The side view has eight drawn leg poses with the far leg in shadow. |
| attack | ready, `wind` (the talisman drawn back over the head, held: the warning), the snap, `throw` on frame 3 where `FIRES` lets it go (the hand is empty; the game draws the talisman that flies), the hand held out, `tuck` (both sleeves down), ready again with a new talisman. The head leans back a pixel on the wind-up and forward on the throw. |
| skill | ready, `raise` (the talisman held straight up, 5 px higher than the wind-up, the hold), `slam` on frame 2 (the hand brought down and forward, the body 2 px lower), held, `tuck`, ready. |
| roll | a duck, not a ball, as the archer's: the body sinks up to 9 px over the legs, up to 4 rows of the torso and skirt go, the head leans the way she faces, both sleeves down. |
| hit | `flung`: the talisman arm thrown out, the head back up to 2 px. |
| fall | the flinch, two ducks, then `fall.txt`'s figure lying face down. |

**Palette: 13 colours, every key already in `PALETTE`.** Outline `k`, hair `Ē` with its light `ǳ`, violet `)`
(#63497d: the under-robe, the trousers, the eyes, the hair's shine; `ǳ` is its shadow), skin `š` `S`, red `Ǹ` `ȃ`
(sash, ribbon, the pin's tassel, the talisman's mark), warm white `Ā` with ivory `I` (the robe), talisman yellow `F`
with gold `Y` (the bell), lavender `п` (the robe's cloud band). The outline, hair, skin, reds and whites are the
archer's own keys. The 19 keys the AI frames had added to `PALETTE` (the dosa-ai block there) are used by nothing any
more and are removed; `PALETTE`'s near pairs went from 67 to 66.

## What was taken from the original

| the original | hand-drawn |
|---|---|
| Long black hair, centre-parted, gathered into a thick braid to the hip | A head 16 px wide and 17 rows tall, the archer's face size. A parted fringe in the front views. The braid is 3 px of alternating hair and hair-light, down the back in the back views and behind her in profile. |
| A big red ribbon at the braid's end | A bow of two loops, a knot and two tails, about 10 px wide. In the front views, where the braid is behind her, the bow shows beside the skirt on the left. |
| A white flower pin with a red tassel | A 2x2 white flower and a 3 px red tassel on her right side of the head, in every view. |
| A yellow talisman held up by the cheek, red writing | A 3x5 yellow slip with a red mark, held up beside the head (front and back views) or out in front of the face (profile). |
| A white open 도포 over a violet under-robe, white inner collar | White robe with an ivory shadow on the right. In the front views a violet strip from the V collar to the hem. |
| Wide sleeves with a lavender cloud band | Sleeves 4 to 5 px wide; the raised arm's sleeve hangs from the forearm as a block. The band is broken dashes of lavender near the cuff and the hem. |
| A red sash with talismans tucked in, tails hanging | A 3-row sash, two 2x2 yellow slips above it, two red tails below it in the front views. |
| A brass bell on a red cord with a red tassel | A 3x3 gold bell with a highlight and a 2 px red tassel, on the right front of the skirt. |
| Violet trousers, cream wraps crossed over them, dark shoes with a pale sole | Violet legs crossed by two cream bands, a dark shoe on an ivory sole. |

## Checks over 220 frames

| check | result |
|---|---|
| colours ≤ 16, no two closer than ΔE 3 (A6) | 11 to 13 per frame, 13 in all, no near pair |
| the silhouette's edge is one colour (A7) | every frame |
| A5, no pixel alone | 0 in all 220 frames, with the eyes' lights in `ArtChecks.KEEP` |
| frames that failed | none |

- **Kept on purpose**: the eyes' lights, 215 pixels in 129 frames (two in the front views, one in profile). Each
  view's file names them in `[lights]`, and `do_hand.py --write` writes them into `ArtChecks.KEEP` between its two
  marker lines (`# --- dosa: begin ... end ---`), one line per picture.
- **Joined by a last pass** (`delone`), where putting parts together leaves a pixel alone: 130 pixels over 61 frames,
  at most 6 in a frame. 83 of them are in the roll and the fall, where rows of the body are taken out. None are in
  idle or hit. The rest are where the swinging ribbon uncovers half of the hem's band, or an arm covers half of a
  2 px detail.
- Where a part's colour reaches the silhouette's edge after parts are put together, the outline steps out one pixel:
  137 pixels, 119 of them in the roll and the fall.

## Rounds of looking and fixing: nine

Each one rendered sheets at 4x to 8x; from the third on, the game.

1. The front view at 8x beside the archer and the frame before. Fixed: the raised sleeve was a block with a notch,
   the ribbon a scribble, five single pixels.
2. The profile, then all five standing figures at 6x.
3. The first pass of every motion (attack in five views, walk, skill, hit, roll, fall) and the first game screenshot.
4. Four violets tried for the under-robe; `)` taken, because the mauve the archer's trousers use sat too close to the
   brown ground and too far from the original's violet. The hair got a lighter plane and a violet shine, and strands
   that run to the braid in the back views. The profile's face redrawn (no ear, a 2 px mouth). The sash's tails. The
   flinch with one arm instead of a scarecrow's two. A bigger lying figure.
5. The bow redrawn as loops, knot and tails. The jaw tapers in the front view (the hair goes behind the neck). The
   bell.
6. The checks' single pixels, looked at one by one in a text window of the frame (`win.py`) and redrawn. A bug: the
   walk's swing moved the skirt too.
7. On a light and a dark ground, flipped, and in one colour. The silhouette was a block from shoulder to hem, so the
   hanging sleeve now stands off the waist with a see-through gap in the front and back views.
8. The game at five moments, the frames before beside the hand-drawn ones, and 8x beside the original and the archer.
9. The final sheets, the stills of every motion, and `./verify`.

## Verdict at game size

**Against the frames before: clearly better**, and more so in the game than at 4x (`dosa_hand_game_crop.png`).
- Before, she was a smear of cream, dark red and purple with no face; the braid, the talisman and the sash could not
  be told apart. Now she is flat masses the eye separates at once: a dark head, a white robe, a red sash and bow, a
  yellow talisman. On 숯가마골's brown ground the white robe is the brightest thing on the screen.
- She has a face in every view that shows it, and the same head in every motion.
- Standing, walking, throwing, laying the ring, ducking and falling look like one character, and like the archer's
  kin (`dosa_hand_with_archer.png`).

**Against the original: the impression is there, the richness and the build are not.**
- Kept: the black hair and braid with a big red bow, the flower pin, the raised talisman, the white robe over violet,
  the red sash with yellow slips, the bell, the banded sleeves.
- Not kept, and why:
  - Her build. The original is about five heads tall with long legs; she is under three, as the archer is.
  - The braid's weight. The original's is as thick as her arm and twisted; this one is 3 px of zigzag.
  - The robe's cloud embroidery (it is dashes), its folds, and the under-robe's gold-edged panel.
  - The talisman's writing (one red mark) and the three slips fanned in the sash (two squares).
  - The bell's shape and its cord's knots. It is a gold dot with a red tail, and the profile's sleeve half hides it.
  - The cream wraps crossed in an X. They are two bands.
  - The blush and the brow. The face is the archer's with violet eyes.
  - The braid in the front views. It is behind her, so only the bow shows, beside the skirt; that is a cheat.

**Still imperfect in the motions:**
- The legs do not step in the attack or the skill; only the arm, the head and a 1 to 2 px sink move. The AI frames
  had a lunge.
- Frames 3 to 6 of the attack share one arm; only the body's lean changes between them.
- The skirt, the sleeves and the bell do not swing in the walk. Only the braid's end does.
- The roll is a duck. In the back views it reads as a crouch more than a dodge.
- The lying figure is the same in every view, head to the right.
- In profile the raised arm of the skill crosses the hair in front of the ear.

## For whoever merges

- `./verify --update-art-baseline` was not run, as the brief asks. It will keep 220 better lines.
- `sprites.gd`: the `doai_*` grids and the comment above them changed, and the dosa-ai block in `PALETTE` (19 unused
  keys) is gone. Nothing else. The comment over `_dosa_ai()` still says "from AI generations"; it is outside the
  block, so it is left as it is.
- `tools/art_checks.gd`: 129 `KEEP` lines between `# --- dosa: begin ---` and `# --- dosa: end ---`, right after the
  archer's block. If the 검객's session adds its own block at the same place, both blocks stay.
- Her portrait (`portrait_dosa`) is still the AI one and is not part of this.

## Round 2: the 3/4 face, bare hands while standing, dark trousers (branch `claude/dosa-hand-2`)

The user's feedback on round 1, after it was merged: the diagonal's face looked like a skull and was frightening; she
should not hold the talisman while she only stands; and the original's dark violet trousers and wraps were missing.
Canvas, feet row, frame names and counts, `DO_TIMING`, `DOAI_ACTS` and `FIRES` are as they were. Only the `doai_*`
grids and her `ArtChecks.KEEP` lines changed. `tools/art_baseline.json` is not touched.

Pictures (round 1 first, then round 2):
- `dosa_hand2_views.png`: the original, then idle frame 0 in the five views at 4x, round 1 on top and round 2 below.
  `dosa_hand2_views_1x.png` is the same at game size.
- `dosa_hand2_face.png`: the heads at 8x. Top row: the diagonal's face in round 1, in round 2, and round 2's front
  face that it has to match. Bottom row: the back diagonal in round 1 and round 2, and round 2's profile.
- `dosa_hand2_diag.png`: the diagonal's walk and attack, round 1 over round 2. `dosa_hand2_walk.gif` and
  `dosa_hand2_attack.gif`: down, diagonal and side as round 1 / round 2 pairs.
- `dosa_hand2_game_crop.png`: the game at steps 300, 600, 900, 1200 and 1500 of `--bot --build=도사 --seed=3`, round 1
  on top and round 2 below, the screenshot's own size in the bottom strip. `dosa_hand2_game.png` is the whole screen
  at step 900. `dosa_hand2_grounds.png`: round 2 on a light and a dark ground, the last two tiles flipped.

### 1 and 2. The diagonal's face

Why round 1 read as a skull: the face was 8 px wide where the front face is 10, and both eyes were drawn whole in
it, 2 px apart, so two dark blocks filled most of a narrow face.

Round 2 draws it as a 3/4 face. The rule, with columns counted from the head's left outline column x0 (here 14) and
the eyes' top row e (here 11):

| part | rule |
|---|---|
| skin | 10 px wide on the eye rows, x0+5 to x0+14: as wide as the front face, pushed 2 px to the side she faces. The far cheek is the head's edge; a lock of hair covers that edge only above the eyes, so the cheek steps out under it. |
| near eye | 2 px wide and 3 rows, at x0+7 and x0+8: light then dark, dark dark, iris iris. The same block as an eye of the front face. |
| far eye | a 1 px column at x0+13, three rows of the outline colour, no light. One pixel of skin lies beyond it (x0+14): the far cheek's contour. |
| between the eyes | 4 px, the same as in the front face. |
| mouth | 2 px on one row, at x0+10 and x0+11: 3 px further to the facing side than in the front face. |
| cheeks | the full 10 px for two rows under the eyes, then 8, 6 and 4: round. |
| shading | one skin colour and one shadow. The shadow is the mouth and the neck only; nothing is drawn round the eyes. |
| back diagonal | no eye. A sliver of cheek 2 px wide in one skin colour (round 1 had a shadow on it). |

The same rule is in the sessions' shared notes folder as `face-three-quarter-rule.md`, with the face drawn out in
text, for the 검객's and the 궁수's sessions. Only the near eye's light is a kept single pixel now, so the
diagonal has one line of `KEEP` per frame instead of two: 172 kept pixels in 129 frames.

### 3. No talisman while standing

- idle and walk: both sleeves hang, the hands show under the cuffs (`[arms]` is `@ tuck` in every view; in profile
  the near sleeve hangs a little behind the middle of the body so the sash, the slips and the bell show in front).
- attack: frame 0 takes the talisman out and holds it by the cheek (`ready`, round 1's standing pose), then the
  wind-up, the throw on frame 3, the empty hand, sleeves down. skill: frame 0 `ready`, the raise, the slam on frame 2.
- The roll, the hit and the fall hold nothing, as before.

### 4. The trousers and the wraps

- The legs are the original's: dark violet trousers (`ǳ`, the colour that was already the violet's shadow) gathered
  into leggings, cream wraps crossed over them, a dark shoe (`Ē`) on an ivory sole. Round 1 had lighter violet legs
  with two cream bands.
- The cross is an X of 3 rows on a 3 px leg in the front and back views. In profile the leg slants and a cross
  breaks into single pixels, so there it is two bands.
- The robe is one row shorter (the plain row between the cloud band and the hem went), so three rows of trousers
  show under it instead of two. The far leg is a step darker.
- **A8 held without brightening anything**: the actors' split from the ground is 16.5 in 숯가마골 and 21.0 in 저승
  어귀, the baseline's own numbers.

### Checks and rounds

13 colours, the same keys as round 1. A5-A7 hold in all 220 frames (the last pass joined 118 pixels over 65 frames,
at most 6 in one, none in idle; the outline stepped out by 135 pixels, 114 of them in the roll and the fall).

```
art checks: 819 of 3249 pictures meet A5-A7 (the rest held at their baseline); 36 got better than their baseline (./verify --update-art-baseline to keep it); PALETTE has 66 near pairs (reported) (selftest ok)
replay: deterministic and matches golden (검객: won in segment 5 at 629.6s, hp 2, 240 down, 10 cards; 도사,큰부채:급소상,화2:숯불,삼작노리개,금1:쇳소리: dead in segment 2 at 179.8s, hp 0, 73 down, 3 cards; 검객,큰부채,화1: won in se
screen: the walking ground's L* sd / the actors' L* split from the ground round them, by place: sutgamagol 4.1/16.5 mulangae 3.9/20.9 soebu 4.1/24.4 jeo 4.7/21.0
screen: PASS
verify: PASS
```

Four rounds of looking: (1) the three changes at 6x, with banded and crossed wraps side by side; (2) the diagonal at
8x beside round 1's and the front face, and the shorter robe; (3) the single pixels the hanging sleeve left in
profile (the sleeve moved 2 px back, the bell 1 px forward) and every motion's first frames; (4) the game at five
moments beside round 1, and the final sheets.

### Still imperfect after round 2

- The far eye is three dark pixels with no iris: at 8x it can read as part of the face's edge. A 1 px iris would be a
  pixel alone (A5).
- With nothing in her hands she is less her own while standing; the braid, the bow and the robe carry her.
- The wraps are an X in four views and bands in profile.
- What round 1 listed under the motions still stands (the legs do not step in the attack, the roll is a duck).
