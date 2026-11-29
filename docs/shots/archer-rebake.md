# archer-rebake: the same AI archer, finished with a fixed palette and checks

This experiment asks how much better the 4-head archer gets if only the finishing steps change. Nothing new was
generated. The raw rows in `sprite-tools/pilot/run_ar` were baked again. ar_ai2's cut, placement, head lock and bow
layers were kept, but k-means was replaced by a fixed palette, clean-up passes, one light direction and automatic
checks. Idle, walk and attack are rebaked in all five views (115 frames). Skill, roll, hit and fall still have
round 6's grids.

These stay the same: canvas, feet, frame names and counts, `AR_TIMING`, `FIRES`, and the `PALETTE` block. Every
colour is a key that already exists. Only `arai_<view>_<idle|walk|attack><i>` inside the archer-ai block changed.
The golden holds:

```
replay: deterministic and matches golden (검객: won in segment 5 at 629.6s, hp 2, 240 down, 10 cards; ...)
verify: PASS
```

## Files

- `archer_rebake_views.png`: idle frame 0 in the five views at 4x. The top row is now, the bottom row is the rebake.
  `archer_rebake_views_1x.png` is the same at game size.
- `archer_rebake_walk.gif`, `archer_rebake_attack.gif`: down, side and up, as now/new pairs, at twice the game's
  frame lengths.
- `archer_rebake_game.png`: the game at `--bot --build=궁수 --seed=3 --shot-at=900`, now on top and new below.
  `archer_rebake_game_crop.png` is the archer from both at 4x (now left, new right).
- `archer_rebake_palette.png`: the 16 colours with their material and shade (0 light, 1 base, 2 shadow).

## Method (`C:\workspace\sprite-tools\pilot\ar_rebake.py`)

Command: `python ar_rebake.py rb/new <worktree>/src/art/sprites.gd --write`. The script imports `ar_ai.py` and
`ar_ai2.py` and does not modify them.

1. **Geometry from round 6.** The steps are unchanged: perfectpixel majority per raw row, cut, feet on the line,
   idle frame 0's head lock, ar_ai2's `edge_bow` on standing frames, and the hand-drawn bow, arrow and arm layers
   on side standing frames and attack frames.
2. **Fixed palette, 16 colours.** All 16 are existing `PALETTE` keys:
   - outline `k`
   - skin `š`/`S`
   - red band `Ǹ`/`ȃ`
   - olive jacket `!`/`#`/`$`
   - leather `Y`/`L`/`n` (`Y` is also the pouch's yellow)
   - trousers `ǿ`/`ǳ`
   - hair `Ē` (`ǳ` is also its light)
   - ivory `Ā`, for the wraps, the string and the eye light
   - blue `Ǻ`, for the pouch

   Each pixel takes the nearest colour in Lab. Some extra targets resolve to a key: for example, the AI's olive gone
   brown becomes `$`, the drawn bow's grey string becomes `Ā`, and the band's dark folds become `ȃ`. This keeps
   plain distance from sending them to the wrong material.
3. **Dark is a line, not a colour.** Pixels with L* < 15, and the hair colour below the head, are treated as dark
   lines. Inside the silhouette, each takes the darkest shade of the material beside it. Its 4 neighbours are weighed
   by how near that shade is to the pixel's own colour. Inside a thick dark patch, the nearest cloth in a 7x7 window
   decides. Accent colours (red, skin, blue) do not spread.
4. **Holes.** Where `edge_bow` erased the AI's bow inside the body, the hole takes its neighbours' colour. Before,
   the outline ran around those holes, and that made the black scribbles to the right of the body.
5. **Clean-up.** Isolated pixels (all 8 neighbours different) take their neighbours' colour, or go. Then the
   silhouette's outer edge is set to `k`. Where a kept pixel sits on the edge (drawn bow, string, touched head), the
   outline steps out one pixel instead of covering it.
6. **Light from the top left.** In each patch of a material, if its light shade's centre lies down and right of its
   shadow shade's centre, the two swap. There were 19 swaps over the 115 frames.
7. **Head.** The touched idle frame 0 head (top 15 rows) is pasted onto every idle, walk and attack frame of that
   view, at the bob that fits best (-3..3). It goes under the bow layers.

## Checks (run by the script, on every frame)

| check | result over 115 frames |
|---|---|
| colours ≤ 16 | 14 to 16 |
| isolated pixels 0 | 0 (the hand-touched pixels, such as the eye lights, are exempt) |
| outline breaks 0 (an edge pixel that is not `k`) | 0 |
| head equal to idle frame 0's | 0 differing pixels, outside the bow layers |
| frames that failed | none |

`outline_inside` is reported but is not a failure. It counts `k` used inside the silhouette, 748 pixels in total.
Most of it is the drawn bow's own line and the eyes, which are kept as drawn.

The first runs did fail, and the failures led to fixes:
- Plain Lab-nearest turned the quiver purple and the hair red. That led to the anchors and the dark-line rule.
- The head was missing where `edge_bow` had erased the headband. That gave 24 outline failures, fixed by not
  treating erased pixels as bow.

## Hand touch (idle frame 0, moved to the view's other frames)

- **down:** two 2x2 eyes at (19..20, 15..16) and (22..23, 15..16). The light is `Ā` top left and the rest is `k`.
  The mouth is `S` at (21, 18). The AI's red under the chin read as an open mouth, so (20..21, 19) became `S`.
- **diag_down:** two 2x2 eyes at (22..23, 14..15) and (25..26, 14..15), and the mouth `S` at (24, 17).
- **side:** a profile eye, `k` at (26, 14..15) with `Ā` in front at (27, 14). There is no mouth; the outline makes
  the chin.
- **diag_up, up:** none, because the face is turned away.
- **The standing bow:** `BOW_EDGE` was redrawn as a 2 px arc: a `k` back and a `Y`/`L` belly with an `n` grip. The
  tips curl, and the string `Ā` runs one column inside. ar_ai2's `edge_bow` draws it wherever each idle and walk
  frame's bow is. The side standing bow and the attack bows are still the hand-drawn layers, now in the fixed
  palette.

That is 23 hand-placed pixels plus the 22-row bow.

## Verdict at game size

**Better:**
- The archer reads as one figure with a closed dark outline. Before, the edge broke up into reddish darks.
- The bow is now one clean arc in every standing view. Before, it was a broken line.
- The face has clear eyes in the down and diag_down views.
- The draw in the attack is easier to read: arm, string and arrow separate from the body. This is clearest in the
  game crop.
- The colour count fell from 32 to 16. The pink, red-brown and grey specks are gone.

**Still muddy:**
- The jacket keeps the AI's camouflage. Brown and dark-olive patches are scattered over the olive, especially in walk
  frames 3 to 6, where the AI moved the quiver strap around. A fixed palette makes the patches cleaner but does not
  remove them. That would take redrawing the shapes, not finishing them.
- The hair lost texture. The AI's near-black strands became one flat `Ē` mass, so the topknot reads as a dark cone,
  most of all in the up and diag_up views.
- The ivory string is bright. It reads well, but it is the lightest line on the figure.
- The side view is crowded. The drawn bow crosses the face, so the profile eye has two skin pixels to sit in.

**For the direction decision:**
- The finishing steps fix outline, palette, specks, eyes and bow, which were 3 of round 6's 4 complaints.
- They do not fix how busy the AI's shapes are. At 45 px the 4-head figure is still detailed where the eye needs
  flat shapes.

Pick by the remaining complaint:
- If the jacket and hair are acceptable, polish the 4-head archer with this script (also skill, roll, hit and fall,
  which use the same steps).
- If they are not acceptable, the fix is simpler shapes, which points to the 2-head sample.
