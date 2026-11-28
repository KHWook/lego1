## Every picture in the game, drawn as text: one character is one pixel and PALETTE says which colour it is.
## SPRITES are whole grids. HALVES are left halves of symmetric pictures: each row is mirrored to make the right half.
## A frame (frames()) is parts laid on one canvas, later parts over earlier ones, so a character's body and legs
## are drawn once and posed many times. tools/art_sheet.gd saves them enlarged; tools/preview.gd lays them out on a
## 960x540 field at the size the game shows them.
extends RefCounted

const PALETTE := {
	".": Color(0, 0, 0, 0),
	"_": Color(0.04, 0.02, 0.06, 0.38), # ground shadow
	"k": Color("#1b1726"), # outline
	"s": Color("#f7cba6"), "S": Color("#e09a77"), "z": Color("#a85f50"), "0": Color("#f2958a"), # skin, mouth, blush
	"e": Color("#2b2246"), "W": Color("#ffffff"), # eyes
	"1": Color("#5a5470"), "2": Color("#2f2b40"), "3": Color("#1e1b2a"), # hair
	"v": Color("#4d4862"), "V": Color("#24212f"), "u": Color(0.1, 0.09, 0.15, 0.62), # gat: the brim is horsehair, half see-through
	"i": Color("#f3ecdc"), "I": Color("#cfc4ab"), "p": Color("#fffaf0"), "T": Color("#9c8f78"), # ivory robe
	"w": Color("#fde3cc"), "U": Color("#5a4470"), "m": Color("#9a78b8"), "9": Color("#b8675c"),
	"P": Color("#93c9b4"), "+": Color("#5b9b8c"), "=": Color("#3a6a66"), # dokkaebi skin
	"^": Color("#efc191"), "%": Color("#d89a6a"), "&": Color("#b0704a"), "*": Color("#7a4634"), # folklore dokkaebi skin, ochre
	"4": Color("#7a8194"), "5": Color("#565c70"), "6": Color("#3a3e4f"), "7": Color("#24262f"), # roof tiles
	"8": Color("#9a4530"), "d": Color("#62291f"), "t": Color("#3f8f6b"), # pillar and dancheong
	"<": Color("#a3c86a"), ">": Color("#6e9c48"), "~": Color("#46703a"), # goblin skin
	"E": Color("#1a2442"), "K": Color("#3a3550"), "q": Color("#55506a"), # the 48x56 test
	"a": Color("#eef2f7"), "A": Color("#b4bfcd"), "Z": Color("#7a849b"), "Q": Color("#4b5170"), # steel
	"c": Color("#5a70a3"), "C": Color("#384d7e"), "D": Color("#24345a"), # vest
	"r": Color("#f2735a"), "R": Color("#c8403f"), "X": Color("#82263a"), # scarf and cape
	"l": Color("#b98150"), "L": Color("#845634"), "n": Color("#52331f"), # leather
	"y": Color("#ffd96b"), "Y": Color("#c4943b"), # gold
	"f": Color("#fff7c8"), "F": Color("#ffd34d"), "o": Color("#ff9a33"), "O": Color("#e85a2a"), "x": Color("#a8302a"), # fire
	"b": Color("#5e5668"), "B": Color("#433b4e"), "N": Color("#2e2837"), "M": Color("#201b28"), # basalt
	"g": Color("#8a8090"), "G": Color("#6b6375"), # ash
	"h": Color("#5b4b4c"), "H": Color("#69585a"), "j": Color("#463a3e"), "J": Color("#7d6d6c"), # canyon ground
}

const SPRITES := {
	# The swordsman seen from the side, facing right: head and body. The legs are their own parts.
	"swd_side_top": [
		"................................",
		"...........kkkkkkkk.............",
		"...........kvVVVVVk.............",
		"...........kvVVVVVk.............",
		"...........kvVVVVVk.............",
		"...........kvVVVVVk.............",
		"...........kVVVVVVk.............",
		"..kkkkkkkkkVVVVVVVVkkkkkkkkk....",
		".kuuuuuuuuuuuuuuuuuuuuuuuuuuk...",
		"..kkkkkkkkkkkkkkkkkkkkkkkkkk....",
		"......k3VVVVVVVVVVVVk...........",
		"......k3222222Yssssssk..........",
		"......k32222223sseessk..........",
		"......k3222222YssWessk..........",
		"......k33222223s0eessk..........",
		".......k33222Ysssszsk...........",
		"........k333SSSsssk.............",
		"..........kkkkSSSkk.............",
		".........kiCCCCCiSk.............",
		"........kICkiIIIkiCk............",
		"........kICkIIIIkCDk............",
		"........kICkIIIIkCDk............",
		"........kRrRksSskRrk............",
		".........kkkkkIiIk..............",
	],
	"swd_side_legs_stand": [
		".........kIiIIiIIk..............",
		"...........kQZZQk...............",
		"...........knLlLk...............",
		"...........knLLLk...............",
		"...........knLLLLk..............",
		".........__kkkkkk__.............",
		".........____________...........",
		"................................",
	],
	"swd_side_legs_stride": [
		".........kIiIIiIIk..............",
		"..........kQZkkZQk..............",
		".........knLk..kLLk.............",
		"........knLk....kLLk............",
		".......knnLk....kLLLk...........",
		"......_kkkkk____kkkkk_..........",
		"........______________..........",
		"................................",
	],
	"swd_side_legs_lift": [
		".........kIiIIiIIk..............",
		"...........kQZZQk...............",
		"...........knLlLk...............",
		"...........knLLLLk..............",
		"...........kkkkkkk..............",
		".........____________...........",
		"..........__________............",
		"................................",
	],
	# Front and back share the legs.
	"swd_legs_stand": [
		"..........kIiIIiIIiIIk..........",
		"...........kQZZkkZZQk...........",
		"...........knLlkklLnk...........",
		"...........knLLkkLLnk...........",
		"..........knnLLkkLLnnk..........",
		"........__kkkkk..kkkkk__........",
		".........______________.........",
		"................................",
	],
	"swd_legs_step": [
		"..........kIiIIiIIiIIk..........",
		"...........kQZZkkZZQk...........",
		"...........knLlkklLnk...........",
		"...........knLLkkLLnnk..........",
		"..........knnLLkkkkkkk..........",
		"........__kkkkk_______..........",
		".........______________.........",
		"................................",
	],
	# The swordsman at 40x44 from the side, facing right, from the headband down. Shaded by hand.
	"md_side_body": [
		"...........kKVVVVVVyVVVVVVVk............",
		"..........k32222222Ysssssssk............",
		"..........k32222222nss3333sk............",
		"..........k32222222Ysssssssk............",
		"..........k322222zSnssseeesk............",
		"..........k322222zSYsssWUesk............",
		"..........k332222zSnsssUmesk............",
		"..........k33222222Ys00sssSk............",
		"...........k333222SSYssssssk............",
		"............k333SSSSnssss9k.............",
		"..............kzSSSSsYssk...............",
		"................zSSSS.n.................",
		"...............TTTTTTTEpY...............",
		"............ETpiiiiiiiTCpE..............",
		"...........EDTpiiiiiiITCYE..............",
		"...........EDTiiiiiiIITCCE..............",
		"...........ETiiiiiiiiITCnE..............",
		"...........TiiiiiiiiIITCYE..............",
		"..........TiiiiiiiiIIITDDE..............",
		"..........TIiiiiiiIIIITDDE..............",
		"...........TTTIIIIIIITTDDE..............",
		"............TTTTTTTTTzsSzX..............",
		".............XRRRRRRRzzzzX..............",
		".............TiIiiIiiIiiIT..............",
		"............TiiIiiIiiIiiIT..............",
		"............TiiIiiIiiIiiIiT.............",
		"...........TiIiiIiiIiiIiiIT.............",
		"...........TIiIIiIIiIIiIIiT.............",
		"...........TTTTTTTTTTTTTTTT.............",
	],
	# Legs from row 38: the first row hides under the hem unless the body bobs up.
	"md_legs_stand": [
		"..............TiIT....TIiT..............",
		"..............TiIT....TIiT..............",
		"..............kqVk....kVqk..............",
		".............kqVVk....kVVqk.............",
		".............kkkkk....kkkkk.............",
		"..........____________________..........",
	],
	"md_legs_step": [
		"..............TiIT....TIiT..............",
		"..............TiIT....TIiT..............",
		"..............kqVk....kVqk..............",
		".............kqVVk....kkkkk.............",
		".............kkkkk......................",
		"..........____________________..........",
	],
	"md_side_legs_stand": [
		".................TiiIT..................",
		".................TiiIT..................",
		".................kqVVk..................",
		".................kqVVVk.................",
		".................kkkkkk.................",
		".............______________.............",
	],
	"md_side_legs_stride": [
		"...............TiIT.TiiT................",
		"..............TiIT...TiiT...............",
		".............kqVk.....kqVk..............",
		"............kqVVk.....kqVVk.............",
		"............kkkkk.....kkkkk.............",
		"..........._________________............",
	],
	"md_side_legs_pass": [
		".................TiiIT..................",
		".................TiiIT..................",
		".................kqVVk..................",
		".................kkkkkk.................",
		"........................................",
		"..............____________..............",
	],
	# The knight's sword at his left hip, hilt up.
	"kn_sword": [
		".kk..",
		"kYYk.",
		".kLk.",
		".kLk.",
		"kYYYk",
		".kAk.",
		".kAk.",
		".kQk.",
	],
	# The folklore dokkaebi's knobbly club with gold studs ("금 나와라 뚝딱"), held upright in its right hand.
	"dok2_club": [
		"..kkkk..",
		".klllLk.",
		"kllylLnk",
		"klllLLnk",
		"klyllLyk",
		"kllLlLnk",
		"kLllyLnk",
		".kLLLnk.",
		"..kLnk..",
		"..kLnk..",
		"..kLnk..",
		"..kLnk..",
		"..kLnk..",
		"..kLnk..",
		"..kLnk..",
		"..kLnk..",
	],
	# The dokkaebi's wooden club, in its right hand.
	"dok_club": [
		"..kkk.",
		".klLLk",
		"klLLnk",
		"kLLnLk",
		"klLLnk",
		".kLnk.",
		".kLnk.",
		"..kLk.",
		"..kLk.",
		"..kLk.",
		"..kLk.",
	],
	# A corner of a giwa house (48x48 sample): tiled roof, eave tile ends, rafters, a dancheong band, pillar, wall, window, stone base.
	"hanok_corner": [
		"..........kkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkk",
		"..........k7777777777777777777777777777777777777",
		".........kiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiii",
		".........k66666666666666666666666666666666666666",
		".........ki6456645664566456645664566456645664566",
		"........ki66456645664566456645664566456645664566",
		"........ki66456645664566456645664566456645664566",
		".......ki677567756775677567756775677567756775677",
		"......ki4566456645664566456645664566456645664566",
		"......ki4566456645664566456645664566456645664566",
		".....ki64566456645664566456645664566456645664566",
		".....ki75677567756775677567756775677567756775677",
		"....ki664566456645664566456645664566456645664566",
		"...ki5664566456645664566456645664566456645664566",
		"...ki5664566456645664566456645664566456645664566",
		"..ki56775677567756775677567756775677567756775677",
		"..ki45664566456645664566456645664566456645664566",
		".ki645664566456645664566456645664566456645664566",
		"ki6645664566456645664566456645664566456645664566",
		".k66i466i466i466i466i466i466i466i466i466i466i466",
		"...k77777777777777777777777777777777777777777777",
		".....klnnlnnlnnlnnlnnlnnlnnlnnlnnlnnlnnlnnlnnlnn",
		"......ktCRRCttCRRCttCRRCttCRRCttCRRCttCRRCttCRRC",
		"......k77777777777777777777777777777777777777777",
		"......k88dk8888888888888888888888888888888888888",
		"......k88dkddddddddddddddddddddddddddddddddddddd",
		"......k88dkIIIIIIIIIIIIIIILnIIIIIIIIIIIIIIIIIIII",
		"......k88dkiiiiiiiiiiiiiiiLniiLLLLLLLLLLLLLLLiii",
		"......k88dkiiiiiiiiiiiiiiiLniiLpplpplpplpplpLiii",
		"......k88dkiiiiiiiiiiiiiiiLniiLpplpplpplpplpLiii",
		"......k88dkiiiiiiiiiiiiiiiLniiLlllllllllllllLiii",
		"......k88dkiiiiiiiiiiiiiiiLniiLpplpplpplpplpLiii",
		"......k88dkiiiiiiiiiiiiiiiLniiLpplpplpplpplpLiii",
		"......k88dkLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLL",
		"......k88dkiiiiiiiiiiiiiiiLniiLpplpplpplpplpLiii",
		"......k88dkiiiiiiiiiiiiiiiLniiLpplpplpplpplpLiii",
		"......k88dkiiiiiiiiiiiiiiiLniiLlllllllllllllLiii",
		"......k88dkiiiiiiiiiiiiiiiLniiLpplpplpplpplpLiii",
		"......k88dkiiiiiiiiiiiiiiiLniiLpplpplpplpplpLiii",
		"......k88dkiiiiiiiiiiiiiiiLniiLLLLLLLLLLLLLLLiii",
		"......k88dkiiiiiiiiiiiiiiiLniiiiiiiiiiiiiiiiiiii",
		"......k88dkiiiiiiiiiiiiiiiLniiiiiiiiiiiiiiiiiiii",
		"......k88dkiiiiiiiiiiiiiiiLniiiiiiiiiiiiiiiiiiii",
		"......k88dkLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLLL",
		"....kbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb",
		"....kBBBkBBBBBBBkBBBBBBBkBBBBBBBkBBBBBBBkBBBBBBB",
		"....kNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNN",
		"....____________________________________________",
	],
	# The goblin's dagger, in its right hand.
	"gob_dagger": [
		".k..",
		"kak.",
		"kak.",
		"kak.",
		"kYYk",
		".kn.",
		".kn.",
	],
	# A corner of a half-timbered house (48x48 sample): tiled roof, timber frame, plaster, braces, a glass window, stone base.
	"timber_corner": [
		"............knkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkk",
		"............knXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX",
		"...........knrrrrrXrrrrrXrrrrrXrrrrrXrrrrrXrrrrr",
		"...........knRRRRRXRRRRRXRRRRRXRRRRRXRRRRRXRRRRR",
		"..........knXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX",
		"..........knrrrXrrrrrXrrrrrXrrrrrXrrrrrXrrrrrXrr",
		".........knRRRRXRRRRRXRRRRRXRRRRRXRRRRRXRRRRRXRR",
		".........knXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX",
		"........knrrXrrrrrXrrrrrXrrrrrXrrrrrXrrrrrXrrrrr",
		"........knRRXRRRRRXRRRRRXRRRRRXRRRRRXRRRRRXRRRRR",
		".......knXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX",
		".......knXrrrrrXrrrrrXrrrrrXrrrrrXrrrrrXrrrrrXrr",
		"......knRXRRRRRXRRRRRXRRRRRXRRRRRXRRRRRXRRRRRXRR",
		"......knXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX",
		".....knrrrrrXrrrrrXrrrrrXrrrrrXrrrrrXrrrrrXrrrrr",
		".....knRRRRRXRRRRRXRRRRRXRRRRRXRRRRRXRRRRRXRRRRR",
		"....knXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX",
		"....knrrrXrrrrrXrrrrrXrrrrrXrrrrrXrrrrrXrrrrrXrr",
		"...knRRRRXRRRRRXRRRRRXRRRRRXRRRRRXRRRRRXRRRRRXRR",
		"...knXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX",
		"..kkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkk",
		"....77777777777777777777777777777777777777777777",
		"......nnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnn",
		"......nnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnn",
		"......nLIIIIIIIIIInLIIIIIIIIIInLIIIIIIIIIInLIIII",
		"......nLiiiiiiiiiinLiiiiiiiiiinLinnnnnnnninLiiii",
		"......nLiiiiiiiiiinLiiiiiiiiiinLinccnnDDninLiiii",
		"......nLiiiiiiiiiinLiiiiiiiiiinLinnnnnnnninLiiii",
		"......nLiiiiiiiiiinLiiiiiiiiiinLinDDnnccninLiiii",
		"......nLiiiiiiiiiinLiiiiiiiiiinLinDDnnDDninLiiii",
		"......nLiiiiiiiiiinLiiiiiiiiiinLinnnnnnnninLiiii",
		"......nLiiiiiiiiiinLiiiiiiiiiinLiiiiiiiiiinLiiii",
		"......nnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnn",
		"......nLnniiiiiiiinLnniiiiiiiinLnniiiiiiiinLnnii",
		"......nLinniiiiiiinLinniiiiiiinLinniiiiiiinLinni",
		"......nLiinniiiiiinLiinniiiiiinLiinniiiiiinLiinn",
		"......nLiiinniiiiinLiiinniiiiinLiiinniiiiinLiiin",
		"......nLiiiinniiiinLiiiinniiiinLiiiinniiiinLiiii",
		"......nLiiiiinniiinLiiiiinniiinLiiiiinniiinLiiii",
		"......nLiiiiiinniinLiiiiiinniinLiiiiiinniinLiiii",
		"......nLiiiiiiinninLiiiiiiinninLiiiiiiinninLiiii",
		"......nLiiiiiiiinnnLiiiiiiiinnnLiiiiiiiinnnLiiii",
		"......nLiiiiiiiiinnLiiiiiiiiinnLiiiiiiiiinnLiiii",
		"......nnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnn",
		"....kbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb",
		"....kBBBkBBBBBBBkBBBBBBBkBBBBBBBkBBBBBBBkBBBBBBB",
		"....kNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNNN",
		"....____________________________________________",
	],
	# The sash's knot and tassel, left of centre (48x56 test).
	"hd_knot": [
		".RR.",
		"RrrR",
		".RR.",
		".RX.",
		".RX.",
		"..X.",
	],
	# The right eye's highlight on its left like the left eye's, since mirroring puts it on the outside (40x44 test).
	"md_eye_r": [
		"WUe",
		"Ume",
	],
	# A nose: one shaded pixel right of centre, since the light comes from the left (40x44 test).
	"md_nose": [
		"S",
	],
	# The hwando at the hip for the 48x56 test.
	"hd_sword": [
		".......kk",
		"......knk",
		".....knk.",
		"....knk..",
		"..kYYk...",
		".kYkk....",
		"kQk......",
		"kk.......",
	],
	# The sword at the hip: front view (left hip, hilt up and out) and side view (hilt forward).
	"swd_hip_front": [
		".....kk",
		"....knk",
		"...knk.",
		".kYYk..",
		"kQk....",
		"kk.....",
	],
	"swd_hip_side": [
		"......kk",
		".....knk",
		"kkkkkYk.",
		"kLLLLk..",
		"kkkkk...",
	],
	# Ember canyon ground: one tile that tiles, and things lying on it.
	"ground_canyon": [
		"hhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhh",
		"hhhhHhhhhhhhhhhhhhhhjhhhhhhhhhhh",
		"hhhHHhhhhhhhhhJhhhhhhjhhhhhhhhhh",
		"hhhhhhhhhhhhhhhhhhhhhhjjhhhhhhhh",
		"hhhhhhhhjhhhhhhhhhhhhhhhjhhhhhhh",
		"hhhhhhhjhhhhhhhhhhhhhhhhhhhhhHhh",
		"hhhhhhjhhhhhhhhhhhhhhhhhhhhhHHhh",
		"hhhhhhjhhhhhhhhHhhhhhhhhhhhhhhhh",
		"hhhhhhhjhhhhhhHHhhhhhhhhhhhhhhhh",
		"hhhhhhhhjjhhhhhhhhhhhhhhhJhhhhhh",
		"hhhhhhhhhhjhhhhhhhhhhhhhhhhhhhhh",
		"hhJhhhhhhhhhhhhhhhhhhhhhhhhhhhhh",
		"hhhhhhhhhhhhhhhhhhhhhhHhhhhhhhhh",
		"hhhhhhhhhhhhhhhhhhhhhHHhhhhhhhhh",
		"hhhhhhhhhhhhhhhhjhhhhhhhhhhhhhhh",
		"hhhhhhhhhhhhhhhjhhhhhhhhhhhhhhhh",
		"hhhhhHhhhhhhhhjhhhhhhhhhhhhhhhhh",
		"hhhhHHhhhhhhhhjhhhhhhhhhhhhjhhhh",
		"hhhhhhhhhhhhhhhjjhhhhhhhhhjhhhhh",
		"hhhhhhhhhhhhhhhhhjhhhhhhhjhhhhhh",
		"hhhhhhhhhhJhhhhhhhjhhhhhhhhhhhhh",
		"hhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhh",
		"hhhhhhhhhhhhhhhhhhhhhhhhhhhhhhHh",
		"hhhhhhhhhhhhhhhhhhhhhhhhhhhhhHHh",
		"hhjhhhhhhhhhhhhhHhhhhhhhhhhhhhhh",
		"hhhjhhhhhhhhhhhHHhhhhhhhhhhhhhhh",
		"hhhhjhhhhhhhhhhhhhhhhhhhhhhhhhhh",
		"hhhhjhhhhhhhhhhhhhhhhhhJhhhhhhhh",
		"hhhhhjhhhhhhhhhhhhhhhhhhhhhhhhhh",
		"hhhhhhhhhhhhhhhhhhhhjhhhhhhhhhhh",
		"hhhhhhhhhhhhhhhhhhhjhhhhhhhhhhhh",
		"hhhhhhhhhhhhhhhhhhjhhhhhhhhhhhhh",
	],
	"rock": [
		"....kkkkkk......",
		"..kkbbbbBBkk....",
		".kbbbbBBBBBBk...",
		"kbbbBBBBBBBBNk..",
		"kbbBBBBBBBNNNk..",
		"kBBBBBBBBNNNNNk.",
		"kBBBBBBBNNNNNMk.",
		".kNNNNNNNNNMMk..",
		"..kkkkkkkkkkk...",
		"._____________..",
	],
	"ember_crack": [
		"......kk................",
		"....kkOOkk......kk......",
		"..kkOooFOOkkk.kkOOk.....",
		".kOoFfffooOOOkOoFOOkk...",
		"..kkOooFoOkkkkkOoooOOkk.",
		"....kkOOkk.....kkOOkk...",
		"......kk.........kk.....",
	],
	"ash": [
		"..........",
		"....gg....",
		"..gGGGgg..",
		".gGGGGGGg.",
		"..GGGGGG..",
	],
}

const HALVES := {
	# The swordsman from the front: head and body, left half.
	"swd_down_top": [
		"................",
		"...........kkkkk",
		"...........kvVVV",
		"...........kvVVV",
		"...........kvVVV",
		"...........kvVVV",
		"...........kVVVV",
		"..kkkkkkkkkVVVVV",
		".kuuuuuuuuuuuuuu",
		"..kkkkkkkkkkkkkk",
		"........k3VVVVVV",
		".......k2Yssssss",
		".......k23sseess",
		".......k2YssWess",
		".......k33sseess",
		"........k2Y0ssss",
		".........k3ssssz",
		"..........kkkSSS",
		"......kiiIkCCiSs",
		"......kiIIkDCCis",
		"......kIIIkDCCCi",
		"......kIIIkDCCCC",
		"......ksSkRrRRRR",
		".......kkkIiIiIi",
	],
	# The swordsman from behind: hair, scarf, cape, left half. The sword is laid over it.
	"swd_up_top": [
		"................",
		"...........kkkkk",
		"...........kvVVV",
		"...........kvVVV",
		"...........kvVVV",
		"...........kvVVV",
		"...........kVVVV",
		"..kkkkkkkkkVVVVV",
		".kuuuuuuuuuuuuuu",
		"..kkkkkkkkkkkkkk",
		"........k3VVVVVV",
		".......k22232222",
		".......k22232232",
		".......k32232232",
		".......k33233233",
		"........k3332333",
		".........k333333",
		"..........kkkSSS",
		"......kiiIkCCCCC",
		"......kiIIkDCCCC",
		"......kIIIkDCCDC",
		"......kIIIkDCCDC",
		"......ksSkRRrRRR",
		".......kkkIiIiIi",
	],
	# A fire spirit, two flickers.
	"fire_spirit_a": [
		"............",
		"...........k",
		"..........kF",
		"..........kF",
		".........kFo",
		".........kFo",
		"........kOFo",
		"........kOoF",
		".......kOooF",
		"......kOooFF",
		".....kOooFFF",
		".....kOoFFff",
		"....kOoFFfff",
		"....kOoFeeff",
		"....kOoFWeff",
		"....kOoFeeff",
		"....kOoF0Fff",
		"....kOooFFFx",
		".....kOooFFF",
		".....kOOooFF",
		"......kOOooo",
		".......kkOOO",
		".........kkk",
		"............",
	],
	"fire_spirit_b": [
		"............",
		"............",
		"............",
		"...........k",
		"..........kF",
		".........kFo",
		".........kOF",
		"........kOoF",
		".......kOooF",
		"......kOooFF",
		".....kOooFFF",
		".....kOoFFff",
		"....kOoFFfff",
		"....kOoFeeff",
		"....kOoFWeff",
		"....kOoFeeff",
		"....kOoF0Fff",
		"....kOooFFFx",
		".....kOooFFF",
		".....kOOooFF",
		"......kOOooo",
		".......kkOOO",
		".........kkk",
		"............",
	],
	# An ember beetle: a basalt shell with glowing seams. Two steps of its legs.
	"beetle_a": [
		"............",
		"............",
		"............",
		"......k.....",
		".......k....",
		"........kkkk",
		".......kNBBB",
		".......kNFBB",
		"...kkkkkkkkk",
		"...kbbbbBBBo",
		"..kbbbBBBBBo",
		".kbbBBBOBBBo",
		"kkbBBBoOBBBo",
		".kBBBBBBoBBo",
		".kBBOBBBBNNO",
		"kkBBoOBBNNNo",
		".kNBBBBBNNNo",
		".kNNBBBNNNNO",
		"kkNNNNNNMMMk",
		"..kkNNMMMMMk",
		"....kkkkkkkk",
		"..__________",
		"............",
		"............",
	],
	"beetle_b": [
		"............",
		"............",
		"............",
		".......k....",
		".......k....",
		"........kkkk",
		".......kNBBB",
		".......kNFBB",
		"...kkkkkkkkk",
		"...kbbbbBBBo",
		"..kbbbBBBBBo",
		".kbbBBBOBBBo",
		".kbBBBoOBBBo",
		"kkBBBBBBoBBo",
		".kBBOBBBBNNO",
		".kBBoOBBNNNo",
		"kkNBBBBBNNNo",
		".kNNBBBNNNNO",
		".kNNNNNNMMMk",
		"kkkkNNMMMMMk",
		"....kkkkkkkk",
		"..__________",
		"............",
		"............",
	],
	# A western knight at 40x44 (a style test): plumed helmet, tabard, mail sleeves, cape. Left half, lit from the left.
	"kn_down": [
		"..................kk",
		".................krr",
		"................krrr",
		"................krrR",
		"...............kkrRR",
		"............kkkkkkRX",
		"...........kaaAAAAAA",
		"..........kaaAAAAAAA",
		"..........kaAAAAAAAA",
		"..........kaAAAAAAAa",
		"..........kAAAAAAAAa",
		"..........kAAZZZZZZZ",
		"..........kAZkkkkkkk",
		"..........kAZsssssss",
		"..........kAZs333sss",
		"..........kAZseeesss",
		"..........kAZsWUesss",
		"..........kAZsUUesss",
		"..........kAZs00ssss",
		"..........kAZZsssssz",
		"...........kAZZZZsss",
		".............kZQQQQQ",
		".......kkkk.kcCCCCCC",
		"......kaaaAAkcCCCCCC",
		"....kRkaAAAZkCCCCCCy",
		"....kRkAAZZQkCCCCCyY",
		"....kRRkkkkkkCCCCDyY",
		"....kRkZQZkRkCCCCDDy",
		"....kRkQZQkRRkCCCDDD",
		"....kRkZQZkRRkDCCDDD",
		"....kRkAaAkRRkDDCDDD",
		"....kRkAAZkRRkLlLLLy",
		"....kRkkkkRRkDCCCCDC",
		"....kRRRRRkQkDCCCCDC",
		"....kRRRRkQZkDCCCCDC",
		"....kXXXkZQZkDDCCDDD",
		"....kkkkkkkkkkkkkkkk",
		".............kQZQk..",
		".............kaAAk..",
		".............kAAZk..",
		".............kAAZk..",
		"............kaAAZk..",
		"............kkkkkk..",
		"........____________",
	],
	# The swordsman at 40x44: parts every view shares or swaps. Halves are lit from the left (LIT).
	# The gat, rows 0 to 9 of every view.
	"md_gat": [
		"....................",
		".................kkk",
		".................kvV",
		"................kKvV",
		"................kKVV",
		"......kkkkkkkkkkkKKK",
		"....kkkuuuuuuuuukKKK",
		"..kkuuuuuuuuuuuuuuuu",
		"...kuuuuuuuuKKKKKKKK",
		"....kkkkkkkkkkkkkkkk",
	],
	# The front from the headband down (rows 10 to 38): face, gat string, vest, sleeves, sash, pleated skirt.
	"md_down_body": [
		"...........kyVVVVVVV",
		"..........k321ssssss",
		"..........k32Ys3333s",
		"..........k323ssssss",
		"..........k32Yeeeess",
		"..........k323sWUess",
		"..........k32YsUmess",
		"..........k323ssSsss",
		"..........k3SY00ssss",
		"...........kSnsssss9",
		"..............Yzzsss",
		"...............n.zSS",
		"...........TTTTYpSSS",
		".........TTpiiiEnpSS",
		".......TpiiiiIEcYpiS",
		"......TpiiiiIIECCnpi",
		"......TiiiiiIIECCYDp",
		".....TiiiiiIITECCCni",
		".....TiiiiIIIT.ECCYi",
		".....TIiiiIIIT.EDCDn",
		"......TTIIIITT.EDDDi",
		".........zsSz..XRrRR",
		".........zzz...XRRRR",
		"..............TiIiiI",
		".............TiiIiiI",
		"............TiiiIiiI",
		"...........TiIiiIiiI",
		"..........TIiIIiIIiI",
		"..........TTTTTTTTTT",
	],
	# The back from the headband down: hair, the collar at the nape, the vest's back slit.
	"md_up_body": [
		"...........kKVVVVVVV",
		"..........k322232222",
		"..........k322232232",
		"..........k322232232",
		"..........k332232232",
		"..........k332332332",
		"..........k333333333",
		"..........k333333333",
		"...........k33333333",
		"............kkk33333",
		"..............kkSSSS",
		".................zSS",
		"...........TTTTEcCpp",
		".........TTpiiiEcCCC",
		".......TpiiiiIEcCCCC",
		"......TpiiiiIIECCCCC",
		"......TiiiiiIIECCCCD",
		".....TiiiiiIITECCCDC",
		".....TiiiiIIIT.ECCDE",
		".....TIiiiIIIT.EDCDE",
		"......TTIIIITT.EDDDE",
		".........zSSz..XRRRR",
		".........zzz...XRRRR",
		"..............TiIiiI",
		".............TiiIiiI",
		"............TiiiIiiI",
		"...........TiIiiIiiI",
		"..........TIiIIiIIiI",
		"..........TTTTTTTTTT",
	],
	# A dokkaebi (32x32 sample): one horn, a wild mane, a grin, a straw cape. Left half, lit from the left.
	"dok_down": [
		"................",
		"...............k",
		"..............ki",
		"..............kI",
		".....k...k...kiI",
		"....kDk.kDk.kDiI",
		"....kDDkDDDkDDDi",
		"...kDDDDDDDDDDDD",
		"..kDDDDDDDDDDDDD",
		"..kDDD+PPPPPPPPP",
		"..kDD+PPPPPPPPPP",
		"..kD+PPkkkkkPPPP",
		"..kD+PPkWyek+PPP",
		"..kD+PPkyeek+PPP",
		"..kD+PPPkkkPPPPP",
		"..kD++kkkkkkkkkk",
		"..kD+kppXpppXppp",
		"...kD+=kXXXXXXXX",
		"....kD=+kkkkkkkk",
		"......k=++++++++",
		".......kk=======",
		"....kP+klLlLlLlL",
		"...kP++klLlLlLlL",
		"...kP+=knLlLlLlL",
		"...k+==knLnLlLnL",
		"...kPPkknLnLnLnL",
		"...kkk.kCCCCCCCC",
		".......kCCCCCCDD",
		"........kCCDk...",
		"........k++=k...",
		".......k+++=k...",
		"......__________",
	],
	# A folklore dokkaebi (28x31): no horns. A shaggy mane that makes the head tall, heavy brows, a big round nose, a
	# wide grin with two fangs, a pot belly, arms that hang to the knees, hemp shorts, big bare feet. Left half, lit.
	"dok2_down": [
		".....k..k..k..",
		"....k1kk1kk1k.",
		"..k.k111111111",
		".k1k1111111111",
		"..k11111111111",
		".k111111111111",
		".k111111k1%1%%",
		"k11111k%%%%%%%",
		".k1111k%We%%%%",
		"k11111k%ee%%&&",
		".k1111k%%%&^^^",
		"k1111k&%%%&^*&",
		".k111k1kkkkkkk",
		"..k11k1kxxxxxx",
		"...k1k1%kkWxxx",
		"....kk1k&%kkkk",
		"...kk&%%%%%%%%",
		"..k%&%%%%%%%%%",
		".k%&&k%%%%%%%%",
		".k%&k.k%%%%%%%",
		".k%&k.k&%%%%%%",
		".k%&k.kYlYlYlY",
		".k%&k.kiiiiiii",
		".k%&k.kiIiiiii",
		"k%%&&kkiiiiiii",
		"k%&&*k.kIiiiIk",
		".kkkk..k&%%k..",
		"......k&%%%k..",
		".....k&%%%%%k.",
		".....kkkkkkkk.",
		"....__________",
	],
	# A goblin (32x32 sample): pointed ears, a hooked nose, a toothy grin, a leather tunic. Left half, lit from the left.
	"gob_down": [
		"................",
		"................",
		"................",
		"................",
		"................",
		"..........kkkkkk",
		"........kk<<<<<<",
		".......k<<<<>>>>",
		"kk....k<<>>>>>>>",
		"k<k...k<>>>>>>>>",
		".k<kk.k>>kkkk>>>",
		"..k<<kk>kyyek>>>",
		"...k<>>>kyeek>><",
		"....k>>>>kkk>>~<",
		"....k>>>>>>>>~~<",
		"....k>>>>>>>>>kk",
		".....k>kkkkkkkkk",
		".....k>kpXpXXXXX",
		"......kk>kkkkkkk",
		"........kk>>>>>>",
		".........k~~~~~~",
		"......kk<klllllL",
		".....k<<>klLLLLL",
		".....k<>>kLLLLLL",
		".....k>>~knnnnny",
		".....k<>kkLlLLLL",
		".....kkk.kLLLLLL",
		".........kkkkkkk",
		"..........k>>k..",
		"..........k>~k..",
		".........knnnk..",
		"......__________",
	],
	# The swordsman at 48x56 (a style test): taller, outlines in each material's own dark, more shades. Left half.
	"hd_swd_down": [
		"........................",
		"...................kkkkk",
		"..................kKvvVV",
		"..................kKvVVV",
		"..................kKvVVV",
		"..................kKKVVV",
		".......kkkkkkkkkkkkKVVVV",
		"....kkkuuuuuuuuuuukKVVVV",
		"..kkuuuuuuuuuuuuuuuuKKKK",
		"...kuuuuuuuuuuKKKKKKKKKK",
		".....kkkkkkkkkkkkkkkkkkk",
		"..............k3VVVVVVVV",
		".............k323sssssss",
		".............k32Yss333ss",
		".............k323sssssss",
		".............k32Ysseeess",
		".............k323ssWUess",
		".............k32YssUUess",
		".............k323s00ssss",
		".............k32YssssssS",
		".............k3YSsssssss",
		"..............kz3Ssssssz",
		"................kzSSssss",
		"..................kzzSSS",
		"....................zSSS",
		"........TpiiiiEcCCCEipSS",
		"........TpiiiIEcCCCEiipS",
		"........TiiiiIEcCCCEiiip",
		"........TiiiITECCCDEiiiI",
		"........TiiIITECCCDEiiiI",
		"........TiiIITECCDDEiiII",
		"........TIiIITEDCDDEiIII",
		"........TIIIITEDDDDEIIII",
		"........TTTTTTEDDDDEIIII",
		"........zssSXRrrRRRRRRRR",
		"........zSSzXRRRRRRRRRRR",
		"............TiiiIiiiIiii",
		"...........TiiiIiiiIiiii",
		"..........TpiiiIiiiIiiii",
		"..........TiiiiIiiiIiiiI",
		"..........TIiiiIIiiIIiiI",
		"..........TTTTTTTTTTTTTT",
		".................TiiIT..",
		".................TiIIT..",
		".................TiiIT..",
		".................TIIIT..",
		".................kqVVk..",
		"................kqVVVk..",
		"................kppppk..",
		"................kkkkkk..",
		"..........______________",
		"........................",
	],
}

## Halves drawn with light from the left (_lit) instead of plain mirroring.
const LIT := ["hd_swd_down", "md_gat", "md_down_body", "md_up_body", "kn_down", "dok_down", "gob_down", "dok2_down"]
const EDGES := "._kTEzX"
const SHADE := {
	"p": "i", "i": "I", "I": "T", "w": "s", "s": "S", "S": "z", "c": "C", "C": "D", "D": "E",
	"v": "V", "K": "V", "r": "R", "R": "X", "1": "2", "2": "3", "q": "V", "P": "+", "+": "=", "l": "L", "L": "n", "<": ">", ">": "~",
	"%": "&", "&": "*",
}
const LIGHT := { "i": "p", "I": "i", "s": "w", "C": "c", "D": "C", "V": "K", "R": "r", "2": "1", "+": "P", "L": "l", ">": "<", "&": "%" }

const MD_SIZE := Vector2i(40, 44)
const MD_SIDE_POSES := {
	"idle0": ["stand", 0], "idle1": ["stand", 1],
	"walk0": ["stride", 0], "walk1": ["pass", -1], "walk2": ["stride", 0], "walk3": ["pass", -1],
}
const SWORDSMAN_SIZE := Vector2i(32, 32)
const LEGS_AT := 24 # the row a character's legs start on
## How each pose lays its parts: [legs, flip the legs, body offset in y]. Front and back step with one leg part,
## mirrored for the other foot.
const POSES := {
	"idle0": ["stand", false, 0], "idle1": ["stand", false, 1],
	"walk0": ["step", false, 0], "walk1": ["stand", false, -1],
	"walk2": ["step", true, 0], "walk3": ["stand", false, -1],
}
const SIDE_LEGS := { "stand": "swd_side_legs_stand", "step": "swd_side_legs_stride", "lift": "swd_side_legs_lift" }
const SIDE_POSES := {
	"idle0": ["stand", 0], "idle1": ["stand", 1],
	"walk0": ["step", 0], "walk1": ["lift", -1], "walk2": ["step", 0], "walk3": ["lift", -1],
}


## Every composed frame: name -> { size, layers: [[part, x, y, flip]] }.
static func frames() -> Dictionary:
	var out := {}
	for pose in POSES:
		var p: Array = POSES[pose]
		var legs := "swd_legs_%s" % p[0]
		out["swordsman_down_%s" % pose] = { "size": SWORDSMAN_SIZE, "layers": [
			[legs, 0, LEGS_AT, p[1]], ["swd_down_top", 0, p[2], false], ["swd_hip_front", 23, 18 + p[2], false],
		] }
		out["swordsman_up_%s" % pose] = { "size": SWORDSMAN_SIZE, "layers": [
			[legs, 0, LEGS_AT, p[1]], ["swd_up_top", 0, p[2], false], ["swd_hip_front", 2, 18 + p[2], true],
		] }
	for pose in SIDE_POSES:
		var q: Array = SIDE_POSES[pose]
		out["swordsman_side_%s" % pose] = { "size": SWORDSMAN_SIZE, "layers": [
			[SIDE_LEGS[q[0]], 0, LEGS_AT, false], ["swd_side_top", 0, q[1], false], ["swd_hip_side", 13, 19 + q[1], false],
		] }
	for pose in POSES:
		var p: Array = POSES[pose]
		var legs := ["md_legs_%s" % p[0], 0, 38, p[1]]
		var y: int = p[2]
		out["md_swordsman_down_%s" % pose] = { "size": MD_SIZE, "layers": [
			legs, ["md_down_body", 0, 10 + y, false], ["md_gat", 0, y, false], ["swd_hip_front", 30, 30 + y, false],
			["hd_knot", 15, 31 + y, false], ["md_nose", 20, 18 + y, false], ["md_eye_r", 22, 15 + y, false],
		] }
		out["md_swordsman_up_%s" % pose] = { "size": MD_SIZE, "layers": [
			legs, ["md_up_body", 0, 10 + y, false], ["md_gat", 0, y, false], ["swd_hip_front", 3, 30 + y, true],
		] }
	for pose in MD_SIDE_POSES:
		var q: Array = MD_SIDE_POSES[pose]
		out["md_swordsman_side_%s" % pose] = { "size": MD_SIZE, "layers": [
			["md_side_legs_%s" % q[0], 0, 38, false], ["md_side_body", 0, 10 + q[1], false], ["md_gat", 0, q[1], false],
			["swd_hip_side", 20, 31 + q[1], false],
		] }
	out["dokkaebi_down"] = { "size": Vector2i(32, 32), "layers": [["dok_down", 0, 0, false], ["dok_club", 1, 14, false]] }
	out["dokkaebi2_down"] = { "size": Vector2i(34, 33), "layers": [["dok2_down", 4, 1, false], ["dok2_club", 2, 10, false]] }
	out["goblin_down"] = { "size": Vector2i(32, 32), "layers": [["gob_down", 0, 0, false], ["gob_dagger", 5, 19, false]] }
	out["knight_down"] = { "size": Vector2i(40, 44), "layers": [["kn_down", 0, 0, false], ["kn_sword", 34, 26, false]] }
	out["hd_swordsman_down"] = { "size": Vector2i(48, 52), "layers": [["hd_swd_down", 0, 0, false], ["hd_sword", 36, 29, false], ["hd_knot", 17, 34, false]] }
	return out


static func names() -> Array:
	var all: Array = SPRITES.keys() + HALVES.keys() + frames().keys()
	all.sort()
	return all


static func rows(sprite: String) -> Array:
	if SPRITES.has(sprite):
		return SPRITES[sprite]
	var full := []
	for row in HALVES[sprite]:
		var whole: String = row + _mirrored(row)
		full.append(_lit(whole) if LIT.has(sprite) else whole)
	return full


## Light from the left on a mirrored picture: a colour next to an edge on its left gets lighter, one with an edge
## one or two pixels to its right gets darker. An edge is empty space or an outline colour.
static func _lit(row: String) -> String:
	var out := row
	for x in row.length():
		var ch := row[x]
		var left_edge := x == 0 or EDGES.contains(row[x - 1])
		var right_edge := false
		for d in [1, 2]:
			if x + d >= row.length() or EDGES.contains(row[x + d]):
				right_edge = true
		if right_edge and SHADE.has(ch):
			out[x] = SHADE[ch]
		elif left_edge and LIGHT.has(ch):
			out[x] = LIGHT[ch]
	return out


static func image(sprite: String) -> Image:
	var all := frames()
	if all.has(sprite):
		return _compose(all[sprite])
	var grid := rows(sprite)
	var img := Image.create_empty(grid[0].length(), grid.size(), false, Image.FORMAT_RGBA8)
	for y in grid.size():
		var row: String = grid[y]
		for x in row.length():
			img.set_pixel(x, y, PALETTE[row[x]])
	return img


static func _compose(frame: Dictionary) -> Image:
	var size: Vector2i = frame.size
	var img := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	for layer in frame.layers:
		var part := image(layer[0])
		if layer[3]:
			part.flip_x()
		img.blend_rect(part, Rect2i(Vector2i.ZERO, part.get_size()), Vector2i(layer[1], layer[2]))
	return img


## Ragged rows, characters not in PALETTE, frames that name a missing part or spill off their canvas.
static func problems() -> Array:
	var out := []
	for sprite in SPRITES.keys() + HALVES.keys():
		var grid: Array = SPRITES[sprite] if SPRITES.has(sprite) else HALVES[sprite]
		var width: int = grid[0].length()
		for y in grid.size():
			var row: String = grid[y]
			if row.length() != width:
				out.append("%s row %d is %d wide, not %d" % [sprite, y, row.length(), width])
			for ch in row:
				if not PALETTE.has(ch):
					out.append("%s row %d has '%s', which is not in PALETTE" % [sprite, y, ch])
	var all := frames()
	for name in all:
		var size: Vector2i = all[name].size
		for layer in all[name].layers:
			if not (SPRITES.has(layer[0]) or HALVES.has(layer[0])):
				out.append("%s uses %s, which is not drawn" % [name, layer[0]])
				continue
			var grid := rows(layer[0])
			var end := Vector2i(layer[1] + grid[0].length(), layer[2] + grid.size())
			if layer[1] < 0 or layer[2] < -1 or end.x > size.x or end.y > size.y + 1:
				out.append("%s: %s at (%d, %d) spills off the %dx%d canvas" % [name, layer[0], layer[1], layer[2], size.x, size.y])
	return out


static func _mirrored(row: String) -> String:
	var out := ""
	for i in range(row.length() - 1, -1, -1):
		out += row[i]
	return out
