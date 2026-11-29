# AI reference set (round 3)

**These are references for hand-drawn art sessions only. Nothing here goes into the game.**
The AI output is a source of detail ideas and of motion. Draw the real thing as parts in `src/art/sprites.gd`.

Every image was made with sprite-gen's `codex` provider on the ChatGPT subscription (auth `codex-login`, model
gpt-6.1-terra). Each one started from the current sprite enlarged with nearest-neighbour scaling, so the design stays
recognisable.

## Files in each folder

- `raw.png`: the model's output as it came back. This is the image to study for detail, because it is the sharpest.
- `clean_1x.png` and `clean_Nx.png` (stills): the background keyed out, then snapped by perfectpixel to the model's
  own pixel grid. The AI colours are kept; nothing is forced to the game palette. The grid perfectpixel detected
  varies from still to still, from 5.8 px to 12.5 px per AI pixel.
- `frame0..N.png` (strips): per-frame PNGs at native snapped size, all standing on one feet line, plus
  `ai_anim_6x.gif` to play them.
- `compare_current_vs_ai.png`: the current game sprite next to the AI image at the same displayed height. For strips,
  the current frames are on top and the AI frames below.

## Generation calls: 10 this round (12 allowed); none failed, none retried

| # | call | folder | current sprite it refers to |
|---|---|---|---|
| 1 | still | `swordsman/` | `md_swordsman_side_idle0` (40x44) |
| 2 | still | `archer/` | `ar_side_idle0` |
| 3 | still | `dosa/` | `do_side_idle0` |
| 4 | still | `hwama/` | `hwama_side_idle0` (136x132) |
| 5 | still | `bulgasari/` | `gb0_side_idle0` (118x98) |
| 6 | still | `chasa/` | `chasa_side_idle0` (104x108) |
| 7 | still | `imugi/` | `imu_head_top` plus `imu_seg0`, `imu_seg_mid` and `imu_seg_small` laid out behind it |
| 8 | 8-frame walk row | `archer_walk/` | `ar_side_walk0..7` |
| 9 | 8-frame walk row | `dosa_walk/` | `do_side_walk0..7` |
| 10 | 6-frame attack row | `swordsman_attack/` | `md_swordsman_side_attack*` (9 frames in the game) |
| - | reused from round 2 | `swordsman_walk/` | `md_swordsman_side_walk0..7` |
| - | reused from round 2 | `hwama_walk/` | `hwama_side_walk0..7` |

There were 3 earlier pilot calls (`../pilot_spritegen/`), so the total is 13.

Two subjects were never put in one call. A shared canvas halves each figure's size, and size is the scarce thing.
The "slightly from above, 3/4" view was asked for on the characters but mostly ignored: they came back close to side
view.

## What to copy, per subject

### swordsman/ (검객)
- The gat: the crown has a woven texture, a lighter band where it meets the brim, and a thin hard rim line on the
  brim's edge. The brim is see-through; ours is a solid slab. The snapped version turns the see-through brim into
  purple noise, so read this one from `raw.png`.
- The chin cord: a bead string alternating gold and brown that hangs past the collar. Ours is a dotted line.
- The face: the ear is drawn, the eyebrow is thick, the eye has a light catch.
- Hair: separate locks, each with a highlight strip.
- The robe: the sleeve is a big puffed shape with 3-4 fold lines. The skirt has a hem in tiers, with a dark line
  under each tier.
- The navy vest: it has a cross-collar and a white inner collar showing at the neck.
- The sword and sash: the hand rests on the hilt. The scabbard has gold fittings and a decorated panel. The sash
  knot hangs as two red tails.
- Edges: there is a dark outline everywhere, and the lit edge sits on the upper left.

### archer/ (궁수)
- The headband knot with a 3-colour red feather that trails behind.
- A topknot bun with a highlight.
- The quiver: 4 visible arrows with white fletching. Its strap crosses the chest diagonally with a buckle.
- The jacket: olive in 3 steps, folds at the elbow and waist, and a light cuff band.
- The striped sash: 4 colour bands, red, yellow, blue and green. It is the clearest part of the silhouette, so keep it.
- Trousers and legs: baggy purple-grey trousers bloused over white leg wraps, which are cross-tied with brown laces.
- The bow: held vertically in front, with a light inner edge, a dark outer edge and a wrapped grip.

### dosa/ (도사)
- The hat: the pointed hat has 2-3 stepped highlight facets.
- The robe: a hood-like collar fold, a long sleeve that hangs with vertical folds, and a geometric embroidered hem
  band in gold-purple.
- Hair: a few dark locks show under the hat.
- Waist props: a brown pouch on a cord, and a red talisman hanging with a gold frame.

### hwama/ (화마)
- The hide: it is broken into rock plates. Each plate has a lit top-left facet and a dark lower edge. Ours is one
  smooth dark mass.
- The lava cracks: each one is drawn in 3 steps, a yellow-white core, an orange body and a dark red edge. The cracks
  follow the plate seams.
- The mane: 5-6 separate flame tongues, with white-yellow at the root, then orange, then red tips.
- Hooves: glowing ring cuffs at the hooves. The legs darken toward the hoof.
- Head: a glowing orange eye and nostril.

### bulgasari/ (거대 불가사리)
- The fur: the biggest gain. It is drawn as shingled tufts of iron bristle, with riveted plates along the back and a
  light rim of spikes along the top line.
- The legs: pale scratch marks on the leg plates.
- Paws and claws: big toes with white claws in 2 steps.
- Head: wolf-like. A highlight runs along the brow ridge, the yellow eye has a dark pupil slit, the nose is wet with
  a highlight dot, and white fangs show under the lip.

### chasa/ (저승차사)
- The robe: long vertical folds, cold blue-grey highlights on black, and a ragged, layered hem at the floor.
- The gat: the brim has a woven texture and a lit rim line, and a red band circles the crown.
- Hair and face: long black hair in separate ropes, and a pale face shaded grey-blue.
- The ledger: its page edges are drawn. Red characters are on the pages, and red tasselled cords hang below it.
- The chain: drawn as separate shaded links that hang from the hand.

### imugi/ (이무기, from above)
- The scales: overlapping scale rows on the head and every segment, each scale with a light top edge.
- The belly seam: a stitched line down the middle with ticks.
- The segment edges: a gold-cream piping rim around each segment.
- The horn ridges: lit in gold, with a darker underside.
- Whiskers: barbels that curl as thin 1 px lines.

## Motion: frame by frame

### swordsman_walk/ (8 frames, from round 2)
The stride is large. Frames 0 and 4 are full stride, with both feet apart and the back heel lifted. Frames 2 and 6
are the passing pose, one knee raised and the foot tucked under the robe. The robe hem swings out behind the trailing
leg. The body is 1 px higher on the passing frames. The sleeve swings forward and back, opposite to the legs. Where
the head redraws change, ignore them: the gat and face should stay still.

### hwama_walk/ (8 frames, from round 2)
This is a real four-beat horse walk, with each hoof lifting in turn. In each lifted leg the hock folds back (frames 2
and 3) before it reaches forward. Two hooves are always on the ground. The neck dips slightly as a front hoof lands.
The mane flickers from frame to frame. Note the size: the horse came back about 42 px tall against our 103, so copy
the leg timing and nothing else.

### archer_walk/ (8 frames)
The legs alternate cleanly: contact, passing with the knee up, then contact again. The leg wraps make each shin
readable. The quiver bobs 1 px behind. **The bow vanished from the AI walk** (the props drifted), so do not copy the
hands.

### dosa_walk/ (8 frames)
This is the weakest one. The robe hides the legs. Only the feet peek out under the hem, and the hem swings 1-2 px.
The face drifts in frames 6 and 7. The one useful thing: the talisman and pouch swing a beat after the body.

### swordsman_attack/ (6 frames)
1. Ready, the hand on the hilt.
2. Wind-up: the sword is raised over the back shoulder, and the body leans back.
3. A low lunge. The front knee bends deeply, the back leg is straight, and the blade sweeps low.
4. The full lunge, with the arm and blade level and fully forward. The gat brim tilts with the head.
5. Follow-through: the blade ends down and behind the front knee, and the body is still low.
6. Recover to ready.

Copy these from ours: the much deeper lunge on frames 3 and 4, and the brim tilting with the head. Ours stays upright
with only the arms moving. The AI draws no slash trail, as asked, and ours has one (`dok_smear`-style); keep ours.

## Known faults across the set
- The size is set by the model. Small characters came out 10-20 % taller than ours. In a strip, bosses came out 2.5x
  smaller.
- Each strip frame is a fresh redraw, so heads and props change from frame to frame. Take legs and timing from
  strips, not faces.
- The perfectpixel snap sometimes picks a coarse grid (the swordsman still at 12.5 px), which loses some of the fine
  texture. Read texture from `raw.png`.
- Background keying: magenta shows through see-through parts (the gat brims) and leaves a tint there.
