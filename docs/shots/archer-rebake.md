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

## Round 2: simpler shapes, a drawn head, the side bow moved, and all seven motions

Round 2 fixes round 1's "Still muddy" list, then rebakes skill, roll, hit and fall the same way. Altogether that is
all seven motions in all five views, 220 frames. The script is `C:\workspace\sprite-tools\pilot\ar_rebake2.py`, a
copy of `ar_rebake.py` with the changes below (`ar_rebake.py` is not modified). Command:
`python ar_rebake2.py rb/r2 <worktree>/src/art/sprites.gd --write`.

These stay the same: canvas, feet, frame names and counts, `AR_TIMING`, `FIRES`, and the `PALETTE` block. The golden
holds:

```
replay: deterministic and matches golden (검객: won in segment 5 at 629.6s, hp 2, 240 down, 10 cards; ...)
verify: PASS
```

### Files

- `archer_rebake2_views.png`: idle frame 0 in the five views at 4x. The top row is now (f83295e), the bottom row is
  round 2. `archer_rebake2_views_1x.png` is the same at game size.
- `archer_rebake2_walk.gif`, `archer_rebake2_attack.gif`, `archer_rebake2_skill.gif`, `archer_rebake2_roll.gif`,
  `archer_rebake2_hit.gif`, `archer_rebake2_fall.gif`: down, side and up as now/new pairs, at twice the game's frame
  lengths.
- `archer_rebake2_game_crop.png`: the archer from `--bot --build=궁수 --seed=3 --shot-at=900` at 4x, now left and new
  right. `archer_rebake2_game.png` is the whole screen, now on top.

### What changed

1. **The jacket in big masses** (`simplify`):
   - Absorbing: a leather, trousers or hair blob of up to 12 px, mostly inside the jacket, becomes jacket. A blob of
     up to 3 px takes the most common other shade of its own material around it.
   - Re-shading: the olive is painted again from the light direction (top left):
     - `$` in a 2 px band where the silhouette edge is down or to the right
     - `!` on a 1 px rim where it is up or to the left
     - `$` 1 px under anything lying on the jacket (strap, arm, belt)
     - the AI's own big folds kept: dark patches of 8 px or more, light ones of 5 or more
     - `#` everywhere else
2. **Quiver strap locked.** In every walk frame, the torso's own leather becomes jacket. Idle frame 0's strap
   (the torso leather) is put on at the frame's bob, wherever the frame is jacket or leather. This fixes the strap
   that moved around in walk frames 3 to 6.
3. **Hair and topknot, drawn by hand on idle frame 0** (`HEAD_ART`, 56 to 96 pixels per view) and pasted onto every
   head-locked frame:
   - The pointed cone is now a round bun, one row taller.
   - A dongot (`Y`) runs across the bun in the front and back views; in the side view only its head shows, as one
     `Y` over `L`.
   - The hair has its light (`ǳ`) top left, with a few `ǳ` strands running up to the bun. The back views (up,
     diag_up) get strands below the band too.
   - In the side view, the band now goes round to the forehead, and the gap above the face is filled.
   - `HEAD_ROWS` is 16.
4. **The side standing bow** hangs `SIDE_BOW_DY` = 5 rows lower, below the chin. Its grip now sits at the front hand,
   and the hand's skin is kept on top of the bow. The AI's bow pixels near both the old and the new place are
   erased, and the holes are filled. The face is clear in idle and walk.
5. **The string is one step darker.** The ivory changed from `Ā` (#f6e5d7) to `I` (#cfc4ab), an existing key. It is
   one palette colour, so the leg wraps and the eye lights darken with it. It is now about as light as the skin,
   not the lightest line on the figure. The palette is still 16 colours.
6. **The other motions.**
   - skill and hit wear idle frame 0's head; for hit, the head is placed with a sideways search of -4..4.
   - roll and fall keep their own frames, because the body turns over.
   - Every motion goes through the same palette, clean-up, simplification and outline.
7. Crumbs that the outline splits off a shade are absorbed back into their material.

### Checks over 220 frames

| check | result |
|---|---|
| colours ≤ 16 | 11 to 16 |
| isolated pixels 0 | 0 |
| outline breaks 0 | 0 |
| head equal to idle frame 0's (idle, walk, attack, skill, hit) | 0 differing pixels |
| frames that failed | none |
| **small blobs in a material** (one shade, ≤ 3 px, inside other shades of its own material) | **0** (round 1's idle, walk and attack had 2008 over 115 frames, at most 45 in one frame; that count includes the eyes) |

There were 63 light swaps. `outline_inside` is 1407 pixels. It is reported, not a failure: mostly the drawn bows,
the eyes and the drawn hair.

### Verdict at game size

**Better:**
- The jacket reads as olive with a shadowed right side and a lit left edge. It is no longer camouflage. The
  remaining brown is real leather: the strap, the belt, and the quiver on the back.
- The strap stays put in the walk.
- The head reads as hair, with a visible light side and a round bun with a gold pin. Before, it was a dark cone, and
  the change is clearest in the back views.
- The side face is free of the bow.
- The string no longer glares.

**Still imperfect:**
- The front views keep a few leather patches the AI drew on the chest. They are larger than 12 px, so they are not
  absorbed.
- In down walk frames 3 and 6, the bow string shows on the left, because the AI moved the bow there.
- The darker ivory makes the leg wraps a little grey.
- The rolls are clean balls but carry less detail than before.
- The fall frames keep their own heads, so they have the round-1 hair and no eyes.
- The side profile eye is small.

## Round 3: finished by hand, against the AI original

Round 2's verdict was that the script had given what it could, and that what was left was a judgment made pixel by
pixel. This round is that pass. It went further than touching up: **the hand-drawn layer now covers every pixel of
all 220 frames.** None of the AI frames' pixels are left.

The reference is the AI still the user liked, `docs/shots/ref_ai/archer/raw.png`, with the checklist in
`docs/shots/ref_ai/README.md` and the walk row in `docs/shots/ref_ai/archer_walk/`. The verdict below asks how much
of that picture's impression survives at 49 px, not only whether round 3 beats round 2. `docs/ART.md` (on main) gave
the way of working: shrinking is an unbiased sample and pixel art is a bias, so the face, the band, the feather and
the bow are drawn larger than their share, and what does not read at this size is left out. The original is close to
a side view; the game's views stay as `docs/CONCEPT.md` has them, seen from a little above.

These stay the same: canvas, feet row, frame names and counts, `AR_TIMING`, `FIRES`, and the `PALETTE` block. Only
the `arai_*` grids inside the archer-ai block changed. The golden holds:

```
replay: deterministic and matches golden (검객: won in segment 5 at 629.6s, hp 2, 240 down, 10 cards; ...)
verify: PASS
```

### Files

Every sheet has the original first, then round 2, then round 3.

- `archer_polish_views.png`: the original at the figures' height, then idle frame 0 in the five views at 4x (round 2
  on top, round 3 below). `archer_polish_views_1x.png` is the same at game size.
- `archer_polish_side.png`: the side view alone at 8x: original, round 2, round 3.
- `archer_polish_walk_side.gif`: the original's walk row, round 2 and round 3, side view.
  `archer_polish_walk.gif` is down and up as pairs. `archer_polish_walk.png` lays the side and down walks out still,
  the original's row on top.
- `archer_polish_attack.gif`, `archer_polish_skill.gif`, `archer_polish_roll.gif`, `archer_polish_hit.gif`,
  `archer_polish_fall.gif`: down, side and up as round 2 / round 3 pairs, at twice the game's frame lengths.
  `archer_polish_attack.png` and `archer_polish_fall.png` are stills of the same.
- `archer_polish_game_crop.png`: the archer from `--bot --build=궁수 --seed=3` at steps 300, 600, 900, 1200 and 1500,
  the same moments in both rounds (round 2 on top), at 2x of the screenshot, with the original at the same height on
  the left. The bottom strip is the screenshot's own size. `archer_polish_game.png` is the whole screen at step 900.
- `archer_polish_grounds.png`: round 3 on a light and on a dark ground, the last three tiles flipped.
  `archer_polish_silhouette.png`: the original and the five views in one colour.

### How it is built (`C:\workspace\sprite-tools\pilot\ar_rebake3.py`)

Command: `python ar_rebake3.py rb/r3 <worktree>/src/art/sprites.gd --write`. The script is new; `ar_rebake.py` and
`ar_rebake2.py` are not modified. It no longer reads the AI run. It reads `hand3/*.txt`, the hand-drawn layer, through
`hand3_lib.py`: one text file per view, in sections, one character per pixel, written in ASCII aliases (`g` green,
`G` its shadow, `w` white, ...). A section can include another one moved by a few pixels, or in shadow. A copy of the
layer and the script is in the sessions' shared notes folder under `archer-polish/`.

Each view has these parts: the body without arms (head, torso, hem), the standing arms, the hip, and the legs.
`common.txt` holds what the views share: the standing bow and one leg in four poses. `fall.txt` holds the figure lying
on the ground. That is 4604 hand-placed pixels in all. A frame is put together from parts:

| motion | how a frame is made |
|---|---|
| idle | legs, bow, body, arms. The body sinks one pixel on the breath out; the legs stay. |
| walk | walking legs under the same body, with a 1 px bob. Front and back views lift each leg in turn. The diagonals also slide the feet a pixel along the way they go. The side view has eight drawn leg poses with a bending knee and the far leg in shadow. |
| attack, skill, hit | legs and body, then that frame's old hand-drawn arm, bow and arrow layer (`oldlayers/`, the same layers round 6 laid on). The frames that only stand (attack 0, 7, 8 and skill 0, 5) use the view's own arms and bow, so the bow does not jump when the attack starts. |
| roll | a duck, not a ball: the body sinks up to 9 px over the legs, up to 4 waist rows go, and the head leans the way it faces. `docs/CONCEPT.md` asks for a low slide instead of a ball. |
| fall | a stagger, the knees, lower still, then the lying figure. |

**Palette, 16 colours, every key already in `PALETTE`.** Round 2's three olives are gone. In their place: the
jacket's green `>` (#6e9c48) with its shadow `~` (#46703a), because the original's jacket is a clear green and the
olive read as mud beside the leather; and a warm white `Ā` (#f6e5d7) for the wraps, collar, cuffs, fletching and the
eyes' light, with the ivory `I` as its shadow.

### What changed, by the brief's list

1. **The chest.** There is no leather on the chest except the quiver strap (one 2 px line from the left shoulder to
   the right waist) and the belt with its buckle. The jacket is one green with its shadow
   on the right side, under the strap and at the hem. The white collar makes a V at the neck, and the front panel's
   edge runs down from it to the hem as a dark line.
2. **The fall.** The first three frames are the view's own body, so they wear its head, with the round topknot, the
   hair's light and the eyes. The last frame is one drawn figure, lying face down with the head to the right, so no
   face shows in it.
3. **The wraps.** Warm white with an ivory shadow on their right. The standing bow's string is the outline colour,
   and the old layers' string keeps the ivory, so the wraps no longer share the string's colour.
4. **The profile.** The eye is 2 px wide and 3 tall: dark, a light in front of it on the top row, and the original's
   purple on the bottom row. The forehead, the nose tip (1 px past the face), the mouth and the chin step back in
   turn, an ear sits in the hair, and a lock of hair comes down in front of the ear.
5. **The down walk.** Every walk frame has the same body and the same bow, so frames 3 and 6 no longer differ.
6. **Silhouette and the rest.**
   - The shoulders slope one pixel per row for three rows. The waist is 2 px narrower than the chest, and the hem
     flares 2 px each side.
   - In the front and back views the arms hang apart from the waist with a see-through gap of 1 px between them.
   - The legs stand apart, with 2 px of outline between them.
   - The standing bow has air between it and the body in every view.

### What was taken from the original

| the original | round 3 |
|---|---|
| A large head: with the bun it is about 45% of the height | The head grew from 18 rows to 20 (41% of 49) and from 12 px wide to 16. It uses the canvas's top two rows; the shoulders did not move. |
| A round bun on a gold band | A 6 px ball over a 4 px gold band. Before it was a 4 px column with a pin. |
| Black hair in locks, each with a highlight | A highlight streak on the crown, and a few 1 px strands 3 to 4 rows long in the back views. Round 2's scattered single pixels are gone. |
| Dark eyes under a heavy fringe, purple irises | Eyes 2 x 3 with a light and a purple bottom row, right under the fringe, which stands in for the brow. |
| The red feather hanging from the band's knot, as long as the face | A feather 9 rows long hanging from a knot at the band's end, in two reds. Before it was a 5-row tail. |
| The quiver with four white-fletched arrows, red marks on the shafts | The side view has three arrows fanned over the quiver. The other views have two. The red marks went with A5. |
| A clear green jacket, white collar, light cuff band, leather bracer | The green above; a white cuff row over a leather bracer row on every arm. |
| The striped sash: red, yellow, blue, green | Three 1 px bands in the original's order, red, yellow, blue, hanging one row below the hem. |
| Baggy purple trousers bloused over the wraps | The trousers are 2 px wider than before below the hem and gather into the wraps. |
| The bow held upright in front, pale wood, red and white wrappings, a dark grip | The side view holds the bow in front with the near hand, the forearm bent across the belt. Every standing bow is pale wood with red and white bands and a dark grip. |

### Checks over 220 frames

| check | result |
|---|---|
| colours ≤ 16 | 15 to 16 per frame, 16 in all |
| outline breaks 0 | 0 |
| head equal to the view's own head, where no arm layer covers it (every motion except the lying frame) | 0 differing pixels |
| A5, no pixel alone (`tools/art_checks.gd`: a solid pixel with none of its colour among its 8 neighbours) | 0 in all 220 frames, with the eyes' lights in `ArtChecks.KEEP` |
| frames that failed | none |

The head check holds by construction, and round 2's small-blob count no longer applies, because every pixel is now
placed by hand. A5 is the check that bites here. It came to main while this round was running, and round 3 first
failed it in 166 frames: up to 33 single pixels in a frame. They went three ways.

- **Redrawn in the hand layer** (`hand3/*.txt`): the bow's bands are 2 rows each instead of 1, the cuffs and bracers
  are one colour across, the strap's 1 px buckle and the arrows' red tops are gone, the profile's mouth is 2 px, and
  the fist, the chin and the hem lost their single shadow pixels.
- **Kept on purpose**: the eyes' lights, 205 pixels in 120 frames. Each view's file names them in a `[lights]`
  section, and `ar_rebake3.py --write` writes them into `ArtChecks.KEEP` between its two marker lines, one line per
  picture, with the reason.
- **Joined by a last pass** (`delone` in the script), where putting parts together leaves a pixel alone:
  - The old arm layers band a 1 px bow limb in alternating colours. A run of single pixels is recoloured in pairs,
    so the bands stay and each is 2 px: 950 pixels over the 95 attack, skill and hit frames, at most 20 in a frame.
  - A part that covers half of a 2 px detail leaves the other half alone (a ducked body over the trousers' shadow, a
    leg in front of the bow's tip). That pixel takes the colour most common around it: 79 pixels over 38 of the 125
    idle, walk, roll and fall frames, at most 5 in a frame.

`./verify` with the art checks:

```
art checks: 379 of 3249 pictures meet A5-A7 (the rest held at their baseline); 174 got better than their baseline (./verify --update-art-baseline to keep it); PALETTE has 67 near pairs (reported) (selftest ok)
verify: PASS
```

The baseline (`tools/art_baseline.json`) has not been lowered yet: `./verify --update-art-baseline` was refused in the
session that drew this, so it is left for whoever merges the branch. Until it runs, the archer's lines still allow
the old counts.

### Rounds of looking and fixing

Ten. Each one rendered sheets at 4x to 8x and, from the second on, the game.

1. The five standing figures, drawn and looked at at 6x, 2x and 1x. Fixed: the profile nose was 2 px too long, and
   the diagonal view had no quiver.
2. Body and arms split, frames put together, the old arm layers laid on. First game screenshot.
3. At 8x: the chin ran into the neck, the fletching was a white block, the side arm did not read, the back diagonal's
   bow had no hand. Walking legs for four views.
4. The side walk's legs with a bending knee. The game at five moments, round 2 beside round 3.
5. The attack at 5x: in the front views the raised bow covered an eye, so the arm layer moved 2 px right. The
   standing frames of attack and skill got the view's own arms.
6. Roll and fall still had the AI's frames and looked like another character, so they were put together from the same
   parts. The bow now stops when its tip reaches the ground.
7. Final sheets and the game again.
8. The original beside the side view at the same height. Round 3 was a tall thin figure with a small head, a small
   tail and an olive jacket; the original is a large head, a large feather and a green jacket. The five heads were
   redrawn, the feather and the bun with them.
9. The hair's highlight dots became a streak and strands, and the feather was hung from the knot instead of running
   on from the band. Then the green, the bow's wood and bands, the side view's hold on the bow, the sash's order, the
   cuffs and the trousers. Looked at flipped, on a light and a dark ground, and as a silhouette.
10. A5. Every single pixel was listed by frame and by part, then redrawn, kept as an eye's light, or left to the last
    pass. The face in the front view turned out to be one pixel off centre (5 px between the eyes on a 16 px head)
    and was set right. The layered frames were looked at again at 5x after the bands were paired.

### Verdict at game size

**Against round 2: clearly better**, and the difference is as large in the game as at 4x.
- The figure is flat masses that the eye separates at once: red band and feather, skin, green jacket, purple
  trousers, white wraps. In round 2 the jacket was mostly its shadow colour (14974 pixels of shadow against 5958 of
  base) and merged with the leather and the hair.
- The face has eyes in every view that shows it, including the profile.
- Walking reads as steps, and standing, walking, attacking, rolling and falling look like one character.

**Against the original: the impression is there, the richness is not.**
- Kept: the large head under the red band, the feather, the bun on its gold band, the green jacket with a white
  collar, the sash's three colours, the baggy purple trousers over white wraps, the pale bow with red and white bands.
  At the screenshot's own size (the bottom strip of `archer_polish_game_crop.png`) the original and round 3 read as
  the same character.
- Not kept, and why:
  - The jacket's three steps of green and its folds at the elbow and the waist. Two greens fit in 16 colours.
  - The second strap, the strap's buckle, the belt's studs, the quiver's woven rim and its cross lacing. There is one
    plain strap and a plain quiver, as the brief asked for the chest.
  - The brown laces crossed over the wraps. A 1 px brown mark on 3 px of white read as dirt.
  - The sash's green band, and its width. It has three 1 px bands where the original's sash is as wide as the arm.
  - The eyebrow and the stern look. The fringe covers the brow row, and the face reads as calm.
  - The feather's three reds and its barbs. It is a leaf of two reds.
  - The stocky build. The original's legs below the trousers are about a tenth of its height; round 3's are 8 rows
    of 49. Shortening them means moving the shoulders, which every part hangs on.
  - The hold on the bow outside the side view. The front and back views hold it out to the side, not in front.
- The outline and the hair nearly vanish on a dark ground (`archer_polish_grounds.png`). The hair's strands and the
  band carry the head there.

**Still imperfect in the motions:**
- The body is rigid in the attack. Only the arms move, because the old arm layers were drawn for a still body.
- In the hit frames the old layer throws both arms out and the bow hangs in the air where the hand was.
- The roll is a duck with the bow upright, quiet next to the AI's ball.
- The arms do not swing in the walk; the side view's near hand holds the bow.
- The original's walk row has a bounce and a swinging sash that round 3's walk does not.
- The lying figure is the same in every view, and it is small next to the standing one.
- The old arm layers are thinner than the new arms.

**For the 검객 and the 도사:** this is a different method from rounds 1 and 2. It took the AI still as the reference
and drew about 500 pixels per view by hand, then built every frame from those parts. It gives clean frames and one
character across motions, and it costs the AI's own poses (the step in the attack, the ball in the roll) and its
texture. If that trade is right for them, the same file format and script carry over; the old arm layers are the
archer's own.

## The diagonal face as a 3/4 face

User feedback after round 3: in the diagonal view both eyes sat whole inside the face, so it read as the front face
moved sideways. Only the diagonal head in the hand layer changed (`hand3/diag_down.txt`, rows 10 to 18). Every
diag_down frame wears that head, so all 44 of them changed with it. The back diagonal shows no eye and stays.

- `archer_diag_eyes_8x.png`: the face before and after at 8x.
- `archer_diag_eyes_4x.png`, `archer_diag_eyes_1x.png`: idle, walk, attack, skill, roll, hit and fall frames of the
  view, before on top, at 4x and at game size.

The rule, written for a face that looks right (the left one is the same picture flipped). The 검객 and the 도사 use
it too:

| part | front view | diagonal view |
|---|---|---|
| near eye | 2 px wide, 3 rows: light and dark, dark and dark, two of the iris colour | the same eye, whole. It starts 1 px after the hair on the near side. |
| far eye | the same as the near eye, 4 px away | 1 px wide and the same 3 rows tall, all in the outline colour: no light and no iris. It stands 2 px of skin after the near eye. |
| the far edge | hair, 2 px, on both sides | 1 px of skin between the far eye and the outline, and 1 px of fringe above it. The far cheek shows for two rows below the eye, then the outline steps in. |
| mouth | 2 px under the middle | 2 px under the gap between the eyes, so toward the far side |
| ear | hidden | 2 px of skin shadow on the near side, at the hair's edge |
| nose | none | none |

On the archer's 16 px head (outline at x 14 and 29, rows 11 to 13): hair to x 21, skin from 22, near eye at 23 and 24,
skin at 25 and 26, far eye at 27, skin at 28. The far eye is one colour because a single iris pixel would stand
alone (A5). The near eye's light is the one pixel of the face in `ArtChecks.KEEP`, so the diagonal frames now keep
one light each where they kept two.

The golden holds, and all 220 archer frames still measure 0 single pixels, at most 16 colours and one outline
colour. `tools/art_baseline.json` is not touched.
