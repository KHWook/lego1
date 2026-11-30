# The 검객 redrawn by hand (H1)

The brief is `docs/sessions/hand-redraw.md`: do for the swordsman what round 3 did for the archer
(`docs/shots/archer-rebake.md`). The AI still `docs/shots/ref_ai/swordsman/raw.png` is the reference, with its
checklist in `docs/shots/ref_ai/README.md`. None of its pixels are used. **All 220 frames (five views; idle, walk,
attack, dash, roll, hit, fall) are now put together from hand-drawn parts**, and the way of working is
`docs/ART.md`'s: pick what is drawn large, leave out what does not read at 49 px.

These stay the same: the 40x50 and 64x66 canvases, the feet row (48), the frame names and counts, `MD_TIMING`,
`FIRES`, the afterimages of the dash and the roll. The golden holds:

```
art checks: 599 of 3249 pictures meet A5-A7 (the rest held at their baseline); 220 got better than their baseline (./verify --update-art-baseline to keep it); PALETTE has 67 near pairs (reported) (selftest ok)
replay: deterministic and matches golden (검객: won in segment 5 at 629.6s, hp 2, 240 down, 10 cards; ...)
screen: the walking ground's L* sd / the actors' L* split from the ground round them, by place: sutgamagol 4.1/16.5 mulangae 3.9/20.9 soebu 4.1/24.4 jeo 4.7/21.0
screen: PASS
verify: PASS
```

Before this branch the art line read 379 of 3249: the 220 swordsman frames are the difference, and each of them
meets A5, A6 and A7 outright. `tools/art_baseline.json` is not touched (the brief leaves it to whoever merges).

## Files

Every sheet has the original first, then the frames before, then the hand-drawn ones.

- `swordsman_hand_views.png`: the original at the figures' height, then idle frame 0 in the five views at 4x (before
  on top, now below). `swordsman_hand_views_1x.png` is the same at game size.
- `swordsman_hand_side.png`: the side view alone at 8x: original, before, now.
- `swordsman_hand_walk_side.gif`: the original's walk row, before and now, side view. `swordsman_hand_walk.gif` is
  down and up as pairs. `swordsman_hand_walk.png` lays the side walk out still (original, before, now) and the down
  walk under it.
- `swordsman_hand_attack.gif`, `_dash.gif`, `_roll.gif`, `_hit.gif`, `_fall.gif`: down, side and up as before / now
  pairs, at twice the game's frame lengths. `swordsman_hand_attack.png` has the original's six attack frames, the
  side attack before and now, and the down and up attacks now. `swordsman_hand_dash_fall.png` is the side dash and
  the fall, before over now.
- `swordsman_hand_game_crop.png`: the swordsman from `--bot --seed=3` at steps 300, 600, 900, 1200 and 1500, the same
  moments before (top) and now (below) at 2x of the screenshot, the original at the same height on the left. The
  bottom strip is the screenshot's own size. `swordsman_hand_game.png` is the whole screen at step 900.
- `swordsman_hand_grounds.png`: the five views on a light and on a dark ground, the last three tiles flipped.
  `swordsman_hand_silhouette.png`: the original and the five views in one colour.

## How it is built (`C:\workspace\sprite-tools\pilot\md_hand.py`)

Command: `python md_hand.py rb/md1 <worktree>/src/art/sprites.gd --write`. It reads `hand_md/*.txt` through
`hand_md_lib.py` (a copy of the archer's `hand3_lib.py` with the swordsman's colours; the archer's files are not
modified). A copy of the script, the library, the sheet maker (`md_sheets.py`) and the layer is in the sessions'
shared notes folder under `swordsman-hand/`.

The layer is one text file per view plus three shared ones, in sections, one character a pixel, 5845 hand-placed
pixels in all. A section is written as grid lines (`|...kww..`) or runs, and can include another section moved or
mirrored.

| file | what it holds |
|---|---|
| `down`, `diag_down`, `side`, `diag_up`, `up` | the head (face, hair, bead string; the gat comes from `common`), the body, the skirt, the resting arms, the scabbard and the hilt, the sash's tails, the eyes hurt and shut, the eyes' lights |
| `common` | the gat on and off the head, the boots and the legs of the front and back views |
| `arms` | the sword arm in nine poses, the sword at five angles, the slash's trail |
| `fall` | the figure lying on its back and on its face |

**The poses are the old ones.** The swordsman was not whole frames before: `_swordsman()` in `sprites.gd` laid
part grids by a table for each frame (how far the body sinks, which legs, where the sword arm and the sword go).
`md_hand.py` carries those tables over as they were and lays the new parts by them, so every frame does what it
did on the same tick. Three things changed in how a pose is read:

- The gat no longer moves alone. The head (gat, face, beads) lags the body by at most a pixel, where the gat used
  to lag by up to three. With the brim right over the eyes, a gat that sinks covers them.
- The walk's bob is 0 or 1 px down, never up. The crown's top is the canvas's top row.
- When the body sinks more than two rows the skirt loses rows from its middle and the hem spreads, so the hem stays
  above the shoes instead of going through the ground.

**In `sprites.gd`** the frames are `mdh_<view>_<act><i>` inside the block `# --- swordsman-hand: begin/end ---`
(written by the script), and `_swordsman()` puts them under the painter's `md_swordsman_*` names, with the dash's
and the roll's afterimages as before (`MDH_GHOSTS`). The 67 part grids that only the old swordsman used are gone
(`md_*_upper`, `md_arm_*`, `md_side_arm_*`, `md_legs_*`, `md_side_legs_*`, `md_skirt_*`, `md_side_skirt_*`, `md_gat*`,
`md_knot*`, `md_cord*`, `md_eyes_*`, `md_eye_lit`, `md_fallen*`, `md_sword_hip`, `sw_*`, `sm_up`), with `MD_PARTS`,
`_md()` and their three names in `LIT`. They had to go: a grid no frame uses counts as a picture of its own in the
art checks, and 66 of the 67 would have failed as new pictures. `md_nose`, `sm_down`, `sm_side` and `swd_hip_side`
stay, because other frames use them.

**Palette: 16 solid colours, every key already in `PALETTE`.** Outline `k`; hair and gat `Ē` with its light `ǳ`
(the archer's hair); skin `š`, `S` (the archer's); the robe `p` with a soft shade `i`, the tiers' line `I` and a
fold `T`; the vest `C`, `D`; the sash `Ǹ`, `ȃ` (the archer's reds); gold `Y`; the grip `n`; steel `a` (its shadow
is the robe's `I`). See-through, not counted by the checks: the brim's rim and the head under the brim `u`, the
slash trail `:` `;`, and **one new key, `ʉ`** (the brim's inside, alpha 0.4), added in its own block in `PALETTE`
right before the archer's. `u` at 0.62 made the brim a dark slab; at 0.4 the ground shows through, which is what
the original's brim does.

## What was taken from the original

| the original | now |
|---|---|
| A wide gat, its brim a see-through mesh, a tall crown with a lighter band at its foot | The brim is an ellipse 36 px wide and 7 tall (the head is 16 wide), all see-through: a darker rim round a thinner inside, and the head showing through its near half as a darker patch. The crown is 8 px wide and 9 tall, solid, with a lit top and a light band where it meets the brim. Before, the brim was a slab 40 wide and 4 tall. |
| A large head under the hat: face, big eye, hair round it | The head has the archer's size and face (16 px wide, the eyes 2 x 3 with a light on top and a purple bottom row, a 2 px mouth), so the two read as one game. The brim's front edge is the brow. Before, the head was 10 px wide. |
| A bead string, gold and brown, hanging from the hat past the collar | A 1 px gold string from the brim down the cheek, in beads of 2 px with the hair showing between, ending in a 2 x 2 gold weight on the chest. Both sides in the front view, the near side in the others. |
| A cream robe: the sleeve a big puffed shape, the skirt wide with a tiered hem | The sleeves are the widest thing below the hat (9 px each in the front view, 13 in the side view, where the sleeve hangs behind the back). The skirt flares from 14 px to 24 with one tier line and a soft hem. |
| A navy vest with a white collar | Navy panels either side of the robe's white front (3 px each), a white V at the neck; the whole back of the vest in the back views; a strip at the chest in the side view. |
| A red sash, its knot hanging as two tails | A 2-row sash and a 2 px tail down the front of the skirt for 8 rows, which swings a pixel with the body. |
| The hand on the hilt; a dark scabbard with gold fittings | In the side view the near hand rests at the hilt, with the gold guard in front of it. The scabbard is a dark bar 2 px thick with a gold tip that sticks out past the skirt: to the right from the front, to the left from behind, backward in the side view. When the sword is drawn the hilt goes and the empty scabbard stays. |
| Black hair in locks | Hair either side of the face, a bob behind the profile with three highlight strands, the back of the head with strands and a bare nape. |

## Checks

| check | result |
|---|---|
| A5, no pixel alone | 0 in all 220 frames. The eyes' lights (190 pixels in 114 frames) are in `ArtChecks.KEEP` between the two `swordsman` marker lines, written by `md_hand.py --write`. |
| A6, colours ≤ 16 and none nearer than ΔE 3 | 9 to 16 solid colours a frame, 16 in all, no near pair |
| A7, one outline colour | the silhouette's edge is `k` in every frame |
| A8, the actors' L* split from the ground | 16.5 / 20.9 / 24.4 / 21.0 against baselines 15.7 / 20.5 / 23.8 / 20.9 (숯가마골, 물안개 나루, 쇠부리터, 저승 어귀) |
| frames that failed | none |

Where parts overlap, a last pass (`delone`) gives a pixel left alone the colour most common around it: 474 pixels
over 149 frames, at most 12 in one. They are mostly the shade pixel of a trouser leg when the skirt covers the rows
above it, and the corner of an arm's shade over the body.

**A8 shaped the design.** The first complete version was closer to the original in its dark parts: a solid rim on
the brim, a vest across the whole chest, tall black boots, an outline round every part. It passed A5 to A7 and
failed A8 in all four places (10.3 / 11.0 / 17.5 / 10.7). A8 compares the mean lightness of each body with the
ground round it, and that figure's mean (L* 38 to 44) sat on the ground's. The figure before was mostly robe
(L* 50 to 57), because its outline was tan, not the outline colour. With one dark outline (A7) on a 49 px figure,
35 % of the pixels were outline. What brought the mean back, in the order it was done:

1. The brim's rim became see-through (it was about 85 outline pixels), and so did the head under the brim.
2. The vest opened: the robe's white front shows between two navy panels. Later the panels went from 4 px to 3,
   and the back of the vest lost a column each side.
3. White trousers show under the hem above low dark shoes, as before this branch, instead of the original's boots.
4. Parts lost the outline they had against the body: the torso's sides, the scabbard and hilt over the skirt, the
   sleeves' inner edges. `md_hand.py` adds the outline wherever a colour ends up on the silhouette.
5. An arm's outline that lands on the body is drawn as a fold of the robe (`T`), not the outline colour, and goes
   back to the outline wherever it turns out to be on the silhouette's edge.
6. The robe's white is `p` with `i` for its shade (the brightest pair `PALETTE` has), not the archer's warmer `Ā`
   and `I`. `I` is kept for the tier line.
7. The sleeves and the skirt got wider, the sword arm's poses got a deeper sleeve, and the side body shows the
   robe's shoulder where the vest's armhole is.

The margin is thin in 저승 어귀 (21.0 against a floor of 20.7). A change that darkens the swordsman will meet it.

## Rounds of looking and fixing

Ten. Each rendered sheets at 4x to 9x; from the fourth on, the game.

1. The front view, drawn and looked at beside the archer and the old swordsman at 8x.
2. The five standing views. Fixed: the scabbard was a thin brown stick (now dark, 2 px, gold tip), the beads read as
   braids, the side sleeve covered the vest.
3. The pose tables carried over and all 220 frames put together. Fixed: the lying figure, the files' first single
   pixels.
4. Idle at 7x and the fall. The boots and the hem moved, the beads were shortened to end on the chest, the vest's
   shade and the sash lost single pixels. Wired into `sprites.gd`; first screenshot of the game beside the archer.
5. The original beside the side view at the same height. The hair behind the profile grew, the side sleeve lost a
   pointed corner, and the thinner see-through key came in for the brim.
6. Walk, attack, dash and hit at 4x. The hurt and shut eyes were drawn (the hit and the fall had open eyes), and
   the causes of single pixels were redrawn in the files.
7. Flipped, on a light and a dark ground, and as a silhouette.
8. `./verify` failed A8. The dark parts were taken back as listed above (steps 1 to 4), measuring after each.
9. The robe's whites, the folds for arms over the body, the skirt's spread in a crouch, the deeper sleeves on the
   sword arm (steps 5 to 7).
10. The side's shoulder, the nape, the narrower panels. A8 passes. Final sheets, and the game at five moments
    before and now.

## Verdict at game size

**Against the frames before: clearly better.** `swordsman_hand_game_crop.png` shows it at the screenshot's own size.

- The head is a head. Before, a 10 px face sat under a slab; now the face has the archer's size and eyes, and the
  two characters stand side by side as one game.
- The gat reads as a gat: a dark crown on a veil the ground shows through.
- The figure is flat masses the eye separates at once: dark hat and hair, skin, white robe, red sash, dark scabbard
  with a gold tip. Before, the robe was a field of single shade pixels (61 pixels alone in the front idle frame).
- Standing, walking, cutting, dashing, rolling, being hit and falling are one character.

**Against the original: the silhouette and the colours are there, the weight of the dark parts is not.**

- Kept: the wide see-through gat with a tall crown, the gold bead string, the big white sleeve and wide skirt, navy
  at the chest, the red sash with a hanging tail, the dark scabbard with gold, the hand at the hilt in profile.
- Not kept, and why:
  - The vest's size. The original's vest covers the chest; here it is two narrow panels in front and a strip in
    profile. A8, above.
  - The black boots. White trousers and low shoes. A8.
  - A hard rim line on the brim. The rim is a darker see-through band. A8, and A7 would not allow a lit rim.
  - The brim on a dark ground. A dark veil on a dark ground disappears, and the crown reads as a small hat
    (`swordsman_hand_grounds.png`). The game's grounds are mid tones.
  - The crown's woven texture, the brim's mesh, its purple tint. One see-through key and two hair colours.
  - The hair's volume and its separate locks; the ear, the thick eyebrow and the blush in the front view.
  - The beads' gold and brown in turn. Gold beads with hair between them: a 1 px brown bead beside dark hair was
    a gap, and a lone pixel.
  - The sleeve's 3 or 4 fold lines and the hem's second tier. One soft shade and one tier line: the robe is the
    place the eye rests.
  - The scabbard's decorated panel and the sash's knot.

**Still imperfect in the motions:**

- The body is rigid: only the sword arm, the head's lag, the hem and the tail move. The original's attack row leans
  the body back for the wind-up and tips the brim; here the wind-up sinks 2 px.
- The lunge is shallow. The body drops 3 px and goes forward 3 with the feet wide, but the skirt hides the knees.
  `docs/shots/ref_ai/README.md` asks for the original's deep lunge; that needs legs drawn through the skirt.
- The slash trail is see-through only, fainter than the solid white it was. A solid trail would put a second colour
  on the silhouette's edge (A7).
- Where the brim passes over a raised hand or the blade, those pixels are the outline colour: the brim hides them.
- In the front and back walks the arms do not swing; in the side walk the sleeve moves 1 px.
- The lying figure is small beside the standing one (its head is 11 px, the standing head 16) and is the same in
  every view but for lying face down.
- The sword arm's sleeves are still thinner than the resting ones.

## For whoever merges

- `./verify --update-art-baseline` lowers the 220 `md_swordsman_*` lines and raises nothing.
- `docs/DECISIONS.md` has no entry for this yet (both hand sessions would add at its end). What to record: the
  swordsman is whole frames from `md_hand.py`, the old parts are gone, `ʉ` is new, and A8 is why the vest is open
  and the legs are white.
- `_pose()` still names `md_eyes_hurt` and the like for the composed archer and dosa frames, which `_archer_ai()`
  and `_dosa_ai()` replace before anything draws them. It is shared code and was left alone.
- If the vest should cover the chest as in the original, A8's baseline has to give: measured, that figure is
  about 2 L* under the line in 저승 어귀.

## Round 2: a lean figure, a three-quarter face

The user's feedback on round 1 (2026-11-30): at 4x the robe and the sleeves are a big white bell, "like a
marshmallow", and on the diagonal views both eyes sit whole inside the face. This round answers those two. The vest,
the boots and the brim's rim stay as round 1 left them: they wait for A8 to be measured another way (see below).

The same things stay the same: canvases, feet row, frame names and counts, `MD_TIMING`, `FIRES`, the palette (the same
16 solid colours and 3 see-through keys). Only the `mdh_*` grids and the swordsman's lines in `ArtChecks.KEEP` changed.
The layer is `hand_md/*.txt` as before (5413 hand-placed pixels); round 1's layer is kept beside it as `hand_md_r1/`.

### Files

- `swordsman_hand2_views.png`: the original, then idle frame 0 in the five views at 4x, round 1 on top and round 2
  below. `swordsman_hand2_views_1x.png` is the same at game size.
- `swordsman_hand2_silhouette.png`: the same tiles in one colour.
- `swordsman_hand2_faces.png`: the head at 8x, round 1 on top and round 2 below: the diagonal view standing, cutting,
  hurt and bowed, then the front and the side for comparison.
- `swordsman_hand2_walk.gif`, `swordsman_hand2_attack.gif`: round 1 / round 2 pairs (down, diagonal, side, up) at
  twice the game's frame lengths. `swordsman_hand2_motions.png`: the side attack and the diagonal walk, still.
- `swordsman_hand2_game_crop.png`: `--bot --seed=3` at steps 300 to 1500, round 1 on top and round 2 below at 2x of the
  screenshot; the bottom strip is the screenshot's own size.

### 1. The silhouette

| | round 1 | round 2 |
|---|---|---|
| shoulders | flat: the sleeve's top was 6 px wide right beside the neck | they slope: 2 px beside the collar, then a pixel out and a row down three times |
| sleeves | a puff 10 px wide, joined to the body down to the waist | 6 px wide, a little wider at the cuff; from the fifth row down a see-through gap stands between the arm and the body |
| waist | hidden behind the sleeves | the body narrows from 12 px at the chest to 8 above the sash, and it shows |
| robe below the sash | a bell from 16 px to 24, ending 6 rows above the ground | an A from 12 px to 20, two rows longer: it falls to the ankle and the shoes show under it |
| widest point of the body | 31 px (the sleeves) | 26 px |
| side view | the sleeve hung 6 px behind the back | it hangs 2 px behind the back, and its top slopes |

When the body sinks (the wind-up, the dash's crouch, the roll) the longer robe loses a row more from its middle
than before, so its hem still stops above the shoes. The sword arm's poses, the swords and the legs are round 1's.

### 2. The face on the diagonal views

The rule is the archer's (`diag-eyes-rule.md` in the sessions' shared notes; the swordsman's numbers are in
`swordsman-diag-face.md` there). For the face looking right, on a head 16 px wide with its outline on columns 14
and 29 and the eyes on rows 11 to 13:

- **Near eye**: whole, 2 px by 3 rows at columns 23 and 24, the same block as an eye of the front face (a light and a
  dark pixel, two dark, two of the iris colour). Its light is the one pixel kept alone.
- **Far eye**: 1 px wide at column 27, three rows of the outline colour, no light and no iris.
- **Between them**: 2 px of skin (the front face has 4).
- **Far cheek**: 1 px of skin at column 28 beyond the far eye, then the outline. It stays that wide for two rows under
  the eyes, then the jaw steps in a pixel a row.
- **Mouth**: 2 px under the gap between the eyes. The chin sits a pixel toward the side he faces.
- Hurt: the near eye is a slanted 2 px line, the far eye 2 px. Shut: the near eye is 2 px on the bottom row, the far
  eye 2 px upright (1 px would be a lone pixel).
- The back diagonal has no eye, as before.

It applies to every diagonal frame that shows the face (44 frames), because the head is one part.
The 도사's note in the same folder puts the near eye two columns nearer the hair and keeps 4 px between the eyes;
the far eye and the cheek beyond it are the same in all three. Which gap the three should share is the direction
session's to settle.

### Checks

| check | result |
|---|---|
| A5, A6, A7 | all 220 frames meet them: `819 of 3249 pictures meet A5-A7`, the same count as main. 152 eye lights in 114 frames are in `ArtChecks.KEEP` (the diagonal view has one light now, not two). |
| golden | unchanged |
| last pass (`delone`) | 568 pixels over 196 frames, at most 9 in one |
| **A8** | **fails**: 14.6 / 18.6 / 22.6 / 18.9 against 16.5 / 20.9 / 24.4 / 21.0 |

**A8 and this round pull opposite ways.** A8 measures how far a body's mean lightness is from the ground, and its
baseline is now the numbers round 1 reached by making the robe large and white. The feedback asks for less of that
robe. Narrower sleeves and a narrower skirt take away about 110 white pixels a frame, and the gap between arm and
body adds outline, so the split falls by about 2 L* in every place. Moving the scabbard against the body was tried
and changed nothing. Getting the 2 L* back inside this metric would mean a vest 2 px wide or a wider robe again,
which is the opposite of what was asked, for a measure that is being replaced. It was left failing on purpose, and
nothing else in `./verify` fails:

```
art checks: 819 of 3249 pictures meet A5-A7 (the rest held at their baseline); 7 got better than their baseline (./verify --update-art-baseline to keep it); PALETTE has 66 near pairs (reported) (selftest ok)
replay: deterministic and matches golden (검객: won in segment 5 at 629.6s, hp 2, 240 down, 10 cards; ...)
[A8] sutgamagol's actors stand out less: L* split 14.6, its baseline is 16.5: ...
[A8] mulangae's actors stand out less: L* split 18.6, its baseline is 20.9: ...
[A8] soebu's actors stand out less: L* split 22.6, its baseline is 24.4: ...
[A8] jeo's actors stand out less: L* split 18.9, its baseline is 21.0: ...
screen: FAIL
verify: FAIL
```

### Rounds of looking and fixing

Three in this round.

1. The five standing views redrawn lean and looked at beside the original at 6x; A8 measured.
2. The scabbard laid along the robe's edge to save dark pixels: no gain in A8 and the sword read worse, so it went
   back. All motions at 4x with the lean body; the diagonal face at 10x (the far eye first touched the outline).
3. The other sessions' notes on the face read; the far eye moved a column in and grew to three rows, with a pixel
   of cheek beyond it, as the archer has it. The game at five moments, round 1 beside round 2.

### Verdict

- **The silhouette is a person now, not a bell.** In `swordsman_hand2_silhouette.png` the shoulders, the waist, the
  hanging arms and the falling robe read without colour, and the hat is wider than the body, as in the original.
  At the screenshot's own size the figure is plainly leaner, most from behind and from the side.
- **The diagonal face looks where he goes.** One whole eye and the edge of the other, on a face pushed to that side.
- Still not the original: the vest is two narrow panels, the legs are white and the brim has no hard rim. Those
  come back when A8 allows it.
- The lean body shows the old weaknesses more: the sword arm's sleeve is now thicker than the resting one, and
  the legs under the long robe are only shoes, so the walk is read from the hem and the shoes alone.

## Round 3: the vest, the boots and the brim's rim, as the original has them

Round 2 was left failing A8 on purpose. A8 has since changed on main (`docs/DECISIONS.md` 2026-11-30 A8): it no
longer compares a body's mean lightness with the ground, it measures how the silhouette's edge stands off the ground
right outside it. A dark outline round dark clothes is no longer a penalty. This round merges main (8be415c) into
`claude/swordsman-hand-2` and takes back what round 1 gave up for the old A8. Round 2's lean silhouette and
three-quarter face stay as they are.

```
art checks: 819 of 3249 pictures meet A5-A7 (the rest held at their baseline); 57 got better than their baseline (./verify --update-art-baseline to keep it); PALETTE has 66 near pairs (reported) (selftest ok)
replay: deterministic and matches golden (검객: won in segment 5 at 629.6s, hp 2, 240 down, 10 cards; ...)
screen: the walking ground's L* sd / the actors' silhouette edge L* step off the ground, by place: sutgamagol 4.1/17.9 mulangae 3.9/20.3 soebu 4.1/13.2 jeo 4.7/25.7
screen: PASS
verify: PASS
```

The screen line's baselines are 17.8 / 19.7 / 13.2 / 25.5, so each place is at or above its line.
`tools/art_baseline.json` is not touched.

### Files

- `swordsman_hand3_views.png`: the original, then idle frame 0 in the five views at 4x: round 1, round 2, round 3,
  top to bottom. `swordsman_hand3_views_1x.png` is the same at game size.
- `swordsman_hand3_side.png`: the side view at 8x: original, round 1, round 2, round 3.
- `swordsman_hand3_game_crop.png`: `--bot --seed=3` at steps 300 to 1500, a row a round at 2x of the screenshot; the
  bottom strip is round 3 at the screenshot's own size. `swordsman_hand3_game.png` is the whole screen at step 900.
- `swordsman_hand3_walk.gif`, `_attack.gif`, `_dash.gif`: round 2 / round 3 pairs at twice the game's frame lengths.
  `swordsman_hand3_motions.png`: the original's attack row, then round 3's side and front attack, side walk and fall.
- `swordsman_hand3_grounds.png`: round 3 on a light and a dark ground, the last three tiles flipped.
  `swordsman_hand3_silhouette.png`: the original and the five views in one colour.

### What came back

| | rounds 1 and 2 | round 3 |
|---|---|---|
| vest | two navy panels 3 px wide either side of the robe's white front | it covers the chest: navy from shoulder to sash (12 px at the chest, 8 at the waist), a white V at the collar, a seam down the front. The whole back is navy. In the side view the sleeve hangs from a row lower, so the vest's shoulder shows above it. |
| boots | white trousers over low dark shoes | dark boots with a 2 px highlight. The robe is a row shorter than in round 2, so four rows of boot show under the hem. |
| brim | a see-through band for a rim | a hard rim in the outline colour round the whole ellipse. The inside is still see-through (`ʉ`), and the head still shows through the near half as a darker patch. |
| robe's white | `p` and `i`, the brightest pair, picked for the old A8 | `Ā` with `I` for its shade, the archer's white and nearer the original's cream. The tier's line and the folds are `T`. |
| arms over the body | their outline drawn as a tan fold | the outline again: a white arm in front of a navy vest wants a dark edge |
| hilt and scabbard | no outline where they lie on the robe | outlined all round |

The palette is 16 solid colours, all existing keys: `k Ē ǳ š S Ā I T C D Ǹ ȃ Y n a A`, and the see-through `u`,
`ʉ`, `:` and `;`. `p` and `i` are gone and the steel's shadow `A` is back. `md_hand.py` keeps the fold code behind
`SOFT = False`.

### The diagonal face against the archer's and the 도사's

Both are on main now (`docs/shots/archer-rebake.md`, "The diagonal face as a 3/4 face"; `docs/shots/dosa-hand.md`,
round 2). Counted from the head's left outline column x0 (14 for all three), eyes on rows 11 to 13:

| | 궁수 | 검객 | 도사 |
|---|---|---|---|
| near eye | x0+9, x0+10; 2 x 3, light and dark / dark dark / iris iris | the same | x0+7, x0+8; the same block |
| skin between the eyes | 2 px | 2 px | 4 px |
| far eye | x0+13; 1 px, 3 rows, outline colour, no light, no iris | the same | the same |
| beyond the far eye | 1 px of skin at x0+14, then the outline | the same | the same |
| cheek under the eyes | full width for two rows, then the jaw steps in | the same | the same |
| mouth | 2 px at x0+11, x0+12 | the same | 2 px at x0+10, x0+11 |
| nose | none | none | none |
| kept single pixel | the near eye's light | the same | the same |
| back diagonal | no eye | no eye | no eye |

The swordsman's face was already the archer's, number for number, so nothing in it moved this round. It differs
from the 도사's in one thing: where the near eye sits, and so how wide the gap is. Her face has 10 px of skin on the
eye rows; the archer's and the swordsman's have 7 or 8, because hair (and here the bead string) takes the near side.
Her near eye at x0+7 would sit on the swordsman's first skin pixel, against the beads. Moving the two men to her
spacing means redrawing their hair; moving her to theirs is one part. That choice is the direction session's.

### Checks

| check | result |
|---|---|
| A5, A6, A7 | all 220 frames meet them. 152 eye lights in 114 frames are in `ArtChecks.KEEP`. 14 to 16 solid colours a standing frame, 16 in all. |
| A8 (silhouette edge) | 17.9 / 20.3 / 13.2 / 25.7 against 17.8 / 19.7 / 13.2 / 25.5 |
| golden | unchanged |
| last pass (`delone`) | 365 pixels over 180 frames, at most 8 in one (round 2: 568 over 196) |
| hand-placed pixels | 5451 |

### Rounds of looking and fixing

Two in this round.

1. The five views with the vest, the boots and the rim back, beside the original at 6x; A8 measured (it passed at
   once).
2. All motions at 4x. In the side view the sleeve covered the vest entirely, so it now hangs from a row lower and
   the navy shoulder shows. The game at five moments, the three rounds one under the other.

### Verdict

- **This is the nearest of the three to the original.** In `swordsman_hand3_game_crop.png` the bottom row has the
  original's three dark anchors (hat, vest, boots) round a cream robe, where rounds 1 and 2 were a white figure with
  a hat. The hard rim makes the gat a shape with an edge at the screenshot's own size.
- The lean silhouette holds with the dark parts back: shoulders, waist, the gap at the arms and the falling robe
  read in `swordsman_hand3_silhouette.png` as in round 2.
- Still short of the original:
  - In profile the vest is a shoulder and a strip of chest; the sleeve covers the rest.
  - On a dark ground the rim and the brim disappear and the crown reads as a small hat.
  - The crown's weave, the brim's mesh, the hair's locks, the sleeve's folds and the scabbard's panel are not drawn,
    as in round 1.
- Still imperfect in the motions, as before: the body is rigid in the cut, the lunge is shallow because the robe
  hides the knees, the slash trail is see-through only, and the lying figure is small beside the standing one.
