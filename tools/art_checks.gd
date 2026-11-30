## The art's measurable rules (docs/ART.md 9, docs/PRINCIPLES.md A5-A8), held as a ratchet: every picture the
## screen shows is measured, tools/art_baseline.json keeps what each measured when the checks came in, a picture
## not in it must meet the rule, one in it fails when it gets worse than its line, and when it gets better
## ./verify --update-art-baseline lowers its line (never raises it). The screen's numbers (A8) are measured by
## tools/screen_art.gd, which needs a window to read the pixels back; this file holds their arithmetic.
##
## A pixel here is a pixel of a frame's image (Sprites.image). "Solid" is fully opaque (alpha 255): the ground
## shadow, slash trails, afterimages and halos are see-through and none of these rules counts them.
## - A5 lone: a solid pixel none of whose 8 neighbours has its colour (off the canvas and see-through count as other).
## - A6 colours: the solid colours of one frame, at most MOST_COLOURS; near: pairs of them closer than NEAR (CIE76 ΔE
##   in Lab, D65), none.
## - A7 outline: an actor's (Painter.actor_art()) solid pixels with a 4-neighbour that is not solid or off the canvas
##   are its silhouette's edge; the colours on that edge, one.
extends RefCounted

const Sprites := preload("res://src/art/sprites.gd")
const Painter := preload("res://src/art/painter.gd")

const BASELINE := "res://tools/art_baseline.json"
const MOST_COLOURS := 16
const NEAR := 3.0
const RULES := { "lone": 0, "colours": MOST_COLOURS, "near": 0, "outline": 1 } # what a new picture must meet
const KINDS := ["lone", "colours", "near", "outline"] # the order a picture's numbers are kept in the baseline
const ID := { "lone": "A5", "colours": "A6", "near": "A6", "outline": "A7" }
## A5's exceptions: a 1 px meant to be alone (an eye's light), by picture: [[x, y, why]]. A reason is required.
const KEEP := {
	# --- swordsman: begin (written by sprite-tools/pilot/md_hand.py --write) ---
	"md_swordsman_down_idle0": [[17, 11, "eye light"], [23, 11, "eye light"]],
	"md_swordsman_down_idle1": [[17, 11, "eye light"], [23, 11, "eye light"]],
	"md_swordsman_down_idle2": [[17, 12, "eye light"], [23, 12, "eye light"]],
	"md_swordsman_down_idle3": [[17, 12, "eye light"], [23, 12, "eye light"]],
	"md_swordsman_down_idle4": [[17, 12, "eye light"], [23, 12, "eye light"]],
	"md_swordsman_down_idle5": [[17, 11, "eye light"], [23, 11, "eye light"]],
	"md_swordsman_down_walk0": [[17, 11, "eye light"], [23, 11, "eye light"]],
	"md_swordsman_down_walk1": [[17, 11, "eye light"], [23, 11, "eye light"]],
	"md_swordsman_down_walk2": [[17, 12, "eye light"], [23, 12, "eye light"]],
	"md_swordsman_down_walk3": [[17, 12, "eye light"], [23, 12, "eye light"]],
	"md_swordsman_down_walk4": [[17, 11, "eye light"], [23, 11, "eye light"]],
	"md_swordsman_down_walk5": [[17, 11, "eye light"], [23, 11, "eye light"]],
	"md_swordsman_down_walk6": [[17, 12, "eye light"], [23, 12, "eye light"]],
	"md_swordsman_down_walk7": [[17, 12, "eye light"], [23, 12, "eye light"]],
	"md_swordsman_down_attack0": [[29, 19, "eye light"], [35, 19, "eye light"]],
	"md_swordsman_down_attack1": [[29, 20, "eye light"], [35, 20, "eye light"]],
	"md_swordsman_down_attack2": [[29, 21, "eye light"], [35, 21, "eye light"]],
	"md_swordsman_down_attack3": [[29, 21, "eye light"], [35, 21, "eye light"]],
	"md_swordsman_down_attack4": [[29, 22, "eye light"], [35, 22, "eye light"]],
	"md_swordsman_down_attack5": [[29, 22, "eye light"], [35, 22, "eye light"]],
	"md_swordsman_down_attack6": [[29, 20, "eye light"], [35, 20, "eye light"]],
	"md_swordsman_down_attack7": [[29, 20, "eye light"], [35, 20, "eye light"]],
	"md_swordsman_down_attack8": [[29, 18, "eye light"], [35, 18, "eye light"]],
	"md_swordsman_down_dash0": [[29, 21, "eye light"], [35, 21, "eye light"]],
	"md_swordsman_down_dash1": [[29, 22, "eye light"], [35, 22, "eye light"]],
	"md_swordsman_down_dash2": [[29, 21, "eye light"], [35, 21, "eye light"]],
	"md_swordsman_down_dash3": [[29, 21, "eye light"], [35, 21, "eye light"]],
	"md_swordsman_down_dash4": [[29, 21, "eye light"], [35, 21, "eye light"]],
	"md_swordsman_down_dash5": [[29, 20, "eye light"], [35, 20, "eye light"]],
	"md_swordsman_down_roll0": [[29, 21, "eye light"], [35, 21, "eye light"]],
	"md_swordsman_down_roll1": [[29, 22, "eye light"], [35, 22, "eye light"]],
	"md_swordsman_down_roll2": [[29, 23, "eye light"], [35, 23, "eye light"]],
	"md_swordsman_down_roll3": [[29, 23, "eye light"], [35, 23, "eye light"]],
	"md_swordsman_down_roll4": [[29, 21, "eye light"], [35, 21, "eye light"]],
	"md_swordsman_down_roll5": [[29, 20, "eye light"], [35, 20, "eye light"]],
	"md_swordsman_down_roll6": [[29, 19, "eye light"], [35, 19, "eye light"]],
	"md_swordsman_down_hit2": [[29, 20, "eye light"], [35, 20, "eye light"]],
	"md_swordsman_down_hit3": [[29, 19, "eye light"], [35, 19, "eye light"]],
	"md_swordsman_diag_down_idle0": [[22, 11, "eye light"], [26, 11, "eye light"]],
	"md_swordsman_diag_down_idle1": [[22, 11, "eye light"], [26, 11, "eye light"]],
	"md_swordsman_diag_down_idle2": [[22, 12, "eye light"], [26, 12, "eye light"]],
	"md_swordsman_diag_down_idle3": [[22, 12, "eye light"], [26, 12, "eye light"]],
	"md_swordsman_diag_down_idle4": [[22, 12, "eye light"], [26, 12, "eye light"]],
	"md_swordsman_diag_down_idle5": [[22, 11, "eye light"], [26, 11, "eye light"]],
	"md_swordsman_diag_down_walk0": [[22, 11, "eye light"], [26, 11, "eye light"]],
	"md_swordsman_diag_down_walk1": [[22, 11, "eye light"], [26, 11, "eye light"]],
	"md_swordsman_diag_down_walk2": [[22, 12, "eye light"], [26, 12, "eye light"]],
	"md_swordsman_diag_down_walk3": [[22, 12, "eye light"], [26, 12, "eye light"]],
	"md_swordsman_diag_down_walk4": [[22, 11, "eye light"], [26, 11, "eye light"]],
	"md_swordsman_diag_down_walk5": [[22, 11, "eye light"], [26, 11, "eye light"]],
	"md_swordsman_diag_down_walk6": [[22, 12, "eye light"], [26, 12, "eye light"]],
	"md_swordsman_diag_down_walk7": [[22, 12, "eye light"], [26, 12, "eye light"]],
	"md_swordsman_diag_down_attack0": [[34, 19, "eye light"], [38, 19, "eye light"]],
	"md_swordsman_diag_down_attack1": [[34, 20, "eye light"], [38, 20, "eye light"]],
	"md_swordsman_diag_down_attack2": [[34, 21, "eye light"], [38, 21, "eye light"]],
	"md_swordsman_diag_down_attack3": [[34, 21, "eye light"], [38, 21, "eye light"]],
	"md_swordsman_diag_down_attack4": [[34, 22, "eye light"], [38, 22, "eye light"]],
	"md_swordsman_diag_down_attack5": [[34, 22, "eye light"], [38, 22, "eye light"]],
	"md_swordsman_diag_down_attack6": [[34, 20, "eye light"], [38, 20, "eye light"]],
	"md_swordsman_diag_down_attack7": [[34, 20, "eye light"], [38, 20, "eye light"]],
	"md_swordsman_diag_down_attack8": [[34, 18, "eye light"], [38, 18, "eye light"]],
	"md_swordsman_diag_down_dash0": [[34, 21, "eye light"], [38, 21, "eye light"]],
	"md_swordsman_diag_down_dash1": [[34, 22, "eye light"], [38, 22, "eye light"]],
	"md_swordsman_diag_down_dash2": [[34, 21, "eye light"], [38, 21, "eye light"]],
	"md_swordsman_diag_down_dash3": [[34, 21, "eye light"], [38, 21, "eye light"]],
	"md_swordsman_diag_down_dash4": [[34, 21, "eye light"], [38, 21, "eye light"]],
	"md_swordsman_diag_down_dash5": [[34, 20, "eye light"], [38, 20, "eye light"]],
	"md_swordsman_diag_down_roll0": [[34, 21, "eye light"], [38, 21, "eye light"]],
	"md_swordsman_diag_down_roll1": [[34, 22, "eye light"], [38, 22, "eye light"]],
	"md_swordsman_diag_down_roll2": [[34, 23, "eye light"], [38, 23, "eye light"]],
	"md_swordsman_diag_down_roll3": [[34, 23, "eye light"], [38, 23, "eye light"]],
	"md_swordsman_diag_down_roll4": [[34, 21, "eye light"], [38, 21, "eye light"]],
	"md_swordsman_diag_down_roll5": [[34, 20, "eye light"], [38, 20, "eye light"]],
	"md_swordsman_diag_down_roll6": [[34, 19, "eye light"], [38, 19, "eye light"]],
	"md_swordsman_diag_down_hit2": [[34, 20, "eye light"], [38, 20, "eye light"]],
	"md_swordsman_diag_down_hit3": [[34, 19, "eye light"], [38, 19, "eye light"]],
	"md_swordsman_side_idle0": [[26, 11, "eye light"]],
	"md_swordsman_side_idle1": [[26, 11, "eye light"]],
	"md_swordsman_side_idle2": [[26, 12, "eye light"]],
	"md_swordsman_side_idle3": [[26, 12, "eye light"]],
	"md_swordsman_side_idle4": [[26, 12, "eye light"]],
	"md_swordsman_side_idle5": [[26, 11, "eye light"]],
	"md_swordsman_side_walk0": [[26, 11, "eye light"]],
	"md_swordsman_side_walk1": [[26, 11, "eye light"]],
	"md_swordsman_side_walk2": [[26, 12, "eye light"]],
	"md_swordsman_side_walk3": [[26, 12, "eye light"]],
	"md_swordsman_side_walk4": [[26, 11, "eye light"]],
	"md_swordsman_side_walk5": [[26, 11, "eye light"]],
	"md_swordsman_side_walk6": [[26, 12, "eye light"]],
	"md_swordsman_side_walk7": [[26, 12, "eye light"]],
	"md_swordsman_side_attack0": [[38, 19, "eye light"]],
	"md_swordsman_side_attack1": [[37, 20, "eye light"]],
	"md_swordsman_side_attack2": [[41, 22, "eye light"]],
	"md_swordsman_side_attack3": [[42, 23, "eye light"]],
	"md_swordsman_side_attack4": [[41, 22, "eye light"]],
	"md_swordsman_side_attack5": [[39, 22, "eye light"]],
	"md_swordsman_side_attack6": [[38, 20, "eye light"]],
	"md_swordsman_side_attack7": [[38, 20, "eye light"]],
	"md_swordsman_side_attack8": [[38, 18, "eye light"]],
	"md_swordsman_side_dash0": [[38, 21, "eye light"]],
	"md_swordsman_side_dash1": [[39, 22, "eye light"]],
	"md_swordsman_side_dash2": [[39, 21, "eye light"]],
	"md_swordsman_side_dash3": [[42, 21, "eye light"]],
	"md_swordsman_side_dash4": [[39, 21, "eye light"]],
	"md_swordsman_side_dash5": [[38, 20, "eye light"]],
	"md_swordsman_side_roll0": [[38, 21, "eye light"]],
	"md_swordsman_side_roll1": [[39, 22, "eye light"]],
	"md_swordsman_side_roll2": [[40, 23, "eye light"]],
	"md_swordsman_side_roll3": [[41, 23, "eye light"]],
	"md_swordsman_side_roll4": [[39, 21, "eye light"]],
	"md_swordsman_side_roll5": [[38, 20, "eye light"]],
	"md_swordsman_side_roll6": [[38, 19, "eye light"]],
	"md_swordsman_side_hit2": [[38, 20, "eye light"]],
	"md_swordsman_side_hit3": [[38, 19, "eye light"]],
	# --- swordsman: end ---
	# --- archer: begin (written by sprite-tools/pilot/ar_rebake3.py --write) ---
	"ar_down_idle0": [[17, 11, "eye light"], [23, 11, "eye light"]],
	"ar_down_idle1": [[17, 11, "eye light"], [23, 11, "eye light"]],
	"ar_down_idle2": [[17, 12, "eye light"], [23, 12, "eye light"]],
	"ar_down_idle3": [[17, 12, "eye light"], [23, 12, "eye light"]],
	"ar_down_idle4": [[17, 12, "eye light"], [23, 12, "eye light"]],
	"ar_down_idle5": [[17, 11, "eye light"], [23, 11, "eye light"]],
	"ar_down_walk0": [[17, 11, "eye light"], [23, 11, "eye light"]],
	"ar_down_walk1": [[17, 12, "eye light"], [23, 12, "eye light"]],
	"ar_down_walk2": [[17, 12, "eye light"], [23, 12, "eye light"]],
	"ar_down_walk3": [[17, 11, "eye light"], [23, 11, "eye light"]],
	"ar_down_walk4": [[17, 11, "eye light"], [23, 11, "eye light"]],
	"ar_down_walk5": [[17, 12, "eye light"], [23, 12, "eye light"]],
	"ar_down_walk6": [[17, 12, "eye light"], [23, 12, "eye light"]],
	"ar_down_walk7": [[17, 11, "eye light"], [23, 11, "eye light"]],
	"ar_down_attack0": [[29, 19, "eye light"], [35, 19, "eye light"]],
	"ar_down_attack1": [[29, 19, "eye light"], [35, 19, "eye light"]],
	"ar_down_attack2": [[29, 19, "eye light"], [35, 19, "eye light"]],
	"ar_down_attack3": [[29, 19, "eye light"], [35, 19, "eye light"]],
	"ar_down_attack4": [[29, 19, "eye light"], [35, 19, "eye light"]],
	"ar_down_attack5": [[29, 19, "eye light"], [35, 19, "eye light"]],
	"ar_down_attack6": [[29, 19, "eye light"], [35, 19, "eye light"]],
	"ar_down_attack7": [[29, 19, "eye light"], [35, 19, "eye light"]],
	"ar_down_attack8": [[29, 19, "eye light"], [35, 19, "eye light"]],
	"ar_down_skill0": [[29, 20, "eye light"], [35, 20, "eye light"]],
	"ar_down_skill1": [[35, 19, "eye light"]],
	"ar_down_skill2": [[29, 19, "eye light"], [35, 19, "eye light"]],
	"ar_down_skill3": [[29, 19, "eye light"], [35, 19, "eye light"]],
	"ar_down_skill4": [[29, 19, "eye light"], [35, 19, "eye light"]],
	"ar_down_skill5": [[29, 19, "eye light"], [35, 19, "eye light"]],
	"ar_down_roll0": [[29, 22, "eye light"], [35, 22, "eye light"]],
	"ar_down_roll1": [[29, 27, "eye light"], [35, 27, "eye light"]],
	"ar_down_roll2": [[29, 32, "eye light"], [35, 32, "eye light"]],
	"ar_down_roll3": [[29, 32, "eye light"], [35, 32, "eye light"]],
	"ar_down_roll4": [[29, 27, "eye light"], [35, 27, "eye light"]],
	"ar_down_roll5": [[29, 22, "eye light"], [35, 22, "eye light"]],
	"ar_down_roll6": [[29, 19, "eye light"], [35, 19, "eye light"]],
	"ar_down_hit0": [[29, 20, "eye light"], [35, 20, "eye light"]],
	"ar_down_hit1": [[29, 21, "eye light"], [35, 21, "eye light"]],
	"ar_down_hit2": [[29, 20, "eye light"], [35, 20, "eye light"]],
	"ar_down_hit3": [[29, 19, "eye light"], [35, 19, "eye light"]],
	"ar_down_fall0": [[29, 20, "eye light"], [35, 20, "eye light"]],
	"ar_down_fall1": [[29, 27, "eye light"], [35, 27, "eye light"]],
	"ar_down_fall2": [[29, 33, "eye light"], [35, 33, "eye light"]],
	"ar_diag_down_idle0": [[22, 11, "eye light"], [26, 11, "eye light"]],
	"ar_diag_down_idle1": [[22, 11, "eye light"], [26, 11, "eye light"]],
	"ar_diag_down_idle2": [[22, 12, "eye light"], [26, 12, "eye light"]],
	"ar_diag_down_idle3": [[22, 12, "eye light"], [26, 12, "eye light"]],
	"ar_diag_down_idle4": [[22, 12, "eye light"], [26, 12, "eye light"]],
	"ar_diag_down_idle5": [[22, 11, "eye light"], [26, 11, "eye light"]],
	"ar_diag_down_walk0": [[22, 11, "eye light"], [26, 11, "eye light"]],
	"ar_diag_down_walk1": [[22, 12, "eye light"], [26, 12, "eye light"]],
	"ar_diag_down_walk2": [[22, 12, "eye light"], [26, 12, "eye light"]],
	"ar_diag_down_walk3": [[22, 11, "eye light"], [26, 11, "eye light"]],
	"ar_diag_down_walk4": [[22, 11, "eye light"], [26, 11, "eye light"]],
	"ar_diag_down_walk5": [[22, 12, "eye light"], [26, 12, "eye light"]],
	"ar_diag_down_walk6": [[22, 12, "eye light"], [26, 12, "eye light"]],
	"ar_diag_down_walk7": [[22, 11, "eye light"], [26, 11, "eye light"]],
	"ar_diag_down_attack0": [[34, 19, "eye light"], [38, 19, "eye light"]],
	"ar_diag_down_attack1": [[34, 19, "eye light"], [38, 19, "eye light"]],
	"ar_diag_down_attack2": [[34, 19, "eye light"], [38, 19, "eye light"]],
	"ar_diag_down_attack3": [[34, 19, "eye light"], [38, 19, "eye light"]],
	"ar_diag_down_attack4": [[34, 19, "eye light"], [38, 19, "eye light"]],
	"ar_diag_down_attack5": [[34, 19, "eye light"], [38, 19, "eye light"]],
	"ar_diag_down_attack6": [[34, 19, "eye light"], [38, 19, "eye light"]],
	"ar_diag_down_attack7": [[34, 19, "eye light"], [38, 19, "eye light"]],
	"ar_diag_down_attack8": [[34, 19, "eye light"], [38, 19, "eye light"]],
	"ar_diag_down_skill0": [[34, 20, "eye light"], [38, 20, "eye light"]],
	"ar_diag_down_skill1": [[34, 19, "eye light"], [38, 19, "eye light"]],
	"ar_diag_down_skill2": [[34, 19, "eye light"], [38, 19, "eye light"]],
	"ar_diag_down_skill3": [[34, 19, "eye light"], [38, 19, "eye light"]],
	"ar_diag_down_skill4": [[34, 19, "eye light"], [38, 19, "eye light"]],
	"ar_diag_down_skill5": [[34, 19, "eye light"], [38, 19, "eye light"]],
	"ar_diag_down_roll0": [[35, 22, "eye light"], [39, 22, "eye light"]],
	"ar_diag_down_roll1": [[36, 27, "eye light"], [40, 27, "eye light"]],
	"ar_diag_down_roll2": [[37, 32, "eye light"], [41, 32, "eye light"]],
	"ar_diag_down_roll3": [[37, 32, "eye light"], [41, 32, "eye light"]],
	"ar_diag_down_roll4": [[36, 27, "eye light"], [40, 27, "eye light"]],
	"ar_diag_down_roll5": [[35, 22, "eye light"], [39, 22, "eye light"]],
	"ar_diag_down_roll6": [[34, 19, "eye light"], [38, 19, "eye light"]],
	"ar_diag_down_hit0": [[34, 20, "eye light"], [38, 20, "eye light"]],
	"ar_diag_down_hit1": [[34, 21, "eye light"], [38, 21, "eye light"]],
	"ar_diag_down_hit2": [[34, 20, "eye light"], [38, 20, "eye light"]],
	"ar_diag_down_hit3": [[34, 19, "eye light"], [38, 19, "eye light"]],
	"ar_diag_down_fall0": [[33, 20, "eye light"], [37, 20, "eye light"]],
	"ar_diag_down_fall1": [[35, 27, "eye light"], [39, 27, "eye light"]],
	"ar_diag_down_fall2": [[37, 33, "eye light"], [41, 33, "eye light"]],
	"ar_side_idle0": [[26, 11, "eye light"]],
	"ar_side_idle1": [[26, 11, "eye light"]],
	"ar_side_idle2": [[26, 12, "eye light"]],
	"ar_side_idle3": [[26, 12, "eye light"]],
	"ar_side_idle4": [[26, 12, "eye light"]],
	"ar_side_idle5": [[26, 11, "eye light"]],
	"ar_side_walk0": [[26, 11, "eye light"]],
	"ar_side_walk1": [[26, 12, "eye light"]],
	"ar_side_walk2": [[26, 12, "eye light"]],
	"ar_side_walk3": [[26, 11, "eye light"]],
	"ar_side_walk4": [[26, 11, "eye light"]],
	"ar_side_walk5": [[26, 12, "eye light"]],
	"ar_side_walk6": [[26, 12, "eye light"]],
	"ar_side_walk7": [[26, 11, "eye light"]],
	"ar_side_attack0": [[38, 19, "eye light"]],
	"ar_side_attack3": [[38, 19, "eye light"]],
	"ar_side_attack7": [[38, 19, "eye light"]],
	"ar_side_attack8": [[38, 19, "eye light"]],
	"ar_side_skill0": [[38, 20, "eye light"]],
	"ar_side_skill5": [[38, 19, "eye light"]],
	"ar_side_roll0": [[39, 22, "eye light"]],
	"ar_side_roll1": [[40, 27, "eye light"]],
	"ar_side_roll2": [[41, 32, "eye light"]],
	"ar_side_roll3": [[41, 32, "eye light"]],
	"ar_side_roll4": [[40, 27, "eye light"]],
	"ar_side_roll5": [[39, 22, "eye light"]],
	"ar_side_roll6": [[38, 19, "eye light"]],
	"ar_side_hit0": [[38, 20, "eye light"]],
	"ar_side_hit1": [[38, 21, "eye light"]],
	"ar_side_hit2": [[38, 20, "eye light"]],
	"ar_side_hit3": [[38, 19, "eye light"]],
	"ar_side_fall0": [[37, 20, "eye light"]],
	"ar_side_fall1": [[39, 27, "eye light"]],
	"ar_side_fall2": [[41, 33, "eye light"]],
	# --- archer: end ---
	# --- dosa: begin (written by sprite-tools/pilot/do_hand.py --write) ---
	"do_down_idle0": [[17, 11, "eye light"], [23, 11, "eye light"]],
	"do_down_idle1": [[17, 11, "eye light"], [23, 11, "eye light"]],
	"do_down_idle2": [[17, 12, "eye light"], [23, 12, "eye light"]],
	"do_down_idle3": [[17, 12, "eye light"], [23, 12, "eye light"]],
	"do_down_idle4": [[17, 12, "eye light"], [23, 12, "eye light"]],
	"do_down_idle5": [[17, 11, "eye light"], [23, 11, "eye light"]],
	"do_down_walk0": [[17, 11, "eye light"], [23, 11, "eye light"]],
	"do_down_walk1": [[17, 12, "eye light"], [23, 12, "eye light"]],
	"do_down_walk2": [[17, 12, "eye light"], [23, 12, "eye light"]],
	"do_down_walk3": [[17, 11, "eye light"], [23, 11, "eye light"]],
	"do_down_walk4": [[17, 11, "eye light"], [23, 11, "eye light"]],
	"do_down_walk5": [[17, 12, "eye light"], [23, 12, "eye light"]],
	"do_down_walk6": [[17, 12, "eye light"], [23, 12, "eye light"]],
	"do_down_walk7": [[17, 11, "eye light"], [23, 11, "eye light"]],
	"do_down_attack0": [[29, 19, "eye light"], [35, 19, "eye light"]],
	"do_down_attack1": [[29, 19, "eye light"], [35, 19, "eye light"]],
	"do_down_attack2": [[29, 20, "eye light"], [35, 20, "eye light"]],
	"do_down_attack3": [[29, 20, "eye light"], [35, 20, "eye light"]],
	"do_down_attack4": [[29, 20, "eye light"], [35, 20, "eye light"]],
	"do_down_attack5": [[29, 20, "eye light"], [35, 20, "eye light"]],
	"do_down_attack6": [[29, 19, "eye light"], [35, 19, "eye light"]],
	"do_down_attack7": [[29, 19, "eye light"], [35, 19, "eye light"]],
	"do_down_attack8": [[29, 19, "eye light"], [35, 19, "eye light"]],
	"do_down_skill0": [[29, 20, "eye light"], [35, 20, "eye light"]],
	"do_down_skill1": [[29, 19, "eye light"], [35, 19, "eye light"]],
	"do_down_skill2": [[29, 21, "eye light"], [35, 21, "eye light"]],
	"do_down_skill3": [[29, 21, "eye light"], [35, 21, "eye light"]],
	"do_down_skill4": [[29, 20, "eye light"], [35, 20, "eye light"]],
	"do_down_skill5": [[29, 19, "eye light"], [35, 19, "eye light"]],
	"do_down_roll0": [[29, 22, "eye light"], [35, 22, "eye light"]],
	"do_down_roll1": [[29, 27, "eye light"], [35, 27, "eye light"]],
	"do_down_roll2": [[29, 32, "eye light"], [35, 32, "eye light"]],
	"do_down_roll3": [[29, 32, "eye light"], [35, 32, "eye light"]],
	"do_down_roll4": [[29, 27, "eye light"], [35, 27, "eye light"]],
	"do_down_roll5": [[29, 22, "eye light"], [35, 22, "eye light"]],
	"do_down_roll6": [[29, 19, "eye light"], [35, 19, "eye light"]],
	"do_down_hit0": [[29, 20, "eye light"], [35, 20, "eye light"]],
	"do_down_hit1": [[29, 21, "eye light"], [35, 21, "eye light"]],
	"do_down_hit2": [[29, 20, "eye light"], [35, 20, "eye light"]],
	"do_down_hit3": [[29, 19, "eye light"], [35, 19, "eye light"]],
	"do_down_fall0": [[29, 20, "eye light"], [35, 20, "eye light"]],
	"do_down_fall1": [[29, 27, "eye light"], [35, 27, "eye light"]],
	"do_down_fall2": [[29, 33, "eye light"], [35, 33, "eye light"]],
	"do_diag_down_idle0": [[22, 11, "eye light"], [26, 11, "eye light"]],
	"do_diag_down_idle1": [[22, 11, "eye light"], [26, 11, "eye light"]],
	"do_diag_down_idle2": [[22, 12, "eye light"], [26, 12, "eye light"]],
	"do_diag_down_idle3": [[22, 12, "eye light"], [26, 12, "eye light"]],
	"do_diag_down_idle4": [[22, 12, "eye light"], [26, 12, "eye light"]],
	"do_diag_down_idle5": [[22, 11, "eye light"], [26, 11, "eye light"]],
	"do_diag_down_walk0": [[22, 11, "eye light"], [26, 11, "eye light"]],
	"do_diag_down_walk1": [[22, 12, "eye light"], [26, 12, "eye light"]],
	"do_diag_down_walk2": [[22, 12, "eye light"], [26, 12, "eye light"]],
	"do_diag_down_walk3": [[22, 11, "eye light"], [26, 11, "eye light"]],
	"do_diag_down_walk4": [[22, 11, "eye light"], [26, 11, "eye light"]],
	"do_diag_down_walk5": [[22, 12, "eye light"], [26, 12, "eye light"]],
	"do_diag_down_walk6": [[22, 12, "eye light"], [26, 12, "eye light"]],
	"do_diag_down_walk7": [[22, 11, "eye light"], [26, 11, "eye light"]],
	"do_diag_down_attack0": [[34, 19, "eye light"], [38, 19, "eye light"]],
	"do_diag_down_attack1": [[33, 19, "eye light"], [37, 19, "eye light"]],
	"do_diag_down_attack2": [[34, 20, "eye light"], [38, 20, "eye light"]],
	"do_diag_down_attack3": [[35, 20, "eye light"], [39, 20, "eye light"]],
	"do_diag_down_attack4": [[35, 20, "eye light"], [39, 20, "eye light"]],
	"do_diag_down_attack5": [[35, 20, "eye light"], [39, 20, "eye light"]],
	"do_diag_down_attack6": [[34, 19, "eye light"], [38, 19, "eye light"]],
	"do_diag_down_attack7": [[34, 19, "eye light"], [38, 19, "eye light"]],
	"do_diag_down_attack8": [[34, 19, "eye light"], [38, 19, "eye light"]],
	"do_diag_down_skill0": [[34, 20, "eye light"], [38, 20, "eye light"]],
	"do_diag_down_skill1": [[34, 19, "eye light"], [38, 19, "eye light"]],
	"do_diag_down_skill2": [[35, 21, "eye light"], [39, 21, "eye light"]],
	"do_diag_down_skill3": [[35, 21, "eye light"], [39, 21, "eye light"]],
	"do_diag_down_skill4": [[34, 20, "eye light"], [38, 20, "eye light"]],
	"do_diag_down_skill5": [[34, 19, "eye light"], [38, 19, "eye light"]],
	"do_diag_down_roll0": [[35, 22, "eye light"], [39, 22, "eye light"]],
	"do_diag_down_roll1": [[36, 27, "eye light"], [40, 27, "eye light"]],
	"do_diag_down_roll2": [[37, 32, "eye light"], [41, 32, "eye light"]],
	"do_diag_down_roll3": [[37, 32, "eye light"], [41, 32, "eye light"]],
	"do_diag_down_roll4": [[36, 27, "eye light"], [40, 27, "eye light"]],
	"do_diag_down_roll5": [[35, 22, "eye light"], [39, 22, "eye light"]],
	"do_diag_down_roll6": [[34, 19, "eye light"], [38, 19, "eye light"]],
	"do_diag_down_hit0": [[33, 20, "eye light"], [37, 20, "eye light"]],
	"do_diag_down_hit1": [[32, 21, "eye light"], [36, 21, "eye light"]],
	"do_diag_down_hit2": [[33, 20, "eye light"], [37, 20, "eye light"]],
	"do_diag_down_hit3": [[34, 19, "eye light"], [38, 19, "eye light"]],
	"do_diag_down_fall0": [[33, 20, "eye light"], [37, 20, "eye light"]],
	"do_diag_down_fall1": [[35, 27, "eye light"], [39, 27, "eye light"]],
	"do_diag_down_fall2": [[37, 33, "eye light"], [41, 33, "eye light"]],
	"do_side_idle0": [[26, 11, "eye light"]],
	"do_side_idle1": [[26, 11, "eye light"]],
	"do_side_idle2": [[26, 12, "eye light"]],
	"do_side_idle3": [[26, 12, "eye light"]],
	"do_side_idle4": [[26, 12, "eye light"]],
	"do_side_idle5": [[26, 11, "eye light"]],
	"do_side_walk0": [[26, 11, "eye light"]],
	"do_side_walk1": [[26, 12, "eye light"]],
	"do_side_walk2": [[26, 12, "eye light"]],
	"do_side_walk3": [[26, 11, "eye light"]],
	"do_side_walk4": [[26, 11, "eye light"]],
	"do_side_walk5": [[26, 12, "eye light"]],
	"do_side_walk6": [[26, 12, "eye light"]],
	"do_side_walk7": [[26, 11, "eye light"]],
	"do_side_attack0": [[38, 19, "eye light"]],
	"do_side_attack1": [[37, 19, "eye light"]],
	"do_side_attack2": [[38, 20, "eye light"]],
	"do_side_attack3": [[39, 20, "eye light"]],
	"do_side_attack4": [[39, 20, "eye light"]],
	"do_side_attack5": [[39, 20, "eye light"]],
	"do_side_attack6": [[38, 19, "eye light"]],
	"do_side_attack7": [[38, 19, "eye light"]],
	"do_side_attack8": [[38, 19, "eye light"]],
	"do_side_skill0": [[38, 20, "eye light"]],
	"do_side_skill1": [[38, 19, "eye light"]],
	"do_side_skill2": [[39, 21, "eye light"]],
	"do_side_skill3": [[39, 21, "eye light"]],
	"do_side_skill4": [[38, 20, "eye light"]],
	"do_side_skill5": [[38, 19, "eye light"]],
	"do_side_roll0": [[39, 22, "eye light"]],
	"do_side_roll1": [[40, 27, "eye light"]],
	"do_side_roll2": [[41, 32, "eye light"]],
	"do_side_roll3": [[41, 32, "eye light"]],
	"do_side_roll4": [[40, 27, "eye light"]],
	"do_side_roll5": [[39, 22, "eye light"]],
	"do_side_roll6": [[38, 19, "eye light"]],
	"do_side_hit0": [[37, 20, "eye light"]],
	"do_side_hit1": [[36, 21, "eye light"]],
	"do_side_hit2": [[37, 20, "eye light"]],
	"do_side_hit3": [[38, 19, "eye light"]],
	"do_side_fall0": [[37, 20, "eye light"]],
	"do_side_fall1": [[39, 27, "eye light"]],
	"do_side_fall2": [[41, 33, "eye light"]],
	# --- dosa: end ---
}
const SCREEN_SLACK := 0.2 # L* a place's screen numbers may drift by before it counts as worse (GPU rounding)


## Every picture the screen shows: each composed frame, and each grid that no frame uses as a part. (A part is
## measured inside the frames it is laid in, where its neighbours are.)
static func shown() -> Array:
	var frames := Sprites.frames()
	var used := {}
	for n in frames:
		_used(frames[n].layers, used)
	return Sprites.names().filter(func(n): return frames.has(n) or not used.has(n))


static func _used(layers: Array, used: Dictionary) -> void:
	for l in layers:
		if l[0] is Array:
			_used(l[0], used)
		else:
			used[(l[0] as String).get_slice("~", 0)] = true


static func is_actor(name: String) -> bool:
	return Painter.actor_art().has(name.get_slice("_", 0))


## One image's numbers: { lone, colours, near, outline } (outline only when actor). keep: [[x, y, why]].
static func measure(img: Image, actor: bool, keep: Array = []) -> Dictionary:
	var w := img.get_width()
	var h := img.get_height()
	var src := img
	if img.get_format() != Image.FORMAT_RGBA8:
		src = img.duplicate()
		src.convert(Image.FORMAT_RGBA8)
	var px := src.get_data().to_int32_array()
	var kept := {}
	for k in keep:
		kept[k[1] * w + k[0]] = true
	var lone := 0
	var colours := {}
	var edge := {}
	for y in h:
		var row := y * w
		for x in w:
			var i := row + x
			var v := px[i]
			if (v & 0xFF000000) != 0xFF000000:
				continue
			colours[v] = true
			if actor:
				if x == 0 or y == 0 or x == w - 1 or y == h - 1 \
						or (px[i - 1] & 0xFF000000) != 0xFF000000 or (px[i + 1] & 0xFF000000) != 0xFF000000 \
						or (px[i - w] & 0xFF000000) != 0xFF000000 or (px[i + w] & 0xFF000000) != 0xFF000000:
					edge[v] = true
			var up := y > 0
			var dn := y < h - 1
			var lf := x > 0
			var rt := x < w - 1
			var alone := not ((lf and px[i - 1] == v) or (rt and px[i + 1] == v) \
					or (up and (px[i - w] == v or (lf and px[i - w - 1] == v) or (rt and px[i - w + 1] == v))) \
					or (dn and (px[i + w] == v or (lf and px[i + w - 1] == v) or (rt and px[i + w + 1] == v))))
			if alone and not kept.has(i):
				lone += 1
	var out := { "lone": lone, "colours": colours.size(), "near": near_pairs(colours.keys()).size() }
	if actor:
		out.outline = edge.size()
	return out


## The pairs of colours (packed RGBA8 ints, or Colors) closer than NEAR, by their places in cs: [[i, j, ΔE]].
static func near_pairs(cs: Array) -> Array:
	var labs := cs.map(func(c): return lab(c if c is Color else unpack(c)))
	var out := []
	for i in cs.size():
		for j in range(i + 1, cs.size()):
			var d: float = labs[i].distance_to(labs[j])
			if d < NEAR:
				out.append([i, j, d])
	return out


static func unpack(v: int) -> Color:
	return Color8(v & 0xFF, (v >> 8) & 0xFF, (v >> 16) & 0xFF, (v >> 24) & 0xFF)


static func _lin(c: float) -> float:
	return c / 12.92 if c <= 0.04045 else pow((c + 0.055) / 1.055, 2.4)


static func _f(t: float) -> float:
	return pow(t, 1.0 / 3.0) if t > 0.008856 else 7.787 * t + 16.0 / 116.0


## CIE Lab (D65) of an sRGB colour, alpha ignored.
static func lab(c: Color) -> Vector3:
	var r := _lin(c.r)
	var g := _lin(c.g)
	var b := _lin(c.b)
	var fx := _f((0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047)
	var fy := _f(0.2126 * r + 0.7152 * g + 0.0722 * b)
	var fz := _f((0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883)
	return Vector3(116.0 * fy - 16.0, 500.0 * (fx - fy), 200.0 * (fy - fz))


## L* alone, from the packed RGBA8 int: the screen check's measure of brightness.
static func lightness(v: int) -> float:
	var r := _lin((v & 0xFF) / 255.0)
	var g := _lin(((v >> 8) & 0xFF) / 255.0)
	var b := _lin(((v >> 16) & 0xFF) / 255.0)
	return 116.0 * _f(0.2126 * r + 0.7152 * g + 0.0722 * b) - 16.0


## Every shown picture's numbers: name -> { lone, colours, near[, outline] }. Measured on the worker threads: the
## images are made here first (Sprites caches as it goes, which is not for threads), then measured in parallel.
static func measure_all() -> Dictionary:
	var names := shown()
	var images := names.map(func(n): return Sprites.image(n))
	var actors := names.map(func(n): return is_actor(n))
	var results := []
	results.resize(names.size())
	var task := WorkerThreadPool.add_group_task(func(i: int) -> void:
		results[i] = measure(images[i], actors[i], KEEP.get(names[i], [])), names.size())
	WorkerThreadPool.wait_for_group_task_completion(task)
	var out := {}
	for i in names.size():
		out[names[i]] = results[i]
	return out


## The baseline file: { sprites: name -> [lone, colours, near(, outline)], screens: place -> { ground, edge } }.
static func load_baseline(path := BASELINE) -> Dictionary:
	if not FileAccess.file_exists(path):
		return { "sprites": {}, "screens": {} }
	var read = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not read is Dictionary:
		return { "sprites": {}, "screens": {} }
	return { "sprites": read.get("sprites", {}), "screens": read.get("screens", {}) }


## Writes the baseline one picture a line, sorted, so a change shows as the lines it touched.
static func save_baseline(b: Dictionary, path := BASELINE) -> void:
	var lines := []
	var names: Array = b.sprites.keys()
	names.sort()
	for n in names:
		lines.append("\t\t%s: %s" % [JSON.stringify(n), JSON.stringify(b.sprites[n].map(func(v): return int(v)))])
	var places: Array = b.screens.keys()
	places.sort()
	var screens := []
	for p in places:
		var s: Dictionary = b.screens[p]
		screens.append("\t\t%s: { \"ground\": %.1f, \"edge\": %.1f }" % [JSON.stringify(p), s.ground, s.edge])
	var text := "{\n\t\"screens\": {\n%s\n\t},\n\t\"sprites\": {\n%s\n\t}\n}\n" % [",\n".join(screens), ",\n".join(lines)]
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


static func _row(m: Dictionary) -> Array:
	var out := []
	for k in KINDS:
		if m.has(k):
			out.append(m[k])
	return out


## Compares the pictures' numbers with the baseline: { fails: [message], better: [name], holding: count }.
## A picture in the baseline may be as bad as its line and no worse; one not in it must meet RULES.
static func judge(measured: Dictionary, base: Dictionary) -> Dictionary:
	var fails := []
	var better := []
	var holding := 0
	var names: Array = measured.keys()
	names.sort()
	for n in names:
		var m: Dictionary = measured[n]
		var line: Array = base.get(n, [])
		var ok := true
		var improved := false
		for i in KINDS.size():
			var k: String = KINDS[i]
			if not m.has(k):
				continue
			var rule: int = RULES[k]
			var allowed: int = rule if line.size() <= i else maxi(rule, int(line[i]))
			if m[k] > rule:
				ok = false
			if m[k] > allowed:
				if line.is_empty():
					fails.append("[%s] %s is new and has %s %d (the rule is %d): %s" % [ID[k], n, k, m[k], rule, _fix(k)])
				else:
					fails.append("[%s] %s got worse: %s %d, its baseline is %d: %s" % [ID[k], n, k, m[k], int(line[i]), _fix(k)])
			elif line.size() > i and m[k] < int(line[i]):
				improved = true
		if ok:
			holding += 1
		if improved:
			better.append(n)
	return { "fails": fails, "better": better, "holding": holding }


static func _fix(kind: String) -> String:
	match kind:
		"lone":
			return "join each 1 px to a neighbour of its colour or remove it; one meant to be alone goes in ArtChecks.KEEP with its reason"
		"colours":
			return "merge colours until the frame has %d or fewer" % MOST_COLOURS
		"near":
			return "two colours closer than ΔE %.0f read as one: use one of them (docs/ART.md 6)" % NEAR
		_:
			return "draw the silhouette's outer edge in its one outline key (docs/ART.md 5)"


## The new baseline: each picture's line lowered to what it measures now, never raised; pictures gone are dropped;
## new ones that meet the rules are added. Only run when judge() has no fails.
static func lowered(measured: Dictionary, base: Dictionary) -> Dictionary:
	var out := {}
	for n in measured:
		var row := _row(measured[n])
		var line: Array = base.get(n, [])
		for i in row.size():
			if line.size() > i:
				row[i] = mini(row[i], int(line[i]))
		out[n] = row
	return out


## The A5-A7 line of ./verify: { fails: [message], summary: String, worst: [[name, score]] }. update: lower the
## baseline to what is measured (only when nothing fails).
static func run(update := false) -> Dictionary:
	var measured := measure_all()
	var base := load_baseline()
	var first := not FileAccess.file_exists(BASELINE)
	var j := judge(measured, base.sprites)
	var fails: Array = j.fails
	var note := ""
	if first:
		fails = [] if update else ["no art baseline yet (%s): record it on purpose with ./verify --update-art-baseline" % BASELINE]
		if update:
			base.sprites = lowered(measured, {})
			save_baseline(base)
			note = "; the baseline is recorded"
	elif update and fails.is_empty():
		base.sprites = lowered(measured, base.sprites)
		save_baseline(base)
		note = "; the baseline is lowered to these (%d better)" % j.better.size()
	elif not j.better.is_empty():
		note = "; %d got better than their baseline (./verify --update-art-baseline to keep it)" % j.better.size()
	var pal := palette_near()
	var summary := "art checks: %d of %d pictures meet A5-A7 (the rest held at their baseline)%s; PALETTE has %d near pairs (reported)" % [j.holding, measured.size(), note, pal.size()]
	return { "fails": fails, "summary": summary, "measured": measured }


## The pairs of PALETTE keys closer than NEAR, solid colours only: reported, not a failure (A6).
static func palette_near() -> Array:
	var keys := Sprites.PALETTE.keys().filter(func(k): return Sprites.PALETTE[k].a >= 1.0)
	var cols: Array = keys.map(func(k): return Sprites.PALETTE[k])
	var out := []
	for p in near_pairs(cols):
		out.append([keys[p[0]], keys[p[1]], p[2]])
	return out


## How bad a picture is, for listing the worst: lone pixels, colours over the rule, near pairs and outline colours
## over one, added.
static func score(m: Dictionary) -> int:
	return m.lone + maxi(0, m.colours - MOST_COLOURS) + m.near + maxi(0, m.get("outline", 1) - 1)


## An image from rows of letters and a small palette, for the selftests.
static func grid(rows: Array, inks: Dictionary) -> Image:
	var img := Image.create_empty(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			img.set_pixel(x, y, inks.get(rows[y][x], Color(0, 0, 0, 0)))
	return img


## Each rule's planted bad picture is caught and its good one passes (G4), and the ratchet holds a line.
static func selftest() -> Array:
	var out := []
	var inks := { "a": Color("#806040"), "b": Color("#304060"), "k": Color("#1b1726"), "n": Color("#816141"), "h": Color(1, 1, 1, 0.4) }
	# A5
	if measure(grid(["aaa", "aba", "aaa"], inks), false).lone != 1:
		out.append("[A5] missed its planted lone pixel")
	if measure(grid(["aab", "aab", "aaa"], inks), false).lone != 0:
		out.append("[A5] flagged two pixels that touch")
	if measure(grid(["aaa", "aba", "aaa"], inks), false, [[1, 1, "an eye's light"]]).lone != 0:
		out.append("[A5] counted a pixel KEEP lets be")
	if measure(grid(["hhh", "hah", "hhh"], inks), false).lone != 1:
		out.append("[A5] took a see-through neighbour for the same colour")
	# A6
	var many := Image.create_empty(17, 2, false, Image.FORMAT_RGBA8)
	for x in 17:
		many.set_pixel(x, 0, Color.from_hsv(x / 17.0, 0.8, 0.8))
		many.set_pixel(x, 1, Color.from_hsv(x / 17.0, 0.8, 0.8))
	if measure(many, false).colours != 17:
		out.append("[A6] did not count 17 colours")
	if measure(grid(["aabb", "aabb"], inks), false).colours != 2:
		out.append("[A6] miscounted two colours")
	if measure(grid(["aann", "aann"], inks), false).near != 1:
		out.append("[A6] missed two colours ΔE < 3 apart")
	if measure(grid(["aabb", "aabb"], inks), false).near != 0:
		out.append("[A6] took two far colours for near ones")
	# A7
	if measure(grid(["kkkk", "kaab", "kaab", "kbbb"], inks), true).outline != 2:
		out.append("[A7] missed an edge in two colours")
	if measure(grid(["......", ".kkkk.", ".kaak.", ".kkkk.", "......"], inks), true).outline != 1:
		out.append("[A7] flagged a one-colour outline")
	if measure(grid(["kkkk", "kaab", "kaab", "kbbb"], inks), false).has("outline"):
		out.append("[A7] measured the outline of a picture that is not an actor")
	# the ratchet
	var bad := judge({ "x": { "lone": 3, "colours": 4, "near": 0 } }, { "x": [2, 4, 0] })
	if bad.fails.is_empty():
		out.append("[ratchet] let a picture get worse than its baseline")
	var held := judge({ "x": { "lone": 2, "colours": 4, "near": 0 } }, { "x": [2, 4, 0] })
	if not held.fails.is_empty() or held.holding != 0:
		out.append("[ratchet] failed a picture at its baseline, or counted it as meeting the rule")
	if judge({ "y": { "lone": 1, "colours": 4, "near": 0 } }, {}).fails.is_empty():
		out.append("[ratchet] let a new picture break the rule")
	var up := judge({ "x": { "lone": 1, "colours": 4, "near": 0 } }, { "x": [2, 4, 0] })
	if not up.fails.is_empty() or up.better != ["x"] or lowered({ "x": { "lone": 1, "colours": 4, "near": 0 } }, { "x": [2, 4, 0] }).x != [1, 4, 0]:
		out.append("[ratchet] did not take a better picture as better, or did not lower its line")
	if lowered({ "x": { "lone": 5, "colours": 4, "near": 0 } }, { "x": [2, 4, 0] }).x[0] != 2:
		out.append("[ratchet] raised a line")
	out += screen_selftest()
	return out


## A8's arithmetic, given the two layers' pixels (packed RGBA8 ints, w wide) and the walking rect:
## { ground: the standard deviation of L* over the bare ground inside walk, edge: how the actors' silhouettes stand
## off the ground right outside them; -1 when no actor shows }. step: every step-th pixel each way for the ground.
## edge: every solid actor pixel with a 4-neighbour that is not solid (A7's silhouette edge) is paired with each bare
## ground pixel within RING px of it that no actor covers; the pairs' |L* difference| at EDGE_QUANTILE (the lower
## quartile: how well the weakest quarter of the edge reads). Not the body's mean against the ground's: a dark
## outline round dark clothes reads well on brown ground, and a mean counted it as sinking in (DECISIONS 2026-11-30).
const RING := 2
const EDGE_QUANTILE := 0.25
static func screen_numbers(bare: PackedInt32Array, actors: PackedInt32Array, w: int, h: int, walk: Rect2i, step := 2) -> Dictionary:
	var n := 0
	var sum := 0.0
	var sq := 0.0
	var cache := {}
	for y in range(walk.position.y, walk.end.y, step):
		for x in range(walk.position.x, walk.end.x, step):
			var l := _l(bare[y * w + x], cache)
			n += 1
			sum += l
			sq += l * l
	var mean := sum / maxi(1, n)
	var ground := sqrt(maxf(0.0, sq / maxi(1, n) - mean * mean))
	var diffs := PackedFloat32Array()
	for i in actors.size():
		if (actors[i] & 0xFF000000) != 0xFF000000:
			continue
		var x := i % w
		var y := i / w
		if x > 0 and x < w - 1 and y > 0 and y < h - 1 \
				and (actors[i - 1] & 0xFF000000) == 0xFF000000 and (actors[i + 1] & 0xFF000000) == 0xFF000000 \
				and (actors[i - w] & 0xFF000000) == 0xFF000000 and (actors[i + w] & 0xFF000000) == 0xFF000000:
			continue
		var l := _l(actors[i], cache)
		for dy in range(-RING, RING + 1):
			var yy: int = y + dy
			if yy < 0 or yy >= h:
				continue
			for dx in range(-RING, RING + 1):
				var xx: int = x + dx
				if xx < 0 or xx >= w:
					continue
				var k := yy * w + xx
				if (actors[k] & 0xFF000000) != 0xFF000000:
					diffs.append(absf(l - _l(bare[k], cache)))
	if diffs.is_empty():
		return { "ground": ground, "edge": -1.0 }
	diffs.sort()
	return { "ground": ground, "edge": diffs[int((diffs.size() - 1) * EDGE_QUANTILE)] }


static func _l(v: int, cache: Dictionary) -> float:
	var l: float = cache.get(v, -1.0)
	if l < 0.0:
		l = lightness(v)
		cache[v] = l
	return l


## A place's numbers against its line: worse is a higher ground or a lower edge, by more than SCREEN_SLACK.
static func judge_screen(place: String, now: Dictionary, base: Dictionary) -> Array:
	if not base.has(place) or not base[place].has("edge"):
		return ["[A8] %s has no screen baseline: record it on purpose with ./verify --update-art-baseline" % place]
	var out := []
	var line: Dictionary = base[place]
	if now.ground > line.ground + SCREEN_SLACK:
		out.append("[A8] %s's walking ground got busier: L* sd %.1f, its baseline is %.1f: the ground is the quiet layer (docs/ART.md 3); give its details one small change of lightness, hue or saturation" % [place, now.ground, line.ground])
	if now.edge < line.edge - SCREEN_SLACK:
		out.append("[A8] %s's actors stand off the ground less: silhouette edge L* %.1f, its baseline is %.1f: actors are the loud layer (docs/ART.md 3); a dark outline, or a wider lightness step where the edge meets the ground" % [place, now.edge, line.edge])
	return out


## A body drawn from rows of letters into a 12 x 12 screen at (2, 2), for screen_selftest: k outline, d dark
## clothes, g the ground's own grey, W white.
static func _body(rows: Array) -> PackedInt32Array:
	var inks := { "k": Color("#1b1726"), "d": Color("#24345a"), "g": Color8(128, 128, 128), "W": Color.WHITE }
	var out := PackedInt32Array()
	out.resize(144)
	for y in rows.size():
		for x in rows[y].length():
			if inks.has(rows[y][x]):
				out[(y + 2) * 12 + x + 2] = inks[rows[y][x]].to_abgr32()
	return out


static func screen_selftest() -> Array:
	var out := []
	var w := 12
	var h := 12
	var flat := PackedInt32Array()
	var checks := PackedInt32Array()
	var none := PackedInt32Array()
	var grey := Color8(128, 128, 128).to_abgr32() # mid ground, L* 54
	for y in h:
		for x in w:
			flat.append(grey)
			checks.append(Color.WHITE.to_abgr32() if (x + y) % 2 == 0 else Color.BLACK.to_abgr32())
			none.append(0)
	var r := Rect2i(0, 0, w, h)
	if screen_numbers(checks, none, w, h, r, 1).ground < 40.0:
		out.append("[A8] took a checkerboard for quiet ground")
	if screen_numbers(flat, none, w, h, r, 1).ground > 0.01:
		out.append("[A8] found contrast in flat ground")
	var line := { "p": { "ground": 8.0, "edge": 20.0 } }
	# bad: no outline, the ground's own colour: it does not stand off the ground at all
	var lost := _body(["gggggg", "gggggg", "gggggg", "gggggg", "gggggg", "gggggg"])
	if judge_screen("p", screen_numbers(flat, lost, w, h, r, 1), line).is_empty():
		out.append("[A8] passed a body of the ground's colour with no outline")
	# good: dark clothes in a dark outline on mid ground: the edge reads
	var dark := _body(["kkkkkk", "kddddk", "kddddk", "kddddk", "kddddk", "kkkkkk"])
	if not judge_screen("p", screen_numbers(flat, dark, w, h, r, 1), line).is_empty():
		out.append("[A8] failed dark clothes in a dark outline on mid ground")
	# good: a dark outline round a body whose mean is near the ground's (white and dark halves): a mean called it lost
	var half := _body(["kkkkkk", "kWWWWk", "kWWWWk", "kddddk", "kddddk", "kkkkkk"])
	if not judge_screen("p", screen_numbers(flat, half, w, h, r, 1), line).is_empty():
		out.append("[A8] failed an outlined body whose mean lightness is near the ground's")
	# bad: dark clothes, but the edge is the ground's colour: the edge is what the eye finds, and it is lost
	var rim := _body(["gggggg", "gddddg", "gddddg", "gddddg", "gddddg", "gggggg"])
	if judge_screen("p", screen_numbers(flat, rim, w, h, r, 1), line).is_empty():
		out.append("[A8] passed a body whose edge is the ground's colour")
	if judge_screen("p", { "ground": 9.0, "edge": 20.0 }, line).is_empty():
		out.append("[A8] let the ground get busier than its baseline")
	if judge_screen("p", { "ground": 8.0, "edge": 19.0 }, line).is_empty():
		out.append("[A8] let the actors stand off the ground less than their baseline")
	if judge_screen("q", { "ground": 8.0, "edge": 20.0 }, line).is_empty():
		out.append("[A8] let a place with no baseline pass")
	if judge_screen("p", { "ground": 8.0, "edge": 30.0 }, { "p": { "ground": 8.0, "split": 20.0 } }).is_empty():
		out.append("[A8] judged against an old (mean) line as if it were an edge line")
	if not judge_screen("p", { "ground": 8.1, "edge": 19.9 }, line).is_empty():
		out.append("[A8] failed a place within its slack")
	return out
