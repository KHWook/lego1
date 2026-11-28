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
	":": Color(1, 0.98, 0.92, 0.72), ";": Color(1, 0.98, 0.92, 0.36), # slash trails, see-through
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
	# Combat parts for the 40x44 swordsman (art A1). Held hwando at each angle; the grip sits under the hand.
	"sw_down_short": [
		"..k..",
		".kYk.",
		".knk.",
		"kYYYk",
		".kak.",
		".kak.",
		".kak.",
		".kak.",
		".kak.",
		".kak.",
		"..k..",
	],
	"sw_side": [
		"....k...........",
		".kkkYkkkkkkkkkk.",
		"kYnnYaaaaaaaaaak",
		".kkkYkkkkkkkkkk.",
		"....k...........",
	],
	"sw_diag_up": [
		"...........k.",
		"..........kak",
		".........kak.",
		"........kak..",
		".......kak...",
		"......kak....",
		".....kak.....",
		"..k.kak......",
		".kYkak.......",
		"..kYk........",
		".knkYk.......",
		"kYk.k........",
		".k...........",
	],
	"sw_diag_down": [
		".k...........",
		"kYk.k........",
		".knkYk.......",
		"..kYk........",
		".kYkak.......",
		"..k.kak......",
		".....kak.....",
		"......kak....",
		".......kak...",
		"........kak..",
		".........kak.",
		"..........kak",
		"...........k.",
	],
	# Arms for the armless bodies, drawn left side and flipped for the right. Big hanbok sleeves hang under the forearm.
	"md_arm_raise": [
		"..zz.........",
		".zssz........",
		"zsSSsz.......",
		".zsSz........",
		".TppiT.......",
		".TpiiiT......",
		".TpiiiiT.....",
		".TpiiiiiT....",
		".TiiiiiiiT...",
		"..TiiiiiiIT..",
		"..TIiiiiiIIT.",
		"...TIIiiiIIIT",
		"....TIIiIIIIT",
		".....TTIIIIIT",
		".......TTTTT.",
	],
	"md_arm_center": [
		".TTT........",
		"TiiiTT......",
		"TpiiiiT.....",
		"TpiiiiiT....",
		"TpiiiiiiT...",
		"TiiiiiiiIT..",
		"TIiiiiiiIIT.",
		".TIiiiiiIpT.",
		".TIIiiiIppT.",
		"..TIIIIIssz.",
		"...TTzsSSsz.",
		"......zssz..",
		".......zz...",
	],
	"md_arm_across": [
		".TTTT...............",
		"TiiiiTTT............",
		"TpiiiiiiTTTT........",
		"TpiiiiiiiiiiTTTTzz..",
		"TIiiiiiiiiiiiiipSsz.",
		".TIIiiiiiiiiiiipsSsz",
		"..TIIIiiiiiiiIIIzsz.",
		"...TTIIIIiiiIIIT.z..",
		".....TTIIIIIIIT.....",
		".......TTTTTTT......",
	],
	"md_arm_out": [
		"...........TTT.",
		"......TTTTTiiiT",
		".zzTTTiiiiiiipT",
		"zsspiiiiiiiiipT",
		"zsSpiiiiiiiiiIT",
		".zszIiiiiiiiIT.",
		"..zTIIiiiiiIT..",
		"....TIIIIIIT...",
		".....TTTTTT....",
	],
	# The near arm seen from the side, facing right.
	"md_side_arm_raise": [
		".zz........",
		"zssz.......",
		"zsSsz......",
		".zpiTT.....",
		".TpiiiT....",
		".TpiiiiT...",
		".TiiiiiiT..",
		"..TiiiiiIT.",
		"..TIiiiiIIT",
		"...TIiiiIIT",
		"....TIIIIIT",
		".....TIIIT.",
		"......TTT..",
	],
	"md_side_arm_high": [
		".............zz..",
		"...........Tzssz.",
		"....TTTTTTTppsSsz",
		".TTTiiiiiiiipssz.",
		"Tiiiiiiiiiiipzz..",
		"TpiiiiiiiiITT....",
		"TIiiiiiiIIT......",
		".TIIiiIIIT.......",
		"..TIIIITT........",
		"...TTTT..........",
	],
	"md_side_arm_fwd": [
		".TTT...............",
		"TiiiTTTTTTTTTTTT...",
		"Tpiiiiiiiiiiiiipzz.",
		"Tpiiiiiiiiiiiiipssz",
		"TIiiiiiiiiiiiiIpsSz",
		".TIIiiiiiiiiIIIzsz.",
		"..TIIIiiiiIIITT.z..",
		"...TTIIIIIITT......",
		".....TTTTTT........",
	],
	"md_side_arm_low": [
		".TTT............",
		"TiiiTT..........",
		"TpiiiiTT........",
		"TpiiiiiiTT......",
		"TpiiiiiiiiT.....",
		"TIiiiiiiiiIT....",
		".TIiiiiiiiIIT...",
		".TIIiiiiiiiipT..",
		"..TIIIiiiiippz..",
		"...TTIIIIIIpssz.",
		".....TTTTTzsSsz.",
		"...........zsz..",
		"............z...",
	],
	"md_side_arm_back": [
		"............TTT.",
		"...TT......TiiiT",
		".zzppTTTTTTTiipT",
		"zsspiiiiiiiiiipT",
		"zSspiiiiiiiiiiIT",
		".zszIiiiiiiiIIT.",
		"..z.TIIIiiIIIT..",
		".....TTIIIITT...",
		".......TTTT.....",
	],
	# Faces laid over the eyes: squeezed shut when hit, closed when falling.
	"md_eyes_hurt": [
		"eesssssssee.",
		"sseessssee..",
		"eesssssssee.",
	],
	"md_eyes_shut": [
		"ssssssssssss",
		"seeessssseee",
		"ssssssssssss",
	],
	"md_side_eyes_hurt": [
		"ees",
		"sse",
		"ees",
	],
	# Legs for a crouch (feet spread outside the hem) and for the side-view lunge.
	"md_legs_crouch": [
		"........................................",
		"........................................",
		"........................................",
		".......kqVk....................kVqk.....",
		".......kkkk....................kkkk.....",
		".........______________________.........",
	],
	"md_side_legs_lunge": [
		"..........TiIT.........TiiT.............",
		".........TiIT...........TiiT............",
		"........kqVk.............kqVk...........",
		".......kqVVk.............kqVVk..........",
		".......kkkkk.............kkkkk..........",
		"......________________________..........",
	],
	"md_side_legs_crouch": [
		"........................................",
		"........................................",
		"........................................",
		"...........kqVVk.........kqVVk..........",
		"...........kkkkk.........kkkkkk.........",
		".........____________________...........",
	],
	# The resting sleeves cut from the lit md_down_body, so a posed frame keeps one arm as it was.
	"md_arm_rest_l": [
		"......TTTT",
		"....TTpiII",
		"..TpiiiIT.",
		".TpiiiiTT.",
		".TpiiiiTT.",
		"TpiiiiTTT.",
		"TpiiiITTT.",
		"TiiiiITTT.",
		".TTiITTTT.",
		"....zSzz..",
		"....zzz...",
	],
	"md_arm_rest_r": [
		"TTTT......",
		"piIiTT....",
		".iiiiIiT..",
		".iIiiiIiT.",
		".iIiiiIIT.",
		".TiIiiiIIT",
		".TiIIiiIIT",
		".TiIIiiITT",
		".TTiITTTT.",
		"..zzSz....",
		"...zzz....",
	],
	# The side body without the near arm: the vest shows where the sleeve used to hang.
	"md_side_torso": [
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
		"..............EcCCCCCCEpY...............",
		".............EcCCCCCCCCCpE..............",
		"............EcCCCCCCCCCCYE..............",
		"............EcCCCCCCCCCDCE..............",
		"............EcCCCCCCCCCDnE..............",
		"............EcCCCCCCCCCDYE..............",
		".............EcCCCCCCCCDDE..............",
		"..............EcCCCCCCCDDE..............",
		"..............EcCCCCCCDDDE..............",
		"..............XRrRRRRRRRRX..............",
		".............XRRRRRRRRRRRX..............",
		".............TiIiiIiiIiiIT..............",
		"............TiiIiiIiiIiiIT..............",
		"............TiiIiiIiiIiiIiT.............",
		"...........TiIiiIiiIiiIiiIT.............",
		"...........TIiIIiIIiIIiIIiT.............",
		"...........TTTTTTTTTTTTTTTT.............",
	],
	# A ground shadow for the roll balls, and the swordsman flat on his back with the gat knocked off.
	"md_shadow": [
		"..________________..",
		".__________________.",
	],
	"md_fallen": [
		".....kkk................................",
		"..kkkVVVkkk.............................",
		".kuuuVVVuuuk............................",
		"kuuuuuuuuuuuk...........................",
		".kkkkkkkkkkk........TTTT................",
		"......k3333z..TTTTTTiiiiTXTTTTTTTT......",
		".....k333ssszTpiiiiCCCCCRRiiiiiiiiTT.kk.",
		"....k3333seszpiiiiCCCCCCRRiiiiiiiiiiTVVk",
		"....k3333sssziiiiiCCYCCCRRiiiiiiiiiiVVVk",
		"....k3333sesziiiiiCCCCCCRRiiiiiiiiiiVVVk",
		".....k333ssszTIiiiCCCCCRRIiiiiiiiiIIVVk.",
		"......k3333z..TTIIIIsSzXTIIIIIIIIIITkk..",
		".......kkkk.....TTTzssz..TTTTTTTTTT.....",
		"....................zz..................",
	],
	# Slash trails, white so the code can tint them by spirit. 0 the sweep starting, 1 the full half circle, 2 the fading tail.
	"fx_slash_down0": [
		".:;;................................................",
		".::;................................................",
		".::;;...............................................",
		"..:;;...............................................",
		"..::;;..............................................",
		"...::;;.............................................",
		"...:::;;;...........................................",
		"....::p:::..........................................",
		".....ppp:::::.......................................",
		".......ppp::::::....................................",
		"........pppp::::pppppppp............................",
		"..........pppppWWppppppp............................",
		"............pppWWWWWWWWW............................",
		"...............WWWWWWWWW............................",
		"....................WWWW............................",
		"....................................................",
	],
	"fx_slash_down1": [
		".:;;.......................................ppppWWWW.",
		".:;;.......................................ppppWWWW.",
		".::;.......................................pppWWWWW.",
		"..:;;......................................pppWWWW..",
		"..::;.....................................ppppWWWW..",
		"...:;;...................................ppppWWWW...",
		"...::;;..................................pppWWWWW...",
		"....::;;;..............................ppppWWWWW....",
		".....:::;;............................ppppWWWWW.....",
		".......::;;;........................:::pWWWWW.......",
		"........:::;;;;...................::::::WWWW........",
		"..........::::;;;;:..........::::::::ppppp..........",
		"............:::::;::::::::::::::::pppppp............",
		"...............::pppppp:::::ppppppppp...............",
		"....................pppppppppppp....................",
		"....................................................",
	],
	"fx_slash_down2": [
		"................................................;::.",
		"................................................;::.",
		"................................................;::.",
		"...............................................;;:..",
		"...............................................;::..",
		"..............................................;;:...",
		".............................................;;::...",
		"............................................;;::....",
		"...........................................;;::.....",
		".........................................;;::.......",
		".......................................;;;::........",
		".....................................;;;::..........",
		"..............:;;;;..............;;;;:::............",
		"...............::::;;;;;;;;;;;;;;::::...............",
		"....................::::::::::::....................",
		"....................................................",
	],
	"fx_slash_up0": [
		"....................................................",
		"........................WWWWWWWW....................",
		"........................WWWWWWWWWWWpp...............",
		"........................WWWpWWWWWWpppppp............",
		"........................pppppppppp:::ppppp..........",
		"........................ppp....pp:::::::pppp........",
		".....................................:::::ppp.......",
		"........................................::::p::.....",
		"..........................................:;;:::....",
		"............................................;;:::...",
		".............................................;;::...",
		"..............................................;;::..",
		"...............................................;;:..",
		"...............................................;;::.",
		"................................................;::.",
		"................................................;;:.",
	],
	"fx_slash_up1": [
		"....................................................",
		"....................pppppppppppp....................",
		"...............ppppppppp:::::pppppp::...............",
		"............pppppp::::::::::::::::;:::::............",
		"..........ppppp::::::::..........:;;;;::::..........",
		"........WWWW::::::...................;;;;:::........",
		".......WWWWWp:::........................;;;::.......",
		".....WWWWWpppp............................;;:::.....",
		"....WWWWWpppp..............................;;;::....",
		"...WWWWWppp..................................;;::...",
		"...WWWWpppp...................................;;:...",
		"..WWWWpppp.....................................;::..",
		"..WWWWppp......................................;;:..",
		".WWWWWppp.......................................;::.",
		".WWWWpppp.......................................;;:.",
		".WWWWpppp.......................................;;:.",
	],
	"fx_slash_up2": [
		"....................................................",
		"....................................................",
		"....................................................",
		"............::......................................",
		"..........::;;;.....................................",
		"........::;;;.......................................",
		".......::;;.........................................",
		".....::;;...........................................",
		"....::;;............................................",
		"...::;;.............................................",
		"...:;;..............................................",
		"..::;...............................................",
		"..:;;...............................................",
		".::;................................................",
		".::;................................................",
		".::;................................................",
	],
	"fx_slash_side0": [
		"........................",
		"::::::..................",
		";;;;;;::::..............",
		".....;;;;::::...........",
		"........;;;::pp.........",
		"..........;;:ppp........",
		"............:::ppp......",
		".............:::ppp.....",
		"..............:::ppp....",
		"...............:::ppp...",
		"...............::::pp...",
		"................:pWWWW..",
		"................pppWWW..",
		"................pppWWWW.",
		"................pppWWWW.",
		"................pppWWWW.",
		"................pppWWWW.",
		"........................",
		"........................",
		"........................",
		"........................",
		"........................",
		"........................",
		"........................",
		"........................",
		"........................",
		"........................",
		"........................",
		"........................",
		"........................",
		"........................",
		"........................",
	],
	"fx_slash_side1": [
		"........................",
		"::::::..................",
		";;;;;;::::..............",
		"......;;;;:::...........",
		".........;;;:::.........",
		"...........;;;::........",
		".............;;:::......",
		"..............;;;::.....",
		"...............;;;::....",
		"................;;:::...",
		".................;;::...",
		".................:::pp..",
		"..................::pp..",
		"..................:::pp.",
		"..................:::pp.",
		"..................:::pp.",
		"..................:::pp.",
		"..................:::pp.",
		".................:::ppp.",
		".................:::pp..",
		"................:::ppp..",
		"...............::::pp...",
		"..............::::ppp...",
		"............pp:::ppp....",
		"..........pppppWppp.....",
		"........pppppWWWWW......",
		"pppppppppppWWWWW........",
		"ppppppppWWWWWWW.........",
		"WWWWWWWWWWWWW...........",
		"WWWWWWWWWW..............",
		"WWWWWW..................",
		"........................",
	],
	"fx_slash_side2": [
		"........................",
		"........................",
		"........................",
		"........................",
		"........................",
		"........................",
		"........................",
		"........................",
		"........................",
		"..................;::...",
		"..................;;:...",
		"...................;::..",
		"....................;:..",
		"....................;::.",
		"....................;::.",
		"....................;;:.",
		"....................;;:.",
		"....................;::.",
		"....................;::.",
		"....................;:..",
		"...................;::..",
		"..................;;:...",
		"..................;::...",
		".................;::....",
		"...............;;::.....",
		"..............;;::......",
		"............;;::........",
		"..........;;;::.........",
		".......;;;:::...........",
		";;;;;;::::..............",
		"::::::..................",
		"........................",
	],
	# Speed lines left behind a dash.
	"fx_dash_side": [
		"................",
		"....;;;;;;;:::::",
		"................",
		"..........;;;:::",
		"................",
		"................",
		";;;;;;;;:::::ppp",
		"................",
		".......;;;;:::::",
		"................",
		"................",
		"...;;;;;;;::::pp",
		"................",
		".........;;;;:::",
	],
	"fx_dash_vert": [
		"....;..........",
		"....;.....;....",
		"....;.....;....",
		".;..;.....;....",
		".;..;.....;..;.",
		".;..:..;..;..;.",
		".:..:..;..:..;.",
		".:..:..;..:..;.",
		".p..:..;..:..:.",
		"....p..:..p..:.",
		"....p..:..p..:.",
		"....p..:.....p.",
		".......p.....p.",
		".......p.......",
	],
	# Roll balls: the robe curled up, the vest on the back, and a gat brim wider than the ball, so it still reads as him.
	"md_side_roll0": [
		"..........................",
		"..........................",
		"...........EEEE...........",
		"........EEEccccEEE........",
		".......EccccccccccE....k..",
		"......EccccccccccCCE..kuk.",
		".....EcccccccccCCCCRTkuuk.",
		"....EcccccccccCCCRRiI3Vk..",
		"....EccccccccCCRRiiI3Vk...",
		"....EcccccccCRRiiiII3Vk...",
		"....EccccccRRiiiiII3Vk....",
		"....EccccRRiiiiiII33Vk....",
		"....EccRRRiiiiiIII3VvVk...",
		"....XRRRiiiiiiIII3VvvVVk..",
		"....XRiiiiiiiIIII3VvVVk...",
		".....TiiiiiIIIII3VvVVVk...",
		"......TiiiIIIII33VvVVk....",
		".......TiIIIIII3VITVVk....",
		"........TTTIII33VT.kk.....",
		"...........TTT3Vk.........",
		".............kVVk.........",
		"..............kk..........",
	],
	"md_side_roll1": [
		"..........................",
		"..........................",
		"...........XEEE...........",
		"........TTTRcccEEE........",
		".......TpppRccccccE.......",
		"......TppppRcccccCCE......",
		".....TppppppRccCCCCCE.....",
		"....TpppppppRcCCCCCCDE....",
		"....TpppppppRRCCCCCDDE....",
		"....TppppppiiRCCCCDDDE....",
		".kkkVpppppiiiRCCCDDDDE....",
		"kuuVVVpppiiiiiRCDDDDDE....",
		".kVV33ppiiiiiiRDDDDDDE....",
		"..kkVV33iiiiiiRRDDDDDE....",
		"....TpVV33iiiIIRDDDDDE....",
		".....TVvV333IIIRDDDDE.....",
		".....kVVvvV33IIIRDDE......",
		".....kVVVvvVV33IRDE.......",
		"......kVVVVvIVV3XE........",
		".......kkVVkTkVVVk........",
		".........kk...kkVuk.......",
		"................kk........",
	],
	"md_side_roll2": [
		"..........kk..............",
		".........kVVk.k...........",
		"........kkV3TkVk..........",
		".....kkkVV33pVVTTT........",
		"....kVVVVV3ppppppiT.......",
		"....kVVvV33pppppiiiT......",
		"...kVVVvV3pppppiiiiiT.....",
		"...kVVvV3ppppiiiiiiiIT....",
		"..kVVvvV3pppiiiiiiiIIT....",
		"...kVvV3pppiiiiiiiIIIT....",
		"....kV33ppiiiiiiiIRRRX....",
		"....kV3ppiiiRRRRRRRDDE....",
		"...kV3RRRRRRCCCDDDDDDE....",
		"...kV3ccCCCCCCDDDDDDDE....",
		"..kV3ccCCCCCCDDDDDDDDE....",
		".kuukECCCCCDDDDDDDDDE.....",
		".kuk..ECCCDDDDDDDDDE......",
		"..k....ECDDDDDDDDDE.......",
		"........EEEDDDDEEE........",
		"...........EEEE...........",
		"..........................",
		"..........................",
	],
	"md_roll_gat": [
		"..........................",
		"..........................",
		"...........EEEE...........",
		"........EEEccccEEE........",
		".......EccccccccccE.......",
		"......EccccccccccCCE......",
		".....EcccccccccCCCCCE.....",
		"....EcccccccccCCCCCCDE....",
		"....EccccccccCCCCCCDDE....",
		"....EcccccccCCCCCCDDDE....",
		"....XRRRRRRRRRRRRRRRRX....",
		"....TppppiiiiiiiIIIIIT....",
		"....TpppiiiiiiiIIIIIIT....",
		"....TppiiiiiiiIIIIIIIT....",
		"....TpiiiiiiiIIIIIIIIT....",
		"...kkTiiiiiIIIIIIIIITkkk..",
		"..kuuVV3333333333333VVuuk.",
		"...kkkkTiIvvvvvvIITkkkkk..",
		"........TTVVVVVVTT........",
		".........kVVVVVVk.........",
		"..........kkkkkk..........",
		"..........................",
	],
	"md_roll_back": [
		"..........................",
		"..........................",
		"...........EEEE...........",
		"........EEEccccEEE........",
		".......EccccccccccE.......",
		"......EccccccccccCCE......",
		".....EcccccccccCCCCCE.....",
		"....EcccccccccCCCCCCDE....",
		"....EccccccccCCCCCCDDE....",
		"....EcccccccCCCCCCDDDE....",
		"....XRRRRRRRRRRRRRRRRX....",
		"....TppppiiiiiiiIIIIIT....",
		"....TpppiiiiiiiIIIIIIT....",
		"....TppiiiiiiiIIIIIIIT....",
		"....TpiiiiiiiIIIIIIIIT....",
		".....TiiiiiIIIIIIIIIT.....",
		"......TiiiIIIIIIIIIT......",
		".......TiIVVIIIIVVT.......",
		"........TTVVIIITVVk.......",
		"..........kkTTT.kk........",
		"..........................",
		"..........................",
	],
	"md_roll_gat_up": [
		"..........................",
		"..........kkkkkk..........",
		".........kVVVVVVk.........",
		"........TTVVVVVVTT........",
		"...kkkkTppvvvvvvpiTkkkkk..",
		"..kuuV33333333333333Vuuuk.",
		"...kkTpppppppppiiiiiTkkk..",
		"....TppppppppiiiiiiiIT....",
		"....TpppppppiiiiiiiIIT....",
		"....TppppppiiiiiiiIIIT....",
		"....TpppppiiiiiiiIIIIT....",
		"....XRRRRRRRRRRRRRRRRX....",
		"....EccccCCCCCCDDDDDDE....",
		"....EcccCCCCCCDDDDDDDE....",
		"....EccCCCCCCDDDDDDDDE....",
		".....ECCCCCDDDDDDDDDE.....",
		"......ECCCDDDDDDDDDE......",
		".......ECDDDDDDDDDE.......",
		"........EEEDDDDEEE........",
		"...........EEEE...........",
		"..........................",
		"..........................",
	],
	# Dokkaebi arms, cut from the first sample so its pixels stay the same, and posed arms for the club swing.
	"dok_arm_l": [
		".k+=",
		"kP==",
		"kP==",
		"kP==",
		"k++k",
		"kkk.",
	],
	"dok_arm_r": [
		"=+k.",
		"P=+k",
		"==+k",
		"===k",
		"k++k",
		".kkk",
	],
	"dok_arm_l_up": [
		"..kk..",
		".kPPk.",
		"kP++=k",
		"kP+=k.",
		"kP+=k.",
		"kP+=k.",
		"kP==k.",
		".k+=k.",
		".k+=k.",
		"..kk..",
	],
	"dok_arm_l_fwd": [
		".kkk....",
		"kP+=k...",
		"kP+==k..",
		".kP+==k.",
		"..kP+=Pk",
		"...kP+Pk",
		"....kPPk",
		".....kk.",
	],
	# Dokkaebi legs, front and back; one leg part mirrored makes the other step.
	"dok_legs_stand": [
		"........kcDEk......kCDDk........",
		"........kP==k......k===k........",
		".......kP+==k......k=+==k.......",
		"......____________________......",
	],
	"dok_legs_step": [
		"........kcDEk......kCDDk........",
		"........kP==k......kkkkk........",
		".......kP+==k...................",
		"......____________________......",
	],
	# The dokkaebi from the side, facing right: mane swept back, one eye, the grin at the front. Arm and legs are parts.
	"dok_side": [
		"................................",
		"...................kk...........",
		"..................kiIk..........",
		"..................kITk..........",
		"........k...k....kpITk..........",
		".......kDk.kDk..kCiIIEk.........",
		"......kDDkCDDk.kCDDiiDEk........",
		".....kCDDDDDDDkCDDDDDDDDkk......",
		"....kCDDDDDDDDDDDDDDDDDDDDk.....",
		"...kCDDDDDDDDDDDDDDD+PPPPPPk....",
		"..kCDDDDDDDDDDDDDD+PPPPPPPPPk...",
		"..kCDDDDDDDDDDDDD+PPPPPkkkkkPk..",
		"..kCDDDDDDDDDDD+PPPPPPkWyeekPk..",
		"...kEDDDDDDDD++PPPPPPPkyeeekPPk.",
		"..kEDDDDDDD++PPPPPPPPPPkkkkPPPk.",
		"...kEDDDD++PPPPPPkkkkkkkkkkkkkk.",
		".....kE++PPPPPPPkk0ppXpppXppk...",
		"......k=+PPPPPPPkXXXXXXXXXXk....",
		".......k=+PPPPP+kkkkkkkkkkk.....",
		".......kkE==++++++++++++++k.....",
		".........kk=============kk......",
		"..........klLlLlLlLlLlnk........",
		"..........klLlLlLlLlLlnk........",
		"..........knLlLlLlLlLnnk........",
		"..........knLnLlLnLnLnnk........",
		"..........knLnLnLnLnLnnk........",
		"..........kcCCCCCCCCCDDk........",
		"..........kcCCCCCCDDDDDk........",
	],
	"dok_side_legs_stand": [
		"..............kCDk..............",
		"..............k+=k..............",
		"..............k+==kk............",
		".........______________.........",
	],
	"dok_side_legs_stride": [
		"............kCDk.kCDk...........",
		"...........k+=k...k+=k..........",
		"..........k+==k...k+==kk........",
		".........______________.........",
	],
	"dok_side_legs_pass": [
		"..............kCDk..............",
		"..............kkkkk.............",
		"................................",
		".........______________.........",
	],
	"dok_side_arm_up": [
		"..kk.",
		".kPPk",
		"kP+=k",
		"kP+=k",
		"kP+=k",
		"k+=k.",
		"k+=k.",
		".kk..",
	],
	"dok_side_arm_fwd": [
		".kk......",
		"kP+kkkk..",
		"k+P+=PPk.",
		".k++===Pk",
		"..kkk==k.",
		".....kk..",
	],
	# The club held out level, and pointing down after a smash.
	"dok_club_side": [
		".kkkkk.....",
		"klLlLnk....",
		"kLLLLLLkkkk",
		"kLnLnLLLLLk",
		"klLLLnLkkkk",
		".kkkkkk....",
	],
	"dok_club_down": [
		"..kLk.",
		"..kLk.",
		"..kLk.",
		"..kLk.",
		".kLnk.",
		".kLnk.",
		"klLLnk",
		"kLLnLk",
		"klLLnk",
		".klLLk",
		"..kkk.",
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
	# The swordsman without arms, front and back, so arm parts can pose over it. Rows match md_down_body/md_up_body.
	"md_down_torso": [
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
		"...............YpSSS",
		"...............EnpSS",
		"..............EcYpiS",
		"..............ECCnpi",
		"..............ECCYDp",
		"..............ECCCni",
		"...............ECCYi",
		"...............EDCDn",
		"...............EDDDi",
		"...............XRrRR",
		"...............XRRRR",
		"..............TiIiiI",
		".............TiiIiiI",
		"............TiiiIiiI",
		"...........TiIiiIiiI",
		"..........TIiIIiIIiI",
		"..........TTTTTTTTTT",
	],
	"md_up_torso": [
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
		"...............EcCpp",
		"...............EcCCC",
		"..............EcCCCC",
		"..............ECCCCC",
		"..............ECCCCD",
		"..............ECCCDC",
		"...............ECCDE",
		"...............EDCDE",
		"...............EDDDE",
		"...............XRRRR",
		"...............XRRRR",
		"..............TiIiiI",
		".............TiiIiiI",
		"............TiiiIiiI",
		"...........TiIiiIiiI",
		"..........TIiIIiIIiI",
		"..........TTTTTTTTTT",
	],
	# A dokkaebi (32x32 sample): one horn, a wild mane, a grin, a straw cape. Left half, lit from the left. Arms and legs are parts (dok_arm_*, dok_legs_*).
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
		".......klLlLlLlL",
		".......klLlLlLlL",
		".......knLlLlLlL",
		".......knLnLlLnL",
		".......knLnLnLnL",
		".......kCCCCCCCC",
		".......kCCCCCCDD",
	],
	# The dokkaebi from behind: the mane covers the head and ends in spikes over a teal nape.
	"dok_up": [
		"................",
		"...............k",
		"..............ki",
		"..............kI",
		".....k...k...kiI",
		"....kDk.kDk.kDiI",
		"....kDDkDDDkDDDi",
		"...kDDDDDDDDDDDD",
		"..kDDDDDDDDDDDDD",
		"..kDDDDDDDDDDDDD",
		"..kDDDDDDDDDDDDD",
		"..kDDDDDDDDDDDDD",
		"..kDDDDDDDDDDDDD",
		"..kDDDDDDDDDDDDD",
		"..kDDDDDDDDDDDDD",
		"..kDDDDEDDDDEDDD",
		"..kE+DEPDDDEPDDD",
		"...kE+P+DDEP+DEP",
		"....kE=+PEP++EP+",
		"......k=++++++++",
		".......kk=======",
		".......klLlLlLlL",
		".......klLlLlLlL",
		".......knLlLlLlL",
		".......knLnLlLnL",
		".......knLnLnLnL",
		".......kCCCCCCCC",
		".......kCCCCCCDD",
	],
}

## Halves drawn with light from the left (_lit) instead of plain mirroring.
const LIT := ["hd_swd_down", "md_gat", "md_down_body", "md_up_body", "kn_down", "dok_down", "gob_down", "dok2_down",
	"md_down_torso", "md_up_torso", "dok_up"]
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
	_swordsman_combat(out)
	_dokkaebi(out)
	out["dokkaebi2_down"] = { "size": Vector2i(34, 33), "layers": [["dok2_down", 4, 1, false], ["dok2_club", 2, 10, false]] }
	out["goblin_down"] = { "size": Vector2i(32, 32), "layers": [["gob_down", 0, 0, false], ["gob_dagger", 5, 19, false]] }
	out["knight_down"] = { "size": Vector2i(40, 44), "layers": [["kn_down", 0, 0, false], ["kn_sword", 34, 26, false]] }
	out["hd_swordsman_down"] = { "size": Vector2i(48, 52), "layers": [["hd_swd_down", 0, 0, false], ["hd_sword", 36, 29, false], ["hd_knot", 17, 34, false]] }
	return out


## Attack and dash frames are wider so the sword can leave the body: the 40x44 character sits at MD_ACT_AT, which
## keeps the same bottom centre as every other md frame.
const MD_ACT_SIZE := Vector2i(56, 48)
const MD_ACT_AT := Vector2i(8, 4)
const DOK_SIZE := Vector2i(32, 32)


## Layers given in 40x44 character coordinates, moved onto a bigger canvas.
static func _at(layers: Array, at: Vector2i) -> Array:
	return layers.map(func(l): return [l[0], l[1] + at.x, l[2] + at.y, l[3]])


## The swordsman without arms in each view, `y` lower when crouching. Arms and swords are laid on top.
static func _md_down(y: int, legs: Array) -> Array:
	return [legs, ["md_down_torso", 0, 10 + y, false], ["md_gat", 0, y, false], ["hd_knot", 15, 31 + y, false],
		["md_nose", 20, 18 + y, false]]


static func _md_up(y: int, legs: Array) -> Array:
	return [legs, ["md_up_torso", 0, 10 + y, false], ["md_gat", 0, y, false]]


static func _md_side(x: int, y: int, legs: Array) -> Array:
	return [legs, ["md_side_torso", x, 10 + y, false], ["md_gat", x, y, false]]


static func _swordsman_combat(out: Dictionary) -> void:
	var stand := ["md_legs_stand", 0, 38, false]
	var step := ["md_legs_step", 0, 38, false]
	var crouch := ["md_legs_crouch", 0, 38, false]
	var side_stand := ["md_side_legs_stand", 0, 38, false]
	var side_stride := ["md_side_legs_stride", 0, 38, false]
	var eye := ["md_eye_r", 22, 15, false]
	# Main attack (hwando, a half circle in front): 0 wind-up, 1 and 2 the cut, 3 recovery. The trail is fx_slash_*.
	var down := {
		"attack0": _md_down(1, stand) + [["md_eye_r", 22, 16, false], ["md_arm_rest_r", 25, 23, false],
			["sw_diag_up", -4, 4, true], ["md_arm_raise", 4, 12, false]],
		"attack1": _md_down(0, step) + [eye, ["md_arm_rest_r", 25, 22, false], ["sw_down_short", 15, 29, false],
			["md_arm_center", 9, 21, false]],
		"attack2": _md_down(0, step) + [eye, ["md_arm_rest_r", 25, 22, false], ["md_arm_across", 12, 21, false],
			["sw_side", 26, 24, false]],
		"attack3": _md_down(1, stand) + [["md_eye_r", 22, 16, false], ["md_arm_rest_r", 25, 23, false],
			["md_arm_across", 12, 22, false], ["sw_diag_down", 27, 25, false]],
		# Iai dash: 0 the hand on the hilt, 1 drawn and past, the blade trailing. The speed lines are fx_dash_*.
		"dash0": _md_down(2, step) + [["md_eye_r", 22, 17, false], ["md_arm_rest_r", 25, 24, false],
			["swd_hip_front", 30, 32, false], ["md_arm_across", 12, 23, false]],
		"dash1": _md_down(2, step) + [["md_eye_r", 22, 17, false], ["md_arm_rest_r", 25, 24, false],
			["sw_diag_down", -8, 25, true], ["md_arm_out", 1, 23, false]],
	}
	var up := {
		"attack0": _md_up(1, stand) + [["md_arm_rest_l", 5, 23, false], ["md_arm_out", 24, 22, true],
			["sw_diag_down", 35, 23, false]],
		"attack1": [["sw_diag_up", 23, 3, true]] + _md_up(0, step) + [["md_arm_rest_l", 5, 22, false],
			["md_arm_raise", 23, 11, true]],
		"attack2": [["sw_diag_up", 0, 16, true]] + _md_up(0, step) + [["md_arm_rest_l", 5, 22, false],
			["md_arm_across", 8, 21, true]],
		"attack3": _md_up(1, stand) + [["md_arm_rest_l", 5, 23, false], ["md_arm_across", 8, 22, true],
			["sw_diag_down", 0, 26, true]],
		"dash0": _md_up(2, step) + [["md_arm_rest_l", 5, 24, false], ["swd_hip_front", 3, 32, true],
			["md_arm_across", 8, 23, true]],
		"dash1": _md_up(2, step) + [["md_arm_rest_l", 5, 24, false], ["md_arm_out", 24, 23, true],
			["sw_diag_down", 35, 24, false]],
	}
	var side := {
		"attack0": [["sw_diag_up", 2, 4, true]] + _md_side(0, 1, side_stand) + [["md_side_arm_raise", 11, 13, false]],
		"attack1": _md_side(0, 0, side_stride) + [["sw_diag_up", 28, 8, false], ["md_side_arm_high", 16, 16, false]],
		"attack2": _md_side(0, 0, side_stride) + [["md_side_arm_fwd", 16, 21, false], ["sw_side", 31, 22, false]],
		"attack3": _md_side(0, 1, side_stand) + [["sw_diag_down", 26, 30, false], ["md_side_arm_low", 16, 22, false]],
		"dash0": _md_side(2, 2, ["md_side_legs_lunge", 0, 38, false]) + [["swd_hip_side", 22, 33, false],
			["md_side_arm_low", 18, 23, false]],
		"dash1": _md_side(2, 2, ["md_side_legs_lunge", 0, 38, false]) + [["md_side_arm_fwd", 18, 23, false],
			["sw_side", 32, 24, false]],
	}
	for view in ["down", "up", "side"]:
		var poses: Dictionary = { "down": down, "up": up, "side": side }[view]
		for pose in poses:
			out["md_swordsman_%s_%s" % [view, pose]] = { "size": MD_ACT_SIZE, "layers": _at(poses[pose], MD_ACT_AT) }
	# Dodge roll: a tumbling ball, then a crouch to stand up from.
	var shadow := ["md_shadow", 10, 42, false]
	var balls := {
		"down": ["md_roll_gat", "md_roll_back", "md_roll_gat"],
		"up": ["md_roll_back", "md_roll_gat_up", "md_roll_back"],
		"side": ["md_side_roll0", "md_side_roll1", "md_side_roll2"],
	}
	for view in balls:
		for i in 3:
			out["md_swordsman_%s_roll%d" % [view, i]] = { "size": MD_SIZE, "layers": [
				shadow, [balls[view][i], 7, 20 + (1 if i == 2 else 0), false]] }
	out["md_swordsman_down_roll3"] = { "size": MD_SIZE, "layers": [crouch, ["md_down_body", 0, 14, false],
		["md_gat", 0, 4, false], ["hd_knot", 15, 35, false], ["md_nose", 20, 22, false], ["md_eye_r", 22, 19, false]] }
	out["md_swordsman_up_roll3"] = { "size": MD_SIZE, "layers": [crouch, ["md_up_body", 0, 14, false], ["md_gat", 0, 4, false]] }
	out["md_swordsman_side_roll3"] = { "size": MD_SIZE, "layers": [["md_side_legs_crouch", 0, 38, false],
		["md_side_body", 0, 14, false], ["md_gat", 0, 4, false]] }
	# Hit: thrown up a pixel, arms flung out, eyes squeezed shut.
	var flung := [["md_arm_out", 1, 20, false], ["md_arm_out", 24, 20, true]]
	out["md_swordsman_down_hit"] = { "size": MD_SIZE, "layers": _md_down(-1, stand) + flung + [["md_eyes_hurt", 14, 13, false]] }
	out["md_swordsman_up_hit"] = { "size": MD_SIZE, "layers": _md_up(-1, stand) + flung }
	out["md_swordsman_side_hit"] = { "size": MD_SIZE, "layers": _md_side(0, -1, side_stand) + [
		["md_side_arm_back", 4, 20, false], ["md_side_eyes_hurt", 23, 13, false]] }
	# Fall: down on the knees, then flat on the back with the gat knocked off.
	out["md_swordsman_down_fall0"] = { "size": MD_SIZE, "layers": [crouch, ["md_down_body", 0, 14, false],
		["md_gat", 0, 5, false], ["hd_knot", 15, 35, false], ["md_eyes_shut", 14, 18, false], ["md_nose", 20, 22, false]] }
	out["md_swordsman_down_fall1"] = { "size": MD_SIZE, "layers": [["md_fallen", 0, 30, false]] }


static func _dokkaebi(out: Dictionary) -> void:
	var legs := ["dok_legs_stand", 0, 28, false]
	# Front and back walk on one leg part, mirrored for the other foot; the body squats a pixel as the feet pass.
	var walk := {
		"idle0": ["dok_legs_stand", false, 0], "idle1": ["dok_legs_stand", false, 1],
		"walk0": ["dok_legs_step", false, 0], "walk1": ["dok_legs_stand", false, 1],
		"walk2": ["dok_legs_step", true, 0], "walk3": ["dok_legs_stand", false, 1],
	}
	var side_walk := {
		"idle0": ["dok_side_legs_stand", 0], "idle1": ["dok_side_legs_stand", 1],
		"walk0": ["dok_side_legs_stride", 0], "walk1": ["dok_side_legs_pass", 1],
		"walk2": ["dok_side_legs_stride", 0], "walk3": ["dok_side_legs_pass", 1],
	}
	out["dokkaebi_down"] = { "size": DOK_SIZE, "layers": [legs, ["dok_down", 0, 0, false], ["dok_arm_l", 3, 21, false],
		["dok_arm_r", 25, 21, false], ["dok_club", 1, 14, false]] }
	for pose in walk:
		var w: Array = walk[pose]
		var y: int = w[2]
		var feet := [w[0], 0, 28, w[1]]
		out["dokkaebi_down_%s" % pose] = { "size": DOK_SIZE, "layers": [feet, ["dok_down", 0, y, false],
			["dok_arm_l", 3, 21 + y, false], ["dok_arm_r", 25, 21 + y, false], ["dok_club", 1, 14 + y, false]] }
		out["dokkaebi_up_%s" % pose] = { "size": DOK_SIZE, "layers": [feet, ["dok_up", 0, y, false],
			["dok_arm_l", 3, 21 + y, false], ["dok_arm_r", 25, 21 + y, false], ["dok_club", 25, 14 + y, true]] }
	for pose in side_walk:
		var s: Array = side_walk[pose]
		var y: int = s[1]
		out["dokkaebi_side_%s" % pose] = { "size": DOK_SIZE, "layers": [[s[0], 0, 28, false], ["dok_side", 0, y, false],
			["dok_club", 19, 16 + y, false], ["dok_side_arm_fwd", 13, 20 + y, false]] }
	# Club swing: 0 raised (the warning), 1 the smash, 2 back to rest.
	var body := [legs, ["dok_down", 0, 0, false], ["dok_arm_r", 25, 21, false]]
	out["dokkaebi_down_attack0"] = { "size": DOK_SIZE, "layers": [legs, ["dok_down", 0, 1, false], ["dok_arm_r", 25, 22, false],
		["dok_club", 1, 3, false], ["dok_arm_l_up", 2, 12, false]] }
	out["dokkaebi_down_attack1"] = { "size": DOK_SIZE, "layers": body + [["dok_club_down", 6, 20, false], ["dok_arm_l_fwd", 3, 20, false]] }
	out["dokkaebi_down_attack2"] = { "size": DOK_SIZE, "layers": body + [["dok_arm_l", 3, 21, false], ["dok_club", 1, 16, false]] }
	var side_legs := ["dok_side_legs_stride", 0, 28, false]
	out["dokkaebi_side_attack0"] = { "size": DOK_SIZE, "layers": [["dok_side_legs_stand", 0, 28, false], ["dok_side", 0, 1, false],
		["dok_club", 11, 3, false], ["dok_side_arm_up", 12, 13, false]] }
	out["dokkaebi_side_attack1"] = { "size": DOK_SIZE, "layers": [side_legs, ["dok_side", 0, 0, false],
		["dok_club_side", 20, 21, false], ["dok_side_arm_fwd", 13, 20, false]] }
	out["dokkaebi_side_attack2"] = { "size": DOK_SIZE, "layers": [side_legs, ["dok_side", 0, 0, false],
		["dok_club_down", 20, 21, false], ["dok_side_arm_fwd", 13, 20, false]] }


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
