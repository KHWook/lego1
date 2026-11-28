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
	"!": Color("#a3ad74"), "#": Color("#7a8550"), "$": Color("#525a35"), # the archer's olive jacket
	"[": Color("#c3a8de"), "(": Color("#9a78b8"), ")": Color("#63497d"), "{": Color("#2f2340"), # the dosa's purple robe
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
	# The held hwando at each angle (the grip sits under the hand); short ones are foreshortened, pointing at or away from the camera.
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
	# Sword arms for the armless uppers, drawn on the left and mirrored for the back views. Big hanbok sleeves hang under the forearm.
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
	# The resting sleeves, as the first front drawing had them.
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
	# The upper body from the side without the near arm: the vest shows where the sleeve hangs.
	"md_side_upper": [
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
	],
	# The near sleeve from the side, hanging at rest.
	"md_side_arm_rest": [
		".....TTTTTTT...",
		"...TpiiiiiiiT..",
		"...TpiiiiiiIT..",
		"...TiiiiiiIIT..",
		"..TiiiiiiiiIT..",
		".TiiiiiiiiIIT..",
		"TiiiiiiiiIIIT..",
		"TIiiiiiiIIIIT..",
		".TTTIIIIIIITT..",
		"..TTTTTTTTTzsSz",
		"...........zzzz",
	],
	# The sash tassel swung right, a beat behind the body; flipped for left.
	"md_knot_swing": [
		".RR..",
		"RrrR.",
		".RR..",
		"..RX.",
		"..RX.",
		"...X.",
	],
	"sw_up_short": [
		"..k..",
		".kak.",
		".kak.",
		".kak.",
		".kak.",
		"kYYYk",
		".knk.",
		".kYk.",
		"..k..",
	],
	# Faces laid over the eyes: squeezed shut when hit, closed when falling. Front, three quarters, side.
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
	"md_dr_eyes_hurt": [
		"eesssssee",
		"sseessees",
		"eesssssee",
	],
	"md_dr_eyes_shut": [
		"sssssssss",
		"seeessees",
		"sssssssss",
	],
	"md_side_eyes_hurt": [
		"ees",
		"sse",
		"ees",
	],
	"md_side_eyes_shut": [
		"sss",
		"eee",
		"sss",
	],
	# Flat on the ground, head left: on his back (fell facing the camera or sideways) and on his face (fell facing away).
	"md_fallen": [
		".......kkkk.........TTTT................",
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
	"md_fallen_face_down": [
		".......kkkk.........TTTT................",
		"......k3333k..TTTTTTiiiiTXTTTTTTTT......",
		".....k333333kTpiiiiCCCCCRRiiiiiiiiTT.kk.",
		"....k33333333piiiiCCCCCCRRiiiiiiiiiiTVVk",
		"....k33333333iiiiiCCCCCCRRiiiiiiiiiiVVVk",
		"....k33333333iiiiiCCDCCCRRiiiiiiiiiiVVVk",
		".....k333333kTIiiiCCCCCRRIiiiiiiiiIIVVk.",
		"......k3333k..TTIIIIsSzXTIIIIIIIIIITkk..",
		".......kkkk.....TTTzssz..TTTTTTTTTT.....",
		"....................zz..................",
	],
	# The gat knocked off, lying on the ground.
	"md_gat_ground": [
		".....kkk.....",
		"..kkkVVVkkk..",
		".kuuuVVVuuuk.",
		"kuuuuuuuuuuuk",
		".kkkkkkkkkkk.",
	],
	# The swordsman turned three quarters toward the camera, facing down-right: the face slides right, the back of the hair shows on the left, the vest opening moves with it.
	"md_dr_upper": [
		"...........kKVVVVVVVVVVVVVyk............",
		"..........k322221sssssssssssk...........",
		"..........k32222Ys3333ss333Yk...........",
		"..........k322223sssssssssssk...........",
		"..........k32222YseeeesseeeYk...........",
		"..........k322223ssWUessWUesk...........",
		"..........k32222YssUmessUmeYk...........",
		"..........k322223sSssssSssssk...........",
		"..........k32SYs00sssssSs0zk............",
		"...........kSnssssss99sszk..............",
		"...............YzzwssSSzzY..............",
		"................n.zSSzzz.n..............",
		"................YpSSSSSSiY..............",
		"...............EcnpSSSSinE..............",
		"..............EcCYpiSSipYE..............",
		"..............EcCCnpiipnDE..............",
		"..............EcCCYDppDYDE..............",
		"..............EcCCCniinCDE..............",
		"...............EcCCYiiYDE...............",
		"...............ECCCDnnDDE...............",
		"...............ECCDDiiDEE...............",
		"...............XrrRRRRRRX...............",
		"...............XrRRRRRRXX...............",
	],
	# Three quarters away, facing up-right: hair with a sliver of cheek and the gat string on the right.
	"md_ur_upper": [
		"...........kKVVVVVVVVVVVVVyVk...........",
		"..........k3222322222222223ssk..........",
		"..........k3222322322322323Ysk..........",
		"..........k3222322322322323ssk..........",
		"..........k3322322322322323Ysk..........",
		"..........k3323323322332333ssk..........",
		"..........k3333333333333333Ssk..........",
		"..........k33333333333333333Sk..........",
		"...........k3333333333333333zk..........",
		"............kkk33333333333zkk...........",
		"...............kkSSSSSSzzk..............",
		"..................zSSzzz................",
		"...............EcCCppppDCE..............",
		"...............EcCCCCCCDCE..............",
		"..............EcCCCCCCCDCE..............",
		"..............EcCCCCCCCDDE..............",
		"..............EcCCCDDCCDDE..............",
		"..............EcCCDCCDCDDE..............",
		"...............EcDEEECDDE...............",
		"...............ECDEEECDEE...............",
		"...............ECEEEECEEE...............",
		"...............XrRRRRRXXX...............",
		"...............XrRRRRRXXX...............",
	],
	# The pleated skirt on its own (front, back and diagonals share it), so the hem can sway late or flare: l/r is the way the hem swings, 2 further than 1.
	"md_skirt_rest": [
		"..............TpIiiIIiiTIT..............",
		".............TpiIiiIIiiIIIT.............",
		"............TpiiIiiIIiiIiIIT............",
		"...........TpIiiIiiIIiiIiiTIT...........",
		"..........TiiIIiIIiIIiIIiIIITT..........",
		"..........TTTTTTTTTTTTTTTTTTTT..........",
	],
	"md_skirt_flare": [
		"..............TpIiiIIiiTIT..............",
		".............TpiIiiIIiiIIIT.............",
		"............TpiiIiiIIiiIiIIT............",
		"..........TppIiiIiiIIIiiIiiTIT..........",
		".........TiiiIIiIIiIIIiIIiIIITT.........",
		"........TTTTTTTTTTTTTTTTTTTTTTTT........",
	],
	"md_skirt_l1": [
		"..............TpIiiIIiiTIT..............",
		".............TpiIiiIIiiIIIT.............",
		"............TpiiIiiIIiiIiIIT............",
		"...........TpIiiIiiIIiiIiiTIT...........",
		".........TiiIIiIIiIIiIIiIIITT...........",
		".........TTTTTTTTTTTTTTTTTTTT...........",
	],
	"md_skirt_l2": [
		"..............TpIiiIIiiTIT..............",
		".............TpiIiiIIiiIIIT.............",
		"...........TpiiIiiIIiiIiIIT.............",
		"..........TpIiiIiiIIiiIiiTIT............",
		"........TiiIIiIIiIIiIIiIIITT............",
		"........TTTTTTTTTTTTTTTTTTTT............",
	],
	"md_skirt_r1": [
		"..............TpIiiIIiiTIT..............",
		".............TpiIiiIIiiIIIT.............",
		"............TpiiIiiIIiiIiIIT............",
		"...........TpIiiIiiIIiiIiiTIT...........",
		"...........TiiIIiIIiIIiIIiIIITT.........",
		"...........TTTTTTTTTTTTTTTTTTTT.........",
	],
	"md_skirt_r2": [
		"..............TpIiiIIiiTIT..............",
		".............TpiIiiIIiiIIIT.............",
		".............TpiiIiiIIiiIiIIT...........",
		"............TpIiiIiiIIiiIiiTIT..........",
		"............TiiIIiIIiIIiIIiIIITT........",
		"............TTTTTTTTTTTTTTTTTTTT........",
	],
	# The skirt from the side, facing right: l trails behind, r swings ahead.
	"md_side_skirt_rest": [
		".............TiIiiIiiIiiIT..............",
		"............TiiIiiIiiIiiIT..............",
		"............TiiIiiIiiIiiIiT.............",
		"...........TiIiiIiiIiiIiiIT.............",
		"...........TIiIIiIIiIIiIIiT.............",
		"...........TTTTTTTTTTTTTTTT.............",
	],
	"md_side_skirt_flare": [
		".............TiIiiIiiIiiIT..............",
		"............TiiIiiIiiIiiIT..............",
		"............TiiIiiIiiIiiIiT.............",
		"..........TiiIiiIiiIIiiIiiIT............",
		"..........TIIiIIiIIiiIIiIIiT............",
		".........TTTTTTTTTTTTTTTTTTTT...........",
	],
	"md_side_skirt_l1": [
		".............TiIiiIiiIiiIT..............",
		"............TiiIiiIiiIiiIT..............",
		"............TiiIiiIiiIiiIiT.............",
		"...........TiIiiIiiIiiIiiIT.............",
		"..........TIiIIiIIiIIiIIiT..............",
		"..........TTTTTTTTTTTTTTTT..............",
	],
	"md_side_skirt_l2": [
		".............TiIiiIiiIiiIT..............",
		"............TiiIiiIiiIiiIT..............",
		"...........TiiIiiIiiIiiIiT..............",
		"..........TiIiiIiiIiiIiiIT..............",
		".........TIiIIiIIiIIiIIiT...............",
		".........TTTTTTTTTTTTTTTT...............",
	],
	"md_side_skirt_r1": [
		".............TiIiiIiiIiiIT..............",
		"............TiiIiiIiiIiiIT..............",
		"............TiiIiiIiiIiiIiT.............",
		"...........TiIiiIiiIiiIiiIT.............",
		"............TIiIIiIIiIIiIIiT............",
		"............TTTTTTTTTTTTTTTT............",
	],
	# Slash trails, facing right, white and see-through so the code can tint them by spirit and turn them to any angle about the arc centre (0, 16): 0 starting, 1 the full half circle, 2 fading, 3 a last wisp.
	"fx_slash0": [
		"........................",
		"::::::..................",
		";;;;;;::::..............",
		".....;;;;::::...........",
		"........;;;:ppp.........",
		"..........;::ppp........",
		"...........::::ppp......",
		".............:::ppp.....",
		"..............:::ppp....",
		"..............::::ppp...",
		"...............:::WWW...",
		"................pppWWW..",
		"................pppWWW..",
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
		"........................",
	],
	"fx_slash1": [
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
		"..................::ppp.",
		"..................:::pp.",
		"..................:::pp.",
		"..................:::pp.",
		"..................::ppp.",
		".................:::ppp.",
		".................:::pp..",
		"................:::ppp..",
		"...............:::ppp...",
		"..............::::ppp...",
		"............pp::pppp....",
		"..........pppppWppp.....",
		"........ppppppWWWW......",
		"ppppppppppppWWWW........",
		"pppppppppWWWWWW.........",
		"pppWWWWWWWWWW...........",
		"WWWWWWWWWW..............",
		"WWWWWW..................",
		"........................",
	],
	"fx_slash2": [
		"........................",
		"........................",
		"........................",
		"........................",
		"........................",
		"........................",
		"........................",
		"........................",
		"........................",
		"...................;;...",
		"...................;;...",
		"....................;;..",
		"....................;;..",
		".....................;;.",
		".....................;;.",
		".....................;;.",
		".....................;;.",
		"....................;;;.",
		"....................;;;.",
		"....................;;..",
		"...................;;:..",
		"..................;;:...",
		"..................;::...",
		".................;::....",
		"...............;;::.....",
		"..............;;::......",
		"............;;::........",
		".........;;;:::.........",
		"...;;;;;;::::...........",
		";;;;;:::::..............",
		"::::::..................",
		"........................",
	],
	"fx_slash3": [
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
		"................;.......",
		"..............;;........",
		"............;;;.........",
		".........;;:;...........",
		"..;;;;;;::..............",
		"::::::..................",
		"........................",
	],
	# Speed lines trailing a dash that goes right; turned like the trails.
	"fx_dash": [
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
	# Smears: the blade stretched along its path for the one fast frame of a cut. Front sweeps low left to right, side top to bottom, back high right to left.
	"sm_down": [
		"................................",
		"::;;............................",
		":::;;...................aaaaaa..",
		".::;;;..................aaaaaaa.",
		".:::;;;................aaaaaaaa.",
		"..:::;;;.............aaaaaaaaa..",
		"...:::;;;;;........aaaaaaaaaa...",
		"....::::;;;aaaaaaaaaaaaaaaaa....",
		"......::::AaaaaaaaaaAAAaaa......",
		"........::AAAAAAAAAAAAAA........",
		"...........AAAAAAAAAA...........",
		"................................",
	],
	"sm_side": [
		"..................",
		"....:.............",
		"....::::..........",
		"....;;::::........",
		"...;;;;;::::......",
		"......;;;::::.....",
		".......;;;;:::....",
		".........;;;:::...",
		".........;;;:::...",
		"..........;;;::A..",
		"...........aaAAA..",
		"...........aaaAAA.",
		"...........aaaAAA.",
		"...........aaaAAA.",
		"...........aaaAAA.",
		"..........aaaaAAA.",
		"..........aaaAAAA.",
		".........aaaaAAA..",
		"........aaaaAAAA..",
		".......aaaaaaaa...",
		"....aaaaaaaaaaa...",
		".....aaaaaaaaa....",
		".....aaaaaaaa.....",
		"......aaaaaa......",
		"......aaaa........",
		".......a..........",
		"..................",
		"..................",
	],
	"sm_up": [
		"................................",
		"...........AAAAAAAAAA...........",
		"........AAAAAAAAAAAAAA::........",
		"......aaaAAAaaaaaaaaaA::::......",
		"....aaaaaaaaaaaaaaaaa;;;::::....",
		"...aaaaaaaaaa........;;;;;:::...",
		"..aaaaaaaaa.............;;;:::..",
		".aaaaaaaa................;;;:::.",
		".aaaaaaa..................;;;::.",
		"..aaaaaa...................;;:::",
		"............................;;::",
		"................................",
	],
	# The club smeared through its swing: overhead to the ground in front.
	"dok_smear_side": [
		".................",
		"::::.............",
		":::::::..........",
		":::::::ll........",
		";;;;:::lll.......",
		";;;;;;lllll......",
		".;;;;;Llllll.....",
		"...;;LLLlllll....",
		".....LLLLlllll...",
		"......LLLLllll...",
		"......LLLLllLLL..",
		".......LLLlLLLL..",
		".......LlllLLLL..",
		".......llllLLLLL.",
		"........llllLLLL.",
		"........llllLLLL.",
		".......lllllLLLL.",
		".................",
	],
	"dok_smear_down": [
		"..;;..",
		".;::;.",
		".:ll:.",
		".:lL:.",
		":llLl:",
		":lLLl:",
		"llLLLl",
		"lLLnLl",
		"lLLLLl",
		"llLLLl",
		".lLLl.",
		".llLl.",
		"..ll..",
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
	# Dokkaebi legs, front and back, from row 27: the top row hides under the body unless it bobs up. One part mirrored makes the other step.
	"dok_legs_stand": [
		"........kcDEk......kCDDk........",
		"........kcDEk......kCDDk........",
		"........kP==k......k===k........",
		".......kP+==k......k=+==k.......",
		"......____________________......",
	],
	"dok_legs_step": [
		"........kcDEk......kCDDk........",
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
		"..............kCDk..............",
		"..............k+=k..............",
		"..............k+==kk............",
		".........______________.........",
	],
	"dok_side_legs_stride": [
		"............kCDk.kCDk...........",
		"............kCDk.kCDk...........",
		"...........k+=k...k+=k..........",
		"..........k+==k...k+==kk........",
		".........______________.........",
	],
	"dok_side_legs_pass": [
		"..............kCDk..............",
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
	# The club pointing down after a smash.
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
	# The archer three quarters toward the camera (facing down-right) and away (facing up-right).
	"ar_dr_upper": [
		"...................kkkk.................",
		"..................k1221k................",
		"..................k2332k................",
		"................kkVVVVVVkk..............",
		".............kkk3332222333kkk...........",
		"............k3322221221222233k..........",
		"...........k332222112211222233k.........",
		"...........k322222222222222223k.........",
		"...........kRrrrrrrrrrrrrrrrk...........",
		"..........k322221sssssssssssk...........",
		"..........k322222s3333ss3332k...........",
		"..........k322223sssssssssssk...........",
		"..........k322222seeeesseee.k...........",
		"..........k322223ssWUessWUesk...........",
		"..........k322222ssUmessUme.k...........",
		"..........k322223sSssssSssssk...........",
		"..........k32Sss00sssssSs0zk............",
		"...........kSsssssss99sszk..............",
		"................zzwssSSzzs..............",
		"..................zSSzzz................",
		"................kpSSSSSSpk..............",
		"...............k#pSSSSSSp#k.............",
		"..............kl#!pSSSSp!#lk............",
		"..............klL#!pSSp!#Llk............",
		"..............klL##!pp!##Llk............",
		"..............klL###!!###Llk............",
		"...............klL##!!##Llk.............",
		"...............klL######Llk.............",
		"...............kl########lk.............",
		"...............kLLLLLLLLLLk.............",
		"...............knnnYYYYnnnk.............",
	],
	"ar_ur_upper": [
		".................kkkk...................",
		"................k1221k..................",
		"................k2332k..................",
		"..............kkVVVVVVkk................",
		"...........kkk3332222333kkk.............",
		"..........k3322221221222233k............",
		".........k332222112211222233k...........",
		".........k322222222222222223k...........",
		"...........kRrrrrrrrrrrrrrrrk...........",
		"..........k3222322222222223ssk..........",
		"..........k32223223223223232sk..........",
		"..........k3222322322322323ssk..........",
		"..........k33223223223223232sk..........",
		"..........k3323323322332333ssk..........",
		"..........k3333333333333333Ssk..........",
		"..........k33333333333333333Sk..........",
		"...........k3333333333333333zk..........",
		"............kkk33333333333zkk...........",
		"...............kkSSSSSSzzk..............",
		"..................zSSzzz................",
		"..............k!######!k................",
		".............k!########!k...............",
		"............klL########Llk..............",
		"............klL########Llk..............",
		"............klL########Llk..............",
		"............klL########Llk..............",
		".............klL######Llk...............",
		".............klL######Llk...............",
		".............kl########lk...............",
		".............kLLLLLLLLLLk...............",
		".............knnnnnnnnnnk...............",
	],
	# The archer from the side, facing right.
	"ar_side_upper": [
		".................kk.....................",
		"................k12k....................",
		"................k23k....................",
		"..............kkVVVkk...................",
		"............kk33322222kk................",
		"...........k3332222222122k..............",
		"..........k332222222211222k.............",
		"..........k3222222222222222k............",
		"...........kRrrrrrrrrrrrrrrk............",
		"..........k322222222sssssssk............",
		"..........k322222222ss3333sk............",
		"..........k322222222sssssssk............",
		"..........k322222zSsssseeesk............",
		"..........k322222zSssssWUesk............",
		"..........k332222zSssssUmesk............",
		"..........k332222222s00sssSk............",
		"...........k333222SSsssssssk............",
		"............k333SSSSsssss9k.............",
		"..............kzSSSSssssk...............",
		"................zSSSS...................",
		"..............kll!##pSk.................",
		".............klLl!###pk.................",
		"............klLLl!####pk................",
		"............klLLl!#####k................",
		"............klLLl!####$k................",
		"............klLLl!####$k................",
		".............klLl!###$k.................",
		".............klLl!###$k.................",
		".............kl!####$$k.................",
		".............kLLLLLLLLk.................",
		".............knnnnnnYnk.................",
	],
	# The jacket hem below the belt, swaying late or flaring like the swordsman's skirt (l/r the way it swings).
	"ar_hem_rest": [
		".............k!#########$k..............",
		"............k!###########$k.............",
		"............kkkkkkkkkkkkkkk.............",
	],
	"ar_hem_flare": [
		".............k!#########$k..............",
		"...........k!!############$k............",
		"...........kkkkkkkkkkkkkkkkk............",
	],
	"ar_hem_l1": [
		".............k!#########$k..............",
		"...........k!###########$k..............",
		"...........kkkkkkkkkkkkkkk..............",
	],
	"ar_hem_l2": [
		"............k!#########$k...............",
		"...........k!###########$k..............",
		"..........kkkkkkkkkkkkkkk...............",
	],
	"ar_hem_r1": [
		".............k!#########$k..............",
		".............k!###########$k............",
		".............kkkkkkkkkkkkkkk............",
	],
	"ar_hem_r2": [
		"..............k!#########$k.............",
		".............k!###########$k............",
		"..............kkkkkkkkkkkkkkk...........",
	],
	"ar_side_hem_rest": [
		".............k!#######$k................",
		"............k!########$k................",
		"............kkkkkkkkkkkk................",
	],
	"ar_side_hem_flare": [
		".............k!#######$k................",
		"...........k!!#########$k...............",
		"...........kkkkkkkkkkkkkk...............",
	],
	"ar_side_hem_l1": [
		".............k!#######$k................",
		"...........k!########$k.................",
		"...........kkkkkkkkkkkk.................",
	],
	"ar_side_hem_l2": [
		"............k!#######$k.................",
		"...........k!########$k.................",
		"..........kkkkkkkkkkkk..................",
	],
	"ar_side_hem_r1": [
		".............k!#######$k................",
		".............k!########$k...............",
		".............kkkkkkkkkkkk...............",
	],
	# Archer legs from row 35: baggy trousers, white leg wraps tied below the knee, straw shoes.
	"ar_legs_stand": [
		".............kgGGGk..kGGGgk.............",
		".............kgGGGk..kGGGgk.............",
		".............kgGGGk..kGGGgk.............",
		".............kiIiIk..kIiIik.............",
		".............knnnnk..knnnnk.............",
		".............kiIiIk..kIiIik.............",
		"............kLLLLLk..kLLLLLk............",
		"............kkkkkkk..kkkkkkk............",
		"..........____________________..........",
	],
	"ar_legs_step": [
		".............kgGGGk..kGGGgk.............",
		".............kgGGGk..kGGGgk.............",
		".............kgGGGk..kGGGgk.............",
		".............kiIiIk..kIiIik.............",
		".............knnnnk..kIiIik.............",
		".............kiIiIk..kLLLLLk............",
		"............kLLLLLk..kkkkkkk............",
		"............kkkkkkk.....................",
		"..........____________________..........",
	],
	"ar_legs_crouch": [
		"...........kgGGGk....kGGGgk.............",
		"..........kgGGGk......kGGGgk............",
		".........kgGGGk........kGGGgk...........",
		".........kiIiIk........kIiIik...........",
		".........knnnnk........knnnnk...........",
		".........kiIiIk........kIiIik...........",
		"........kLLLLLk........kLLLLLk..........",
		"........kkkkkkk........kkkkkkk..........",
		".......________________________.........",
	],
	"ar_side_legs_stand": [
		".............kgGGGGk....................",
		".............kgGGGGk....................",
		".............kgGGGGk....................",
		"..............kiIIk.....................",
		"..............knnnk.....................",
		"..............kiIIk.....................",
		"..............kLLLLLk...................",
		"..............kkkkkkk...................",
		"...........______________...............",
	],
	"ar_side_legs_stride": [
		".............kgGGGGk....................",
		"............kgGGkgGGk...................",
		"...........kgGGk.kgGGk..................",
		"..........kiIIk...kiIIk.................",
		"..........knnnk...knnnk.................",
		".........kiIIk.....kiIIk................",
		"........kLLLLk.....kLLLLLk..............",
		"........kkkkkk.....kkkkkkk..............",
		".........________________...............",
	],
	"ar_side_legs_pass": [
		".............kgGGGGk....................",
		".............kgGGGGk....................",
		".............kgGGGGk....................",
		"..............kiIIk.....................",
		"..............knnnk.....................",
		"..............kLLLLLk...................",
		"..............kkkkkkk...................",
		"........................................",
		"............____________................",
	],
	"ar_side_legs_crouch": [
		"............kgGGGGGGk....................",
		"...........kgGGk.kgGGk...................",
		"...........kiIk...kiIIk..................",
		"...........knnk...knnnk..................",
		"...........kiIk...kiIIk..................",
		"..........kLLLLk..kLLLLLk................",
		"..........kkkkkk..kkkkkkk................",
		".........................................",
		".........________________................",
	],
	"ar_side_legs_lunge": [
		"............kgGGGGGGk...................",
		"..........kgGGk..kgGGk..................",
		"........kgGGk.....kgGGk.................",
		".......kiIIk.......kiIIk................",
		"......knnnk.........knnnk...............",
		".....kiIIk...........kiIIk..............",
		"....kLLLLk...........kLLLLLk............",
		"....kkkkkk...........kkkkkkk............",
		".....______________________.............",
	],
	# Archer arms: tight olive sleeves and leather wrist guards, far thinner than the other two.
	"ar_arm_rest": [
		"...kk.",
		"..k!#k",
		".k!##k",
		".k!#$k",
		"k!##$k",
		"k!#$k.",
		"klLLk.",
		"klLnk.",
		"zssk..",
		"zsSz..",
		".zz...",
	],
	"ar_arm_reach": [
		"..zz.....",
		".zssz....",
		"zsSsz....",
		".kLLk....",
		".klL#k...",
		"..k!##k..",
		"...k!##k.",
		"....k!##k",
		".....k!#k",
		"......kk.",
	],
	"ar_arm_draw": [
		"........zz.",
		".......zssz",
		"......ksSsz",
		".....kLLlk.",
		"...kk$#lk..",
		"..k$##$k...",
		".k!##$k....",
		"k!##$k.....",
		".k!###kk...",
		"..k!####k..",
		"...kk!###k.",
		".....kkkk..",
	],
	"ar_arm_bow": [
		"...kkk.",
		"..k##!k",
		".k$##!k",
		"kLLl#k.",
		"zsssk..",
		"zsSsz..",
		".zzz...",
	],
	"ar_arm_release": [
		"..........kk.",
		".....kkkkk!#k",
		".zzkk!!####$k",
		"zss!######$k.",
		"zsSLl###$$k..",
		".zskkkkkkk...",
		"..z..........",
	],
	"ar_arm_up": [
		"..zz..",
		".zssz.",
		"zsSsz.",
		".kLLk.",
		".klLk.",
		".k!#k.",
		".k!#$k",
		".k!#$k",
		".k!#$k",
		"k!##$k",
		"k!##k.",
		".kkk..",
	],
	"ar_side_arm_rest": [
		"..kk..",
		".k!#k.",
		"k!##$k",
		"k!##$k",
		"k!##$k",
		".k!#$k",
		".klLLk",
		".klLnk",
		"..kssz",
		"..zsSz",
		"...zz.",
	],
	"ar_side_arm_draw": [
		"...........zz.",
		"..........zssz",
		".........ksSsz",
		".......kkLLlk.",
		".....kk$#lkk..",
		"..kkk$##$k....",
		".k!##$kkkkk...",
		"k!##$#####!k..",
		".k!#######$k..",
		"..kkkkkkkkk...",
	],
	"ar_side_arm_bow": [
		"..kkkkkkkkkkzz..",
		".k!#######lLssz.",
		"k!########lLsSsz",
		".k$$$$$$$$lLksz.",
		"..kkkkkkkkkk.z..",
	],
	"ar_side_arm_up": [
		"..........zz.",
		".........zssz",
		"........ksSsz",
		".......kLLlk.",
		"......klL#k..",
		".....k!##k...",
		"....k!##$k...",
		"...k!##$k....",
		"..k!##$k.....",
		".k!##$k......",
		"k!##$k.......",
		".kkkk........",
	],
	"ar_side_arm_release": [
		"............kk.",
		"..zzkkkkkkkk!#k",
		".zss!########$k",
		"zsSLl#######$k.",
		".zskkk$$$$$$k..",
		"..z...kkkkkk...",
	],
	"ar_side_arm_reach": [
		".zz......",
		"zssz.....",
		"zsSsz....",
		".kLLk....",
		".klL#k...",
		"..k!##k..",
		"...k!##k.",
		"....k!##k",
		".....k!#k",
		"......kk.",
	],
	# The bow at rest beside him, drawn back to the cheek, tilted up for the arrow rain, and edge-on when he aims at the camera. The string is pale; the grip is gold.
	"ar_bow": [
		".T......",
		"TiT.....",
		"kLkk....",
		"kgnnk...",
		"kgkLLk..",
		"kgkknk..",
		"kgkkLk..",
		"kgk.knk.",
		"kgk.kLk.",
		"kgk.knk.",
		"kgk.knLk",
		"kgk..knk",
		"kgk..kYk",
		"kgk..kYk",
		"kgk..kYk",
		"kgk..kYk",
		"kgk..kLk",
		"kgk..knk",
		"kgk.kLLk",
		"kgk.knk.",
		"kgk.kLk.",
		"kgk.knk.",
		"kgkkLk..",
		"kgkknk..",
		"kgkLnk..",
		"kgnLk...",
		"Tikk....",
		"TiT.....",
		".T......",
	],
	"ar_bow_drawn": [
		"....T.......",
		"...Tik......",
		"...kLLkk....",
		"..kgkLnnk...",
		"..kgkkkLk...",
		"..kgk.knnk..",
		"..kgk..kLk..",
		".kgk...kLnk.",
		".kgk....kLk.",
		".kgk....knk.",
		".kgk.....kLk",
		"kggk.....kYk",
		"kgk......kYk",
		"kgk......kYk",
		"kgk......kYk",
		"kggk.....knk",
		".kgk.....kLk",
		".kgk....knk.",
		".kgk....kLk.",
		".kgk...knnk.",
		"..kgk..kLk..",
		"..kgk.knLk..",
		"..kgkkkLk...",
		"..kgknnLk...",
		"..kginkk....",
		"...Tik......",
		"....T.......",
	],
	"ar_bow_up": [
		".T..kkk.............",
		"TikknLLkkk..........",
		"TiLLkknLnnkk........",
		".Tgk..kkkLnnk.......",
		".kggk....kkLYkk.....",
		"..kggk.....kkYYk....",
		"...kgk.......kYk....",
		"....kgk.......knk...",
		"....kggk......kLLk..",
		".....kggk......knk..",
		"......kgk......kLLk.",
		".......kgkk.....knk.",
		"........kggk....kLk.",
		".........kggk...knnk",
		"..........kggkk..kLk",
		"...........kkggk.knk",
		".............kggknk.",
		"..............kggLk.",
		"...............kTiiT",
		".................TT.",
	],
	"ar_bow_edge": [
		"..T..",
		".TiT.",
		".knk.",
		".kLk.",
		"knk..",
		"kLk..",
		"knk..",
		"kLk..",
		"knk..",
		"kLk..",
		"kYk..",
		"kYk..",
		"kLk..",
		"knk..",
		"kLk..",
		"knk..",
		"kLk..",
		"knk..",
		".kLk.",
		".knk.",
		".TiT.",
		"..T..",
	],
	# Arrows: the short pyeonjeon (facing right, the code turns it), one pointing up-right for the rain pose, one falling and one stuck in the ground for the rain.
	"ar_arrow": [
		".XX..........",
		"Xrrkkkkkkkkk.",
		"TpRllllllaaZk",
		"Xrrkkkkkkkkk.",
		".XX..........",
	],
	"ar_arrow_up": [
		".........k.",
		"........kZk",
		".......kak.",
		"......klk..",
		".....klk...",
		"....klk....",
		"..Xklk.....",
		".Xrlk......",
		"XrRk.......",
		".XrX.......",
		"..X........",
	],
	"ar_rain_fall": [
		".X.X.",
		"XrXrX",
		".XRX.",
		".klk.",
		".klk.",
		".klk.",
		".klk.",
		".klk.",
		".kak.",
		".kZk.",
		"..k..",
	],
	"ar_rain_stuck": [
		".X.X.",
		"XrXrX",
		".XRX.",
		".klk.",
		".klk.",
		"kGlGk",
		".kkk.",
	],
	"ar_quiver_front": [
		".T.X..",
		"TpTrX.",
		"XrkprX",
		"kLLLLk",
		"klLLnk",
		".kkkk.",
	],
	"ar_quiver_back": [
		".....T.X..",
		"....TpTrX.",
		"....krprk.",
		"...kLLLLnk",
		"...klLLnk.",
		"..klLLnk..",
		"..klLLnk..",
		".klLLnk...",
		".klLLnk...",
		"klLLnk....",
		"klLnk.....",
		".kkk......",
	],
	"ar_quiver_side": [
		".T.X..",
		"TpTrX.",
		"Xrprk.",
		"kLLLnk",
		"klLLnk",
		"klLLnk",
		".klLnk",
		".klLnk",
		".klLnk",
		"..klnk",
		"...kk.",
	],
	"ar_strap": [
		"n........",
		".n.......",
		"..n......",
		"...n.....",
		"....n....",
		".....n...",
		"......n..",
		".......n.",
		"........n",
	],
	# Headband tails, a beat behind the head: front (one side shows), back (both hang from the knot), side (streaming back).
	"ar_tails_front": [
		"..XX.",
		".XrRX",
		"XrRRX",
		".XRXk",
		".XRXk",
		"..XXk",
		"...k.",
	],
	"ar_tails_back": [
		".XXXX.",
		"XrRRrX",
		".XRRX.",
		"XRXXRX",
		"kXkkXk",
		".k..k.",
	],
	"ar_tails_side": [
		"...XXX.",
		"..XrRrX",
		".XrRRX.",
		"XRRXX..",
		"XRXk...",
		"kXk....",
		".k.....",
	],
	# The dosa three quarters toward the camera and away.
	"do_dr_upper": [
		"...........k333333333333333k............",
		"..........k322221sssssssssssk...........",
		"..........k322222s3333ss3332k...........",
		"..........k322223sssssssssssk...........",
		"..........k322222seeeesseee.k...........",
		"..........k322223ssWUessWUesk...........",
		"..........k322222ssUmessUme.k...........",
		"..........k322223sSssssSssssk...........",
		"..........k32Sss00sssssSs0zk............",
		"...........kSsssssss99sszk..............",
		"................zzwssSSzzs..............",
		"..................zSSzzz................",
		"................{pSSSSSSp{..............",
		"...............{[pSSSSSSp[{.............",
		"..............{[(pIiSSiIp([{............",
		"..............{[((pIiiIp(([{............",
		"..............{[(((pIIp((([{............",
		"..............{[((((pp(((([{............",
		"...............{[(((((((([{.............",
		"...............{[(((((((([{.............",
		"...............{RRRRRRRRRR{.............",
		"...............{[(((RR((([{.............",
		"...............{[(((RR((([{.............",
	],
	"do_ur_upper": [
		"...........k3333333333333333k...........",
		"..........k3222322222222223ssk..........",
		"..........k32223223223223232sk..........",
		"..........k3222322322322323ssk..........",
		"..........k33223223223223232sk..........",
		"..........k3323323322332333ssk..........",
		"..........k3333333333333333Ssk..........",
		"..........k33333333333333333Sk..........",
		"...........k3333333333333333zk..........",
		"............kkk33333333333zkk...........",
		"...............kkSSSSSSzzk..............",
		"..................zSSzzz................",
		"..............{[(((((([{................",
		".............{[(((((((([{...............",
		"............{[(((((((((([{..............",
		"............{[(((((((((([{..............",
		"............{[(((((((((([{..............",
		"............{[(((((((((([{..............",
		".............{[(((((((([{...............",
		".............{[(((((((([{...............",
		".............{RRRRRRRRRR{...............",
		".............{[(((((((([{...............",
		".............{[(((((((([{...............",
	],
	# The dosa from the side, facing right.
	"do_side_upper": [
		"...........k333333333333333k............",
		"..........k322222222sssssssk............",
		"..........k322222222ss3333sk............",
		"..........k322222222sssssssk............",
		"..........k322222zSsssseeesk............",
		"..........k322222zSssssWUesk............",
		"..........k332222zSssssUmesk............",
		"..........k332222222s00sssSk............",
		"...........k333222SSsssssssk............",
		"............k333SSSSsssss9k.............",
		"..............kzSSSSssssk...............",
		"................zSSSS...................",
		"..............{[((pSk...................",
		".............{[(((pI{...................",
		"............{[((((pIi{..................",
		"............{[(((((pI{..................",
		"............{[((((((p{..................",
		"............{[((((((({..................",
		".............{[(((((({..................",
		".............{[(((((({..................",
		".............{RRRRRRR{..................",
		".............{[((((((R..................",
		".............{[((((((R..................",
	],
	"do_hat_side": [
		"..................kk....................",
		"................kkDCk...................",
		"...............kDDCCk...................",
		"..............kDDDCCck..................",
		".............kDDDCCcDk..................",
		".............kDDDCCcDDk.................",
		"............kDDDCCcDDDk.................",
		"...........kDDDDCCcDDDk.................",
		"...........kDDDDDDDDDDDk................",
		"...........kkkkkkkkkkkkk................",
	],
	# The dopo below the cord, down to the ankles, swaying late or flaring (l/r the way the hem swings).
	"do_robe_rest": [
		".............{[(((()(((()){.............",
		"............{[((((()((((()){............",
		"............{[((((()((((()){............",
		"...........{[(((((()(((((()){...........",
		"...........{[(((((()((((((()){..........",
		"..........{[((((((()((((((()){..........",
		".........{[(((((((()(((((((()){.........",
		".........{[(((((((()(((((((()){.........",
		"........{{{{{{{{{{{{{{{{{{{{{{{{........",
	],
	"do_robe_flare": [
		".............{[(((()(((()){.............",
		"............{[((((()((((()){............",
		"............{[((((()((((()){............",
		"...........{[(((((()(((((()){...........",
		"..........{[[(((((()(((((((()){.........",
		".........{[[((((((()(((((((()){.........",
		"........{[[(((((((()((((((((()){........",
		".......{[[((((((((()(((((((((()){.......",
		"......{{{{{{{{{{{{{{{{{{{{{{{{{{{{......",
	],
	"do_robe_l1": [
		".............{[(((()(((()){.............",
		"............{[((((()((((()){............",
		"............{[((((()((((()){............",
		"...........{[(((((()(((((()){...........",
		"..........{[(((((()((((((()){...........",
		".........{[((((((()((((((()){...........",
		"........{[(((((((()(((((((()){..........",
		"........{[(((((((()(((((((()){..........",
		".......{{{{{{{{{{{{{{{{{{{{{{{{.........",
	],
	"do_robe_l2": [
		".............{[(((()(((()){.............",
		"............{[((((()((((()){............",
		"...........{[((((()((((()){.............",
		"..........{[(((((()(((((()){............",
		"..........{[(((((()((((((()){...........",
		"........{[((((((()((((((()){............",
		".......{[(((((((()(((((((()){...........",
		".......{[(((((((()(((((((()){...........",
		"......{{{{{{{{{{{{{{{{{{{{{{{{..........",
	],
	"do_robe_r1": [
		".............{[(((()(((()){.............",
		"............{[((((()((((()){............",
		"............{[((((()((((()){............",
		"...........{[(((((()(((((()){...........",
		"............{[(((((()((((((()){.........",
		"...........{[((((((()((((((()){.........",
		"..........{[(((((((()(((((((()){........",
		"..........{[(((((((()(((((((()){........",
		".........{{{{{{{{{{{{{{{{{{{{{{{{.......",
	],
	"do_robe_r2": [
		".............{[(((()(((()){.............",
		"............{[((((()((((()){............",
		".............{[((((()((((()){...........",
		"............{[(((((()(((((()){..........",
		"............{[(((((()((((((()){.........",
		"............{[((((((()((((((()){........",
		"...........{[(((((((()(((((((()){.......",
		"...........{[(((((((()(((((((()){.......",
		"..........{{{{{{{{{{{{{{{{{{{{{{{{......",
	],
	"do_side_robe_rest": [
		".............{[((((()(()){..............",
		".............{[((((()(()){..............",
		"............{[(((((()((()){.............",
		"............{[(((((()((()){.............",
		"...........{[((((((()((()){.............",
		"...........{[((((((()((()){.............",
		"..........{[(((((((()(((()){............",
		"..........{[(((((((()(((()){............",
		".........{{{{{{{{{{{{{{{{{{{............",
	],
	"do_side_robe_flare": [
		".............{[((((()(()){..............",
		".............{[((((()(()){..............",
		"............{[(((((()((()){.............",
		"............{[(((((()((()){.............",
		"..........{[[(((((((()((()){............",
		"..........{[[(((((((()((()){............",
		".........{[[((((((((()(((()){...........",
		"........{[[(((((((((()((((()){..........",
		".......{{{{{{{{{{{{{{{{{{{{{{{..........",
	],
	"do_side_robe_l1": [
		".............{[((((()(()){..............",
		".............{[((((()(()){..............",
		"............{[(((((()((()){.............",
		"............{[(((((()((()){.............",
		"..........{[((((((()((()){..............",
		"..........{[((((((()((()){..............",
		".........{[(((((((()(((()){.............",
		".........{[(((((((()(((()){.............",
		"........{{{{{{{{{{{{{{{{{{{.............",
	],
	"do_side_robe_l2": [
		".............{[((((()(()){..............",
		".............{[((((()(()){..............",
		"...........{[(((((()((()){..............",
		"...........{[(((((()((()){..............",
		"..........{[((((((()((()){..............",
		".........{[((((((()((()){...............",
		"........{[(((((((()(((()){..............",
		"........{[(((((((()(((()){..............",
		".......{{{{{{{{{{{{{{{{{{{..............",
	],
	"do_side_robe_r1": [
		".............{[((((()(()){..............",
		".............{[((((()(()){..............",
		"............{[(((((()((()){.............",
		"............{[(((((()((()){.............",
		"............{[((((((()((()){............",
		"............{[((((((()((()){............",
		"...........{[(((((((()(((()){...........",
		"...........{[(((((((()(((()){...........",
		"..........{{{{{{{{{{{{{{{{{{{...........",
	],
	# Shoe tips under the robe (row 42), standing and mid-step, front and side.
	"do_feet_stand": [
		"...............kVVk..kVVk...............",
		"..........____________________..........",
	],
	"do_feet_step": [
		"...............kVVk.....................",
		"..........____________________..........",
	],
	"do_side_feet_stand": [
		"................kVVVk...................",
		"...........______________...............",
	],
	"do_side_feet_stride": [
		"............kVVk...kVVVk................",
		"...........______________...............",
	],
	# The cord's tassel at the front, still and swung right (flipped for left).
	"do_tassel": [
		".RR.",
		"RrrR",
		".RR.",
		".RX.",
		".RX.",
		".RX.",
		".RX.",
		"..X.",
	],
	"do_tassel_swing": [
		".RR..",
		"RrrR.",
		".RR..",
		"..RX.",
		"..RX.",
		"...RX",
		"...RX",
		"....X",
	],
	# Dosa arms: the swordsman's sleeve poses dyed purple (the dopo's sleeves are as wide), so their timing matches.
	"do_arm_rest_l": [
		"......{{{{",
		"....{{[())",
		"..{[(((){.",
		".{[(((({{.",
		".{[(((({{.",
		"{[(((({{{.",
		"{[(((){{{.",
		"{((((){{{.",
		".{{(){{{{.",
		"....zSzz..",
		"....zzz...",
	],
	"do_arm_rest_r": [
		"{{{{......",
		"[()({{....",
		".(((()({..",
		".()((()({.",
		".()((()){.",
		".{()((()){",
		".{())(()){",
		".{())((){{",
		".{{(){{{{.",
		"..zzSz....",
		"...zzz....",
	],
	"do_arm_raise": [
		"..zz.........",
		".zssz........",
		"zsSSsz.......",
		".zsSz........",
		".{[[({.......",
		".{[((({......",
		".{[(((({.....",
		".{[((((({....",
		".{((((((({...",
		"..{((((((){..",
		"..{)((((()){.",
		"...{))((())){",
		"....{))()))){",
		".....{{))))){",
		".......{{{{{.",
	],
	"do_arm_center": [
		".{{{........",
		"{((({{......",
		"{[(((({.....",
		"{[((((({....",
		"{[(((((({...",
		"{(((((((){..",
		"{)(((((()){.",
		".{)((((()[{.",
		".{))((()[[{.",
		"..{)))))ssz.",
		"...{{zsSSsz.",
		"......zssz..",
		".......zz...",
	],
	"do_arm_across": [
		".{{{{...............",
		"{(((({{{............",
		"{[(((((({{{{........",
		"{[(((((((((({{{{zz..",
		"{)((((((((((((([Ssz.",
		".{))((((((((((([sSsz",
		"..{)))((((((()))zsz.",
		"...{{))))((())){.z..",
		".....{{))))))){.....",
		".......{{{{{{{......",
	],
	"do_arm_out": [
		"...........{{{.",
		"......{{{{{((({",
		".zz{{{((((((([{",
		"zss[((((((((([{",
		"zsS[(((((((((){",
		".zsz)(((((((){.",
		"..z{))(((((){..",
		"....{)))))){...",
		".....{{{{{{....",
	],
	"do_side_arm_rest": [
		".....{{{{{{{...",
		"...{[((((((({..",
		"...{[((((((){..",
		"...{(((((()){..",
		"..{((((((((){..",
		".{(((((((()){..",
		"{(((((((())){..",
		"{)(((((()))){..",
		".{{{))))))){{..",
		"..{{{{{{{{{zsSz",
		"...........zzzz",
	],
	"do_side_arm_raise": [
		".zz........",
		"zssz.......",
		"zsSsz......",
		".z[({{.....",
		".{[((({....",
		".{[(((({...",
		".{(((((({..",
		"..{(((((){.",
		"..{)(((()){",
		"...{)((()){",
		"....{))))){",
		".....{))){.",
		"......{{{..",
	],
	"do_side_arm_high": [
		".............zz..",
		"...........{zssz.",
		"....{{{{{{{[[sSsz",
		".{{{(((((((([ssz.",
		"{((((((((((([zz..",
		"{[((((((((){{....",
		"{)(((((()){......",
		".{))(())){.......",
		"..{)))){{........",
		"...{{{{..........",
	],
	"do_side_arm_fwd": [
		".{{{...............",
		"{((({{{{{{{{{{{{...",
		"{[((((((((((((([zz.",
		"{[((((((((((((([ssz",
		"{)(((((((((((()[sSz",
		".{))(((((((()))zsz.",
		"..{)))(((())){{.z..",
		"...{{)))))){{......",
		".....{{{{{{........",
	],
	"do_side_arm_low": [
		".{{{............",
		"{((({{..........",
		"{[(((({{........",
		"{[(((((({{......",
		"{[(((((((({.....",
		"{)((((((((){....",
		".{)((((((()){...",
		".{))(((((((([{..",
		"..{)))((((([[z..",
		"...{{))))))[ssz.",
		".....{{{{{zsSsz.",
		"...........zsz..",
		"............z...",
	],
	"do_side_arm_back": [
		"............{{{.",
		"...{{......{((({",
		".zz[[{{{{{{{(([{",
		"zss[(((((((((([{",
		"zSs[((((((((((){",
		".zsz)((((((()){.",
		"..z.{)))(())){..",
		".....{{)))){{...",
		".......{{{{.....",
	],
	# Talismans: yellow paper with red script. One held, a fan of three for the seal, a bundle at the cord.
	"do_charm": [
		".kkk.",
		"kyyyk",
		"kyRyk",
		"kyyyk",
		"kyRyk",
		"kyRyk",
		".kXk.",
	],
	"do_charms_fan": [
		".kkk.kkk.kkk.",
		"kyyykyyykyyyk",
		"kyRykyRykyRyk",
		"kyyykyyykyyyk",
		"kyRykyRykyRyk",
		".kyRykykyRyk.",
		"..kyykykyyk..",
		"...kk.k.kk...",
	],
	"do_charm_belt": [
		".kkk.",
		"kyyyk",
		"kyRyk",
		"kyRyk",
		"kyyyk",
		".kkk.",
	],
	# A talisman in flight, two flutters (facing right; the code turns it), and its burst: paper shreds and a white ring.
	"do_charm_fly0": [
		".kkkkkk.",
		"k;yyyyyk",
		"k;yRRRyk",
		"k;yyyyyk",
		".kkkkkk.",
	],
	"do_charm_fly1": [
		"..kkkkk..",
		".k;yyyyk.",
		"k;yRRRyyk",
		".k;yyyyk.",
		"..kkkkk..",
	],
	"do_burst0": [
		"..;:;..",
		".;pWp;.",
		";:WyW:;",
		".;pWp;.",
		"..;:;..",
	],
	"do_burst1": [
		"...;;:;;...",
		"..;:...:;..",
		".;:.y.y.:;.",
		";:..yRy..:;",
		".;:.y.y.:;.",
		"..;:...:;..",
		"...;;:;;...",
	],
	"do_burst2": [
		"....;...;....",
		"..;.......;..",
		".;..y...y..;.",
		"..........y..",
		";...y.R......",
		"..y.......;..",
		".;..y...y..;.",
		"..;.......;..",
		"....;...;....",
	],
	# Floor marks, white and see-through so the code can tint them: the seal in three pulses (talismans pinned at its four points), and the ring where the arrow rain lands.
	"do_seal0": [
		".....................::::::::::::::.....................",
		"...............::::::::::;;yy;;::::::::::...............",
		"............::::::;;;;;....yR....;;;;;::::::............",
		".........:::::;;;..........yy..........;;;:::::.........",
		".......::::;;;.............::.............;;;::::.......",
		"......:::;;;.........;;;;;;;;;;;;;;.........;;;:::......",
		"....::::;;..::...;;;................;;;...::..;;::::....",
		"...:::;;......:;;......................;;:......;;:::...",
		"..:::;;......;;..........................;;......;;:::..",
		".:::;;......;;............................;;......;;:::.",
		".:::;;.....;;..............................;;.....;;:::.",
		":::;;.....;;............;;;;;;;;............;;.....;;:::",
		":::;;.....;............;;;;;;;;;;............;.....;;:::",
		":yy;;.....;...........;;;;;;;;;;;;...........;.....yy:::",
		":yR;;.....;...........;;;;;;;;;;;;...........;.....yR:::",
		":yy;;.....;............;;;;;;;;;;............;.....yy:::",
		":::;;.....;;............;;;;;;;;............;;.....;;:::",
		".:::;;.....;;..............................;;.....;;:::.",
		".:::;;......;;............................;;......;;:::.",
		"..:::;;......;;..........................;;......;;:::..",
		"...:::;;......:;;......................;;:......;;:::...",
		"....::::;;..::...;;;................;;;...::..;;::::....",
		"......:::;;;.........;;;;;;;;;;;;;;.........;;;:::......",
		".......::::;;;.............::.............;;;::::.......",
		".........:::::;;;..........::..........;;;:::::.........",
		"............::::::;;;;;....yy....;;;;;::::::............",
		"...............::::::::::;;yR;;::::::::::...............",
		".....................::::::yy::::::.....................",
	],
	"do_seal1": [
		".....................::::::::::::::.....................",
		"...............::::::::::;;yy;;::::::::::...............",
		"............::::::;;;;;....yR....;;;;;::::::............",
		".........:::::;;;..........yy..........;;;:::::.........",
		".......::::;;;.............::.............;;;::::.......",
		"......:::;;;.........::::::::::::::.........;;;:::......",
		"....::::;;..::...:::................:::...::..;;::::....",
		"...:::;;......:::......................:::......;;:::...",
		"..:::;;......::..........................::......;;:::..",
		".:::;;......::............................::......;;:::.",
		".:::;;.....::..............................::.....;;:::.",
		":::;;.....::............::::::::............::.....;;:::",
		":::;;.....:............::::::::::............:.....;;:::",
		":yy;;.....:...........::::::::::::...........:.....yy:::",
		":yR;;.....:...........::::::::::::...........:.....yR:::",
		":yy;;.....:............::::::::::............:.....yy:::",
		":::;;.....::............::::::::............::.....;;:::",
		".:::;;.....::..............................::.....;;:::.",
		".:::;;......::............................::......;;:::.",
		"..:::;;......::..........................::......;;:::..",
		"...:::;;......:::......................:::......;;:::...",
		"....::::;;..::...:::................:::...::..;;::::....",
		"......:::;;;.........::::::::::::::.........;;;:::......",
		".......::::;;;.............::.............;;;::::.......",
		".........:::::;;;..........::..........;;;:::::.........",
		"............::::::;;;;;....yy....;;;;;::::::............",
		"...............::::::::::;;yR;;::::::::::...............",
		".....................::::::yy::::::.....................",
	],
	"do_seal2": [
		".....................pppppppppppppp.....................",
		"...............pppppppppp;;yy;;pppppppppp...............",
		"............pppppp;;;;;....yR....;;;;;pppppp............",
		".........ppppp;;;..........yy..........;;;ppppp.........",
		".......pppp;;;.............::.............;;;pppp.......",
		"......ppp;;;.........::::::::::::::.........;;;ppp......",
		"....pppp;;..::...:::................:::...::..;;pppp....",
		"...ppp;;......:::......................:::......;;ppp...",
		"..ppp;;......::..........................::......;;ppp..",
		".ppp;;......::............................::......;;ppp.",
		".ppp;;.....::..............................::.....;;ppp.",
		"ppp;;.....::............;;;;;;;;............::.....;;ppp",
		"ppp;;.....:............;;;;;;;;;;............:.....;;ppp",
		"pyy;;.....:...........;;;;;;;;;;;;...........:.....yyppp",
		"pyR;;.....:...........;;;;;;;;;;;;...........:.....yRppp",
		"pyy;;.....:............;;;;;;;;;;............:.....yyppp",
		"ppp;;.....::............;;;;;;;;............::.....;;ppp",
		".ppp;;.....::..............................::.....;;ppp.",
		".ppp;;......::............................::......;;ppp.",
		"..ppp;;......::..........................::......;;ppp..",
		"...ppp;;......:::......................:::......;;ppp...",
		"....pppp;;..::...:::................:::...::..;;pppp....",
		"......ppp;;;.........::::::::::::::.........;;;ppp......",
		".......pppp;;;.............::.............;;;pppp.......",
		".........ppppp;;;..........::..........;;;ppppp.........",
		"............pppppp;;;;;....yy....;;;;;pppppp............",
		"...............pppppppppp;;yR;;pppppppppp...............",
		".....................ppppppyypppppp.....................",
	],
	"ar_rain_mark": [
		"..............::::::::::::..............",
		".........::::::;;;;;;;;;;::::::.........",
		".......::::;;;............;;;::::.......",
		".....:::;;;..................;;;:::.....",
		"...:::;;........................;;:::...",
		"..:::;;..........................;;:::..",
		".:::;;............................;;:::.",
		".::;;..............................;;::.",
		":::;................................;:::",
		"::;;................................;;::",
		"::;;................................;;::",
		":::;................................;:::",
		".::;;..............................;;::.",
		".:::;;............................;;:::.",
		"..:::;;..........................;;:::..",
		"...:::;;........................;;:::...",
		".....:::;;;..................;;;:::.....",
		".......::::;;;............;;;::::.......",
		".........::::::;;;;;;;;;;::::::.........",
		"..............::::::::::::..............",
	],
	# Flat on the ground, head left, on the back and on the face: the archer in olive and leather, the dosa in purple.
	"ar_fallen": [
		".......kkkk.........kkkk................",
		"......k3333z..kkkkkk####kXkkkkkkkk......",
		".....k333ssszk!####LLLLLnn########kk.kk.",
		"....k3333sesz!####LLLLLLnn##########kVVk",
		"....k3333sssz#####LLnLLLnn##########VVVk",
		"....k3333sesz#####LLLLLLnn##########VVVk",
		".....k333ssszk$###LLLLLnn$########$$VVk.",
		"......k3333z..kk$$$$sSzXk$$$$$$$$$$kkk..",
		".......kkkk.....kkkzssz..kkkkkkkkkk.....",
		"....................zz..................",
	],
	"ar_fallen_face_down": [
		".......kkkk.........kkkk................",
		"......k3333k..kkkkkk####kXkkkkkkkk......",
		".....k333333kk!####LLLLLnn########kk.kk.",
		"....k33333333!####LLLLLLnn##########kVVk",
		"....k33333333#####LLLLLLnn##########VVVk",
		"....k33333333#####LLDLLLnn##########VVVk",
		".....k333333kk$###LLLLLnn$########$$VVk.",
		"......k3333k..kk$$$$sSzXk$$$$$$$$$$kkk..",
		".......kkkk.....kkkzssz..kkkkkkkkkk.....",
		"....................zz..................",
	],
	"do_fallen": [
		".......kkkk.........{{{{................",
		"......k3333z..{{{{{{(((({X{{{{{{{{......",
		".....k333sssz{[(((((((((RR(((((((({{.kk.",
		"....k3333sesz[((((((((((RR(((((((((({VVk",
		"....k3333sssz(((((((((((RR((((((((((VVVk",
		"....k3333sesz(((((((((((RR((((((((((VVVk",
		".....k333sssz{)((((((((RR)(((((((())VVk.",
		"......k3333z..{{))))sSzX{)))))))))){kk..",
		".......kkkk.....{{{zssz..{{{{{{{{{{.....",
		"....................zz..................",
	],
	"do_fallen_face_down": [
		".......kkkk.........{{{{................",
		"......k3333k..{{{{{{(((({X{{{{{{{{......",
		".....k333333k{[(((((((((RR(((((((({{.kk.",
		"....k33333333[((((((((((RR(((((((((({VVk",
		"....k33333333(((((((((((RR((((((((((VVVk",
		"....k33333333(((((((D(((RR((((((((((VVVk",
		".....k333333k{)((((((((RR)(((((((())VVk.",
		"......k3333k..{{))))sSzX{)))))))))){kk..",
		".......kkkk.....{{{zssz..{{{{{{{{{{.....",
		"....................zz..................",
	],
	# The cap knocked off, lying on the ground.
	"do_hat_ground": [
		"....EE....",
		"...EDDE...",
		"..EDDCDE..",
		".EDDDCDDE.",
		"EDDDDDDDDE",
		".EEEEEEEE.",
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
	# The swordsman from the headband to the sash with no arms, front and back, so the arms, skirt and gat can each move on their own beat.
	"md_down_upper": [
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
	],
	"md_up_upper": [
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
	],
	# A dokkaebi (32x32 sample): one horn, a wild mane, a grin, a straw cape. Left half, lit from the left. Arms and legs are parts.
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
	# The archer, a hunter: a topknot and a red headband instead of a gat, a short olive jacket under a leather vest, tight sleeves. Front and back from the topknot (row 2) to the belt, no arms. Left half, lit.
	"ar_down_upper": [
		"..................kk",
		".................k12",
		".................k23",
		"...............kkVVV",
		"............kkk33322",
		"...........k33222212",
		"..........k332222112",
		"..........k322222222",
		"..........kRrrrrrrrr",
		"..........k321ssssss",
		"..........k322s3333s",
		"..........k323ssssss",
		"..........k322eeeess",
		"..........k323sWUess",
		"..........k322sUmess",
		"..........k323ssSsss",
		"..........k3Ss00ssss",
		"...........kSssssss9",
		"...............zzsss",
		".................zSS",
		"...............kpSSS",
		"..............k#pSSS",
		".............kl#!pSS",
		".............klL#!pS",
		".............klL##!p",
		".............klL###!",
		"..............klL##!",
		"..............klL###",
		"..............kl####",
		"..............kLLLLL",
		"..............knnnYY",
	],
	"ar_up_upper": [
		"..................kk",
		".................k12",
		".................k23",
		"...............kkVVV",
		"............kkk33322",
		"...........k33222212",
		"..........k332222112",
		"..........k322222222",
		"..........kRrrrrrrrr",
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
		"...............k!###",
		"..............k!####",
		".............klL####",
		".............klL####",
		".............klL####",
		".............klL####",
		"..............klL###",
		"..............klL###",
		"..............kl####",
		"..............kLLLLL",
		"..............knnnnn",
	],
	# The dosa, the old dosa's young apprentice: a long purple dopo with an ivory collar and a red cord, his hair under a tall cloth cap (do_hat, its own part so it lags). Front and back from the hairline (row 10) to the cord. Left half, lit.
	"do_down_upper": [
		"...........k33333333",
		"..........k321ssssss",
		"..........k322s3333s",
		"..........k323ssssss",
		"..........k322eeeess",
		"..........k323sWUess",
		"..........k322sUmess",
		"..........k323ssSsss",
		"..........k3Ss00ssss",
		"...........kSssssss9",
		"...............zzsss",
		".................zSS",
		"...............{pSSS",
		"..............{[pSSS",
		".............{[(pIiS",
		".............{[((pIi",
		".............{[(((pI",
		".............{[((((p",
		"..............{[((((",
		"..............{[((((",
		"..............{RRRRR",
		"..............{[(((R",
		"..............{[(((R",
	],
	"do_up_upper": [
		"...........k33333333",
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
		"...............{[(((",
		"..............{[((((",
		".............{[(((((",
		".............{[(((((",
		".............{[(((((",
		".............{[(((((",
		"..............{[((((",
		"..............{[((((",
		"..............{RRRRR",
		"..............{[((((",
		"..............{[((((",
	],
	# The cap (yugeon): peaked indigo cloth with a fold down the middle, tall and narrow where the gat is wide and flat.
	"do_hat": [
		"..................kk",
		"................kkDC",
		"...............kDDCC",
		"..............kDDDCC",
		"..............kDDCCc",
		".............kDDDCCc",
		".............kDDDCCc",
		"............kDDDDCCc",
		"............kDDDDDDD",
		"...........kkkkkkkkk",
	],
}

## Halves drawn with light from the left (_lit) instead of plain mirroring.
const LIT := ["hd_swd_down", "md_gat", "kn_down", "dok_down", "gob_down", "dok2_down",
	"md_down_upper", "md_up_upper", "dok_up", "ar_down_upper", "ar_up_upper", "do_down_upper", "do_up_upper", "do_hat"]
const EDGES := "._kTEzX{"
const SHADE := {
	"p": "i", "i": "I", "I": "T", "w": "s", "s": "S", "S": "z", "c": "C", "C": "D", "D": "E",
	"v": "V", "K": "V", "r": "R", "R": "X", "1": "2", "2": "3", "q": "V", "P": "+", "+": "=", "l": "L", "L": "n", "<": ">", ">": "~",
	"%": "&", "&": "*", "!": "#", "#": "$", "[": "(", "(": ")",
}
const LIGHT := { "i": "p", "I": "i", "s": "w", "C": "c", "D": "C", "V": "K", "R": "r", "2": "1", "+": "P", "L": "l", ">": "<", "&": "%", "#": "!", "$": "#", "(": "[", ")": "(" }

const MD_SIZE := Vector2i(40, 44)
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


static var _frames := {}


## Every composed frame: name -> { size, layers: [[part, x, y, flip]] }. Built once.
static func frames() -> Dictionary:
	if not _frames.is_empty():
		return _frames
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
	_swordsman(out)
	_archer(out)
	_dosa(out)
	_dokkaebi(out)
	out["dokkaebi2_down"] = { "size": Vector2i(34, 33), "layers": [["dok2_down", 4, 1, false], ["dok2_club", 2, 10, false]] }
	out["goblin_down"] = { "size": Vector2i(32, 32), "layers": [["gob_down", 0, 0, false], ["gob_dagger", 5, 19, false]] }
	out["knight_down"] = { "size": Vector2i(40, 44), "layers": [["kn_down", 0, 0, false], ["kn_sword", 34, 26, false]] }
	out["hd_swordsman_down"] = { "size": Vector2i(48, 52), "layers": [["hd_swd_down", 0, 0, false], ["hd_sword", 36, 29, false], ["hd_knot", 17, 34, false]] }
	_frames = out
	return out


const DOK_SIZE := Vector2i(32, 32)
## The 40x44 swordsman faces eight ways from five drawn views; the left-facing three are these mirrored.
const MD_VIEWS := ["down", "diag_down", "side", "diag_up", "up"]
## Action frames (attack, dash, roll, hit, fall) are 64x60 so swords, afterimages and the fallen body fit. The 40x44
## character sits at MD_ACT_AT in them: draw any md frame at (character position - its origin), origin (0, 0) or MD_ACT_AT.
const MD_ACT_SIZE := Vector2i(64, 60)
const MD_ACT_AT := Vector2i(12, 8)
## How long each frame of a motion stays up, in ticks of 1/60 s, frame 0 first. Wind-ups hold, cuts flash, endings settle.
const MD_TIMING := {
	"idle": [18, 8, 18, 8],
	"walk": [5, 5, 5, 5, 5, 5, 5, 5],
	"attack": [5, 9, 2, 3, 4, 6, 6, 8],
	"dash": [8, 3, 6, 4, 8],
	"roll": [3, 3, 5, 5, 4, 6],
	"hit": [3, 6, 8],
	"fall": [6, 12, 4, 0], # 0: hold the last frame
}
## Afterimages trail opposite the way each view moves.
const MD_TRAIL := {
	"down": Vector2i(0, -1), "diag_down": Vector2i(-1, -1), "side": Vector2i(-1, 0), "diag_up": Vector2i(-1, 1), "up": Vector2i(0, 1),
}


## Layers given in 40x44 character coordinates, moved onto a bigger canvas.
static func _at(layers: Array, at: Vector2i) -> Array:
	return layers.map(func(l): return [_at(l[0], at), l[1], l[2], l[3], l[4]] if l[0] is Array else [l[0], l[1] + at.x, l[2] + at.y, l[3]])


static func _width(part: String) -> int:
	return rows(part)[0].length()


## A layer mirrored across the 40-wide character, for the back views (the sword hand swaps sides).
static func _m(l: Array) -> Array:
	return [l[0], 40 - l[1] - _width(l[0]), l[2], not l[3]]


static func _shift(layers: Array, d: Vector2i) -> Array:
	return layers.map(func(l): return [l[0], l[1] + d.x, l[2] + d.y, l[3]])


## Where each character's parts go, per view. upper/skirt/legs name the body parts and the rows they start on; near and
## far are the resting arms (near is the weapon arm); held is what rests at the hip or on the back, under or over the body;
## worn is always there (the quiver); knot is a tassel [still, swung, x front, x diagonal, row]; head is the part that lags the body a beat [part, x, row];
## deco is laid right over the upper body.
const MD_PARTS := {
	"upper": { "down": "md_down_upper", "diag_down": "md_dr_upper", "side": "md_side_upper", "diag_up": "md_ur_upper", "up": "md_up_upper" },
	"upper_at": 10, "skirt": ["md_skirt_%s", "md_side_skirt_%s"], "skirt_at": 33,
	"legs": ["md_legs_stand", "md_side_legs_stand"], "legs_at": 38,
	"near": { "down": ["md_arm_rest_l", 5, 22, false], "diag_down": ["md_arm_rest_l", 6, 22, false],
		"side": ["md_side_arm_rest", 10, 22, false], "diag_up": ["md_arm_rest_r", 24, 22, false], "up": ["md_arm_rest_r", 25, 22, false] },
	"far": { "down": ["md_arm_rest_r", 25, 22, false], "diag_down": ["md_arm_rest_r", 23, 22, false],
		"diag_up": ["md_arm_rest_l", 7, 22, false], "up": ["md_arm_rest_l", 5, 22, false] },
	"held_over": { "down": [["swd_hip_front", 30, 30, false]], "diag_down": [["swd_hip_front", 30, 30, false]],
		"side": [["swd_hip_side", 20, 31, false]], "diag_up": [["swd_hip_front", 4, 30, true]], "up": [["swd_hip_front", 3, 30, true]] },
	"held_under": {}, "deco": {},
	"knot": ["hd_knot", "md_knot_swing", 15, 17, 31],
	"head": { "down": ["md_gat", 0, 0], "diag_down": ["md_gat", 0, 0], "side": ["md_gat", 0, 0], "diag_up": ["md_gat", 0, 0], "up": ["md_gat", 0, 0] },
}
const AR_PARTS := {
	"upper": { "down": "ar_down_upper", "diag_down": "ar_dr_upper", "side": "ar_side_upper", "diag_up": "ar_ur_upper", "up": "ar_up_upper" },
	"upper_at": 2, "skirt": ["ar_hem_%s", "ar_side_hem_%s"], "skirt_at": 33,
	"legs": ["ar_legs_stand", "ar_side_legs_stand"], "legs_at": 35,
	"near": { "down": ["ar_arm_rest", 9, 21, false], "diag_down": ["ar_arm_rest", 10, 21, false],
		"side": ["ar_side_arm_rest", 16, 21, false], "diag_up": ["ar_arm_rest", 24, 21, true], "up": ["ar_arm_rest", 25, 21, true] },
	"far": { "down": ["ar_arm_rest", 25, 21, true], "diag_down": ["ar_arm_rest", 23, 21, true],
		"diag_up": ["ar_arm_rest", 11, 21, false], "up": ["ar_arm_rest", 9, 21, false] },
	"held_under": { "down": [["ar_bow", 24, 14, false]], "diag_down": [["ar_bow", 23, 14, false]], "side": [["ar_bow", 18, 14, false]],
		"diag_up": [["ar_bow", 7, 14, true]], "up": [["ar_bow", 5, 14, true]] },
	"held_over": {},
	"worn_under": { "down": [["ar_quiver_front", 8, 17, false]], "diag_down": [["ar_quiver_front", 9, 17, false]],
		"side": [["ar_quiver_side", 10, 18, false]] },
	"worn_over": { "diag_up": [["ar_quiver_back", 15, 18, false]], "up": [["ar_quiver_back", 16, 18, false]] },
	"deco": { "down": [["ar_strap", 15, 23, false]], "diag_down": [["ar_strap", 16, 23, false]] },
	"knot": [],
	"head": { "down": ["ar_tails_front", 29, 10], "diag_down": ["ar_tails_front", 28, 10], "side": ["ar_tails_side", 5, 10],
		"diag_up": ["ar_tails_back", 17, 10], "up": ["ar_tails_back", 18, 10] },
}
const DO_PARTS := {
	"upper": { "down": "do_down_upper", "diag_down": "do_dr_upper", "side": "do_side_upper", "diag_up": "do_ur_upper", "up": "do_up_upper" },
	"upper_at": 10, "skirt": ["do_robe_%s", "do_side_robe_%s"], "skirt_at": 33,
	"legs": ["do_feet_stand", "do_side_feet_stand"], "legs_at": 42,
	"near": { "down": ["do_arm_rest_l", 5, 22, false], "diag_down": ["do_arm_rest_l", 6, 22, false],
		"side": ["do_side_arm_rest", 10, 22, false], "diag_up": ["do_arm_rest_r", 24, 22, false], "up": ["do_arm_rest_r", 25, 22, false] },
	"far": { "down": ["do_arm_rest_r", 25, 22, false], "diag_down": ["do_arm_rest_r", 23, 22, false],
		"diag_up": ["do_arm_rest_l", 7, 22, false], "up": ["do_arm_rest_l", 5, 22, false] },
	"held_under": {},
	"held_over": { "down": [["do_charm_belt", 26, 30, false]], "diag_down": [["do_charm_belt", 26, 30, false]],
		"side": [["do_charm_belt", 21, 31, false]], "diag_up": [["do_charm_belt", 11, 30, false]], "up": [["do_charm_belt", 11, 30, false]] },
	"deco": {},
	"knot": ["do_tassel", "do_tassel_swing", 18, 19, 30],
	"head": { "down": ["do_hat", 0, 0], "diag_down": ["do_hat", 0, 0], "side": ["do_hat_side", 0, 0], "diag_up": ["do_hat", 0, 0], "up": ["do_hat", 0, 0] },
}


static func _md(view: String, p: Dictionary) -> Array:
	return _pose(MD_PARTS, view, p)


## One character pose in 40x44 character coordinates, laid out by c (MD_PARTS and the like). Keys of p, all optional:
## y body drop (squash), x body shift (lean), gat the head part's own drop and gx its own shift (it lags the body a beat),
## skirt variant, legs [part, flip], arms layers over the body and back layers under it (both body-relative),
## rest true keeps the weapon arm resting, off false drops the other arm, sheath false hides what rests at the hip,
## knot -1/0/1 swings the tassel, eyes "hurt" or "shut", ghosts [[distance, alpha], ...] afterimages.
static func _pose(c: Dictionary, view: String, p: Dictionary) -> Array:
	var y: int = p.get("y", 0)
	var x: int = p.get("x", 0)
	var d := Vector2i(x, y)
	var side := view == "side"
	var front := view in ["down", "diag_down"]
	var legs: Array = p.get("legs", [c.legs[1] if side else c.legs[0], false])
	var skirt: String = (c.skirt[1] if side else c.skirt[0]) % p.get("skirt", "rest")
	var under: Array = _shift(c.get("worn_under", {}).get(view, []), d) + _shift(p.get("back", []), d)
	var over: Array = []
	if p.get("sheath", true):
		under += _shift(c.held_under.get(view, []), d)
	if c.far.has(view) and p.get("off", true):
		# The far arm of a diagonal view hides behind the body; front and back show both.
		(under if view.begins_with("diag") else over).append(_shift([c.far[view]], d)[0])
	if p.get("rest", false):
		over.append(_shift([c.near[view]], d)[0])
	if p.get("sheath", true):
		over += _shift(c.held_over.get(view, []), d)
	over += _shift(c.get("worn_over", {}).get(view, []), d) + _shift(p.get("arms", []), d)
	var out := under + [[legs[0], 0, c.legs_at, legs[1]], [skirt, x, c.skirt_at + y, false], [c.upper[view], x, c.upper_at + y, false]]
	out += _shift(c.deco.get(view, []), d)
	if front and not c.knot.is_empty():
		var k: int = p.get("knot", 0)
		var kx: int = c.knot[2] if view == "down" else c.knot[3]
		if k == 0:
			out.append([c.knot[0], kx + x, c.knot[4] + y, false])
		else:
			out.append([c.knot[1], kx + x - (1 if k < 0 else 0), c.knot[4] + y, k < 0])
	var eyes: String = p.get("eyes", "")
	if view == "down" and eyes == "":
		out += [["md_nose", 20 + x, 18 + y, false], ["md_eye_r", 22 + x, 15 + y, false]]
	elif view == "down":
		out += [["md_nose", 20 + x, 18 + y, false], ["md_eyes_" + eyes, 14 + x, 14 + y, false]]
	elif view == "diag_down" and eyes != "":
		out.append(["md_dr_eyes_" + eyes, 17 + x, 14 + y, false])
	elif side and eyes != "":
		out.append(["md_side_eyes_" + eyes, 23 + x, 14 + y, false])
	out += over
	var head: Array = c.head[view]
	out.append([head[0], head[1] + x + p.get("gx", 0), head[2] + p.get("gat", y), false])
	var ghosts: Array = []
	for g in p.get("ghosts", []):
		var step: Vector2i = MD_TRAIL[view] * int(g[0])
		ghosts.append([out.duplicate(), step.x, step.y, false, g[1]])
	return ghosts + out


## The sword-arm layers of the front views. Back views mirror them and swap swords that point at the camera.
static func _swordsman(out: Dictionary) -> void:
	var step := ["md_legs_step", false]
	var step_r := ["md_legs_step", true]
	var crouch := ["md_legs_crouch", false]
	var stride := ["md_side_legs_stride", false]
	var lunge := ["md_side_legs_lunge", false]
	var side_crouch := ["md_side_legs_crouch", false]
	var poses := {}
	# Idle: breathing; the gat and the tassel settle a beat after the body.
	var idle := [{ "y": 0, "gat": 0 }, { "y": 1, "gat": 0 }, { "y": 1, "gat": 1, "knot": 1 }, { "y": 0, "gat": 1, "knot": 1 }]
	# Walk: contact, squash, pass, rise for each foot. The gat lags the bob, the hem and tassel swing late.
	var walk_y := [0, 1, 0, -1, 0, 1, 0, -1]
	var walk_gat := [-1, 0, 1, 0, -1, 0, 1, 0]
	var walk_legs := [step, step, ["md_legs_stand", false], ["md_legs_stand", false], step_r, step_r, ["md_legs_stand", false], ["md_legs_stand", false]]
	var walk_skirt := ["l1", "l1", "rest", "r1", "r1", "r1", "rest", "l1"]
	var walk_knot := [-1, -1, 0, 1, 1, 1, 0, -1]
	var side_legs := [stride, stride, ["md_side_legs_pass", false], ["md_side_legs_pass", false], stride, stride, ["md_side_legs_pass", false], ["md_side_legs_pass", false]]
	var side_skirt := ["l1", "l1", "l2", "l1", "l1", "l1", "l2", "l1"]
	var side_swing := [1, 1, 0, -1, -1, -1, 0, 1]
	for view in MD_VIEWS:
		var list := []
		for p in idle:
			list.append(p.merged({ "rest": true }))
		poses[view + "/idle"] = list
		list = []
		for i in 8:
			var p := { "y": walk_y[i], "gat": walk_gat[i], "rest": true }
			if view == "side":
				p.merge({ "legs": side_legs[i], "skirt": side_skirt[i], "rest": false,
					"arms": [["md_side_arm_rest", 10 + side_swing[i], 22, false]] })
			else:
				p.merge({ "legs": walk_legs[i], "skirt": walk_skirt[i], "knot": walk_knot[i] })
			list.append(p)
		poses[view + "/walk"] = list

	# Main attack: 0 lift, 1 wind-up held low (squash), 2 smear, 3 cut, 4 overshoot, 5 follow-through, 6 recover, 7 settle.
	var f_raise := ["md_arm_raise", 4, 11, false]
	var f_center := ["md_arm_center", 9, 21, false]
	var f_across := ["md_arm_across", 12, 21, false]
	var front_attack := [
		{ "y": 1, "gat": 0, "sheath": false, "arms": [["md_arm_raise", 5, 13, false]], "back": [["sw_diag_up", -3, 5, true]] },
		{ "y": 2, "gat": 1, "sheath": false, "skirt": "flare", "knot": -1, "arms": [["md_arm_raise", 3, 10, false]], "back": [["sw_diag_up", -5, 2, true]] },
		{ "y": 0, "gat": 2, "sheath": false, "skirt": "l1", "knot": -1, "legs": step, "arms": [f_center, ["sm_down", 4, 24, false]] },
		{ "y": 0, "gat": 1, "sheath": false, "skirt": "l2", "knot": 1, "legs": step, "arms": [f_across, ["sw_side", 26, 24, false]] },
		{ "y": 1, "gat": 0, "sheath": false, "skirt": "r1", "knot": 1, "legs": step, "arms": [["md_arm_across", 13, 22, false], ["sw_diag_down", 28, 25, false]] },
		{ "y": 1, "gat": 1, "sheath": false, "skirt": "r2", "knot": 1, "arms": [f_across, ["sw_diag_down", 27, 24, false]] },
		{ "y": 0, "gat": 1, "sheath": false, "skirt": "r1", "arms": [["sw_down_short", 15, 29, false], f_center] },
		{ "y": 0, "gat": -1, "rest": true },
	]
	# From behind, the wind-up sword is nearer the camera than the body and the cut points away (behind the body).
	var back_attack := [
		{ "y": 1, "gat": 0, "sheath": false, "arms": [_m(["md_arm_raise", 5, 13, false]), _m(["sw_diag_up", -3, 5, true])] },
		{ "y": 2, "gat": 1, "sheath": false, "skirt": "flare", "arms": [_m(["md_arm_raise", 3, 10, false]), _m(["sw_diag_up", -5, 2, true])] },
		{ "y": 0, "gat": 2, "sheath": false, "skirt": "r1", "legs": step, "arms": [_m(f_center)], "back": [["sm_up", 4, 10, false]] },
		{ "y": 0, "gat": 1, "sheath": false, "skirt": "r2", "legs": step, "arms": [_m(f_across), _m(["sw_side", 26, 24, false])] },
		{ "y": 1, "gat": 0, "sheath": false, "skirt": "l1", "legs": step, "arms": [_m(["md_arm_across", 13, 22, false]), _m(["sw_diag_down", 28, 25, false])] },
		{ "y": 1, "gat": 1, "sheath": false, "skirt": "l2", "arms": [_m(f_across), _m(["sw_diag_down", 27, 24, false])] },
		{ "y": 0, "gat": 1, "sheath": false, "skirt": "l1", "arms": [_m(f_center)], "back": [["sw_up_short", 20, 25, false]] },
		{ "y": 0, "gat": -1, "rest": true },
	]
	var side_attack := [
		{ "y": 1, "gat": 0, "sheath": false, "arms": [["md_side_arm_raise", 12, 14, false]], "back": [["sw_diag_up", 3, 5, true]] },
		{ "y": 2, "gat": 1, "sheath": false, "skirt": "r1", "arms": [["md_side_arm_raise", 10, 11, false]], "back": [["sw_diag_up", 1, 2, true]] },
		{ "y": 0, "gat": 2, "sheath": false, "skirt": "l1", "legs": stride, "arms": [["md_side_arm_high", 16, 16, false], ["sm_side", 25, 10, false]] },
		{ "y": 0, "gat": 1, "sheath": false, "skirt": "l2", "legs": stride, "arms": [["md_side_arm_fwd", 16, 21, false], ["sw_side", 31, 22, false]] },
		{ "y": 1, "gat": 0, "sheath": false, "skirt": "r1", "legs": stride, "arms": [["sw_diag_down", 26, 29, false], ["md_side_arm_low", 16, 21, false]] },
		{ "y": 1, "gat": 1, "sheath": false, "skirt": "r1", "arms": [["sw_diag_down", 26, 30, false], ["md_side_arm_low", 16, 22, false]] },
		{ "y": 0, "gat": 1, "sheath": false, "arms": [["sw_down_short", 26, 29, false], ["md_side_arm_low", 16, 21, false]] },
		{ "y": 0, "gat": -1, "rest": true },
	]
	# Iai dash: 0 crouch with the hand on the hilt (held), 1 launch, 2 dash with afterimages, 3 brake (squash), 4 recover.
	var f_out := [["sw_diag_down", -8, 23, true], ["md_arm_out", 1, 21, false]]
	var front_dash := [
		{ "y": 3, "gat": 2, "skirt": "flare", "knot": -1, "legs": crouch, "arms": [["md_arm_across", 12, 21, false]] },
		{ "y": 2, "gat": 3, "sheath": false, "legs": step, "arms": f_out, "ghosts": [[5, 0.35]] },
		{ "y": 2, "gat": 2, "sheath": false, "knot": 1, "legs": step, "arms": f_out, "ghosts": [[10, 0.18], [5, 0.38]] },
		{ "y": 3, "gat": 2, "sheath": false, "skirt": "flare", "knot": 1, "legs": crouch, "arms": f_out, "ghosts": [[4, 0.2]] },
		{ "y": 1, "gat": 3, "sheath": false, "knot": -1, "arms": f_out },
	]
	var b_out := f_out.map(func(l): return _m(l))
	var back_dash := [
		{ "y": 3, "gat": 2, "skirt": "flare", "legs": crouch, "arms": [_m(["md_arm_across", 12, 21, false])] },
		{ "y": 2, "gat": 3, "sheath": false, "legs": step, "arms": b_out, "ghosts": [[5, 0.35]] },
		{ "y": 2, "gat": 2, "sheath": false, "legs": step, "arms": b_out, "ghosts": [[10, 0.18], [5, 0.38]] },
		{ "y": 3, "gat": 2, "sheath": false, "skirt": "flare", "legs": crouch, "arms": b_out, "ghosts": [[4, 0.2]] },
		{ "y": 1, "gat": 3, "sheath": false, "arms": b_out },
	]
	var s_fwd := [["md_side_arm_fwd", 16, 21, false], ["sw_side", 30, 22, false]]
	var side_dash := [
		{ "y": 3, "gat": 2, "skirt": "r1", "legs": side_crouch, "arms": [["md_side_arm_low", 16, 21, false]] },
		{ "x": 2, "y": 2, "gat": 3, "gx": -2, "sheath": false, "skirt": "l2", "legs": lunge, "arms": s_fwd, "ghosts": [[5, 0.35]] },
		{ "x": 2, "y": 2, "gat": 2, "gx": -1, "sheath": false, "skirt": "l2", "legs": lunge, "arms": s_fwd, "ghosts": [[10, 0.18], [5, 0.38]] },
		{ "x": 3, "y": 3, "gat": 2, "gx": 1, "sheath": false, "skirt": "r1", "legs": lunge, "arms": s_fwd, "ghosts": [[4, 0.2]] },
		{ "x": 1, "y": 1, "gat": 2, "sheath": false, "skirt": "r1", "arms": [["sw_diag_down", 26, 29, false], ["md_side_arm_low", 16, 21, false]] },
	]
	# Dodge: drop, slide low with afterimages, rise with the gat a beat late, settle. No ball: he stays readable.
	var front_roll := [
		{ "y": 3, "gat": 1, "skirt": "flare", "legs": crouch, "rest": true },
		{ "y": 4, "gat": 2, "skirt": "flare", "legs": crouch, "rest": true, "knot": -1, "ghosts": [[5, 0.35]] },
		{ "y": 4, "gat": 4, "skirt": "flare", "legs": crouch, "rest": true, "knot": -1, "ghosts": [[12, 0.15], [6, 0.35]] },
		{ "y": 4, "gat": 4, "skirt": "flare", "legs": crouch, "rest": true, "ghosts": [[14, 0.12], [7, 0.3]] },
		{ "y": 1, "gat": 3, "skirt": "flare", "rest": true, "knot": 1, "ghosts": [[6, 0.15]] },
		{ "y": 0, "gat": 1, "rest": true, "knot": 1 },
	]
	var s_back := [["md_side_arm_back", 4, 21, false]]
	var side_roll := [
		{ "y": 3, "gat": 1, "skirt": "flare", "legs": side_crouch, "rest": true },
		{ "x": 2, "y": 4, "gat": 2, "gx": -1, "skirt": "l2", "legs": side_crouch, "arms": s_back, "ghosts": [[5, 0.35]] },
		{ "x": 3, "y": 4, "gat": 4, "gx": -1, "skirt": "l2", "legs": side_crouch, "arms": s_back, "ghosts": [[12, 0.15], [6, 0.35]] },
		{ "x": 3, "y": 4, "gat": 4, "skirt": "l2", "legs": side_crouch, "arms": s_back, "ghosts": [[14, 0.12], [7, 0.3]] },
		{ "x": 1, "y": 1, "gat": 3, "skirt": "r1", "rest": true, "ghosts": [[6, 0.15]] },
		{ "y": 0, "gat": 1, "skirt": "r1", "rest": true },
	]
	# Hit: squashed back with the gat popping up, stretched up, then the gat lands.
	var flung := [["md_arm_out", 1, 19, false], ["md_arm_out", 24, 19, true]]
	var flung_low := [["md_arm_out", 1, 20, false], ["md_arm_out", 24, 20, true]]
	var front_hit := [
		{ "y": 1, "gat": -1, "off": false, "skirt": "flare", "eyes": "hurt", "knot": 1, "arms": flung },
		{ "y": -1, "gat": -1, "off": false, "skirt": "r1", "eyes": "hurt", "knot": 1, "arms": flung_low },
		{ "y": 0, "gat": 1, "rest": true, "knot": -1 },
	]
	var side_hit := [
		{ "y": 1, "gat": -1, "skirt": "r1", "eyes": "hurt", "arms": s_back },
		{ "y": -1, "gat": -1, "skirt": "r1", "eyes": "hurt", "arms": [["md_side_arm_back", 4, 20, false]] },
		{ "y": 0, "gat": 1, "rest": true },
	]
	# Fall: stagger, knees with the head bowed (the gat sinks past the face), topple with a bounce, still.
	var front_fall := [
		{ "y": 2, "gat": 1, "off": false, "skirt": "l1", "eyes": "hurt", "legs": step, "arms": [["md_arm_out", 1, 22, false], ["md_arm_out", 24, 22, true]] },
		{ "y": 4, "gat": 7, "skirt": "flare", "eyes": "shut", "legs": crouch, "rest": true },
	]
	var side_fall := [
		{ "y": 2, "gat": 1, "skirt": "l1", "eyes": "hurt", "legs": stride, "arms": s_back },
		{ "y": 4, "gat": 7, "skirt": "r1", "eyes": "shut", "legs": side_crouch, "rest": true },
	]
	var family := { "down": "front", "diag_down": "front", "side": "side", "diag_up": "back", "up": "back" }
	var acts := {
		"attack": { "front": front_attack, "back": back_attack, "side": side_attack },
		"dash": { "front": front_dash, "back": back_dash, "side": side_dash },
		"roll": { "front": front_roll, "back": front_roll, "side": side_roll },
		"hit": { "front": front_hit, "back": front_hit, "side": side_hit },
		"fall": { "front": front_fall, "back": front_fall, "side": side_fall },
	}
	for view in MD_VIEWS:
		for act in acts:
			var list: Array = acts[act][family[view]]
			if view.begins_with("diag"):
				# The diagonals turn the body a step: the sword arm moves with the shoulders.
				var dx := 1 if view == "diag_down" else -1
				list = list.map(func(p): return p.merged({ "arms": _shift(p.get("arms", []), Vector2i(dx, 0)),
					"back": _shift(p.get("back", []), Vector2i(dx, 0)) }, true))
			poses[view + "/" + act] = list
	for key in poses:
		var view: String = key.split("/")[0]
		var act: String = key.split("/")[1]
		var big := act != "idle" and act != "walk"
		for i in poses[key].size():
			var layers := _md(view, poses[key][i])
			out["md_swordsman_%s_%s%d" % [view, act, i]] = { "size": MD_ACT_SIZE if big else MD_SIZE,
				"layers": _at(layers, MD_ACT_AT) if big else layers }
		if act == "fall":
			# Down flat: on his back unless he fell facing away. The gat bounces off and lands by his head.
			var body := "md_fallen_face_down" if view.ends_with("up") else "md_fallen"
			out["md_swordsman_%s_fall2" % view] = { "size": MD_ACT_SIZE, "layers": _at([[body, 0, 29, false], ["md_gat_ground", -6, 16, false]], MD_ACT_AT) }
			out["md_swordsman_%s_fall3" % view] = { "size": MD_ACT_SIZE, "layers": _at([[body, 0, 32, false], ["md_gat_ground", 0, 28, false]], MD_ACT_AT) }


## How long each dokkaebi frame stays up, in ticks of 1/60 s. The raised club holds long: it is the warning.
## Frame lengths for the archer and the dosa, in ticks of 1/60 s. idle, walk, roll, hit and fall match the swordsman.
## The archer holds the full draw and snaps the release; the dosa holds the incantation and the raised seal.
const AR_TIMING := {
	"idle": [18, 8, 18, 8], "walk": [5, 5, 5, 5, 5, 5, 5, 5],
	"attack": [5, 6, 8, 8, 2, 5, 6, 8], "skill": [8, 10, 2, 5, 8],
	"roll": [3, 3, 5, 5, 4, 6], "hit": [3, 6, 8], "fall": [6, 12, 4, 0],
}
const DO_TIMING := {
	"idle": [18, 8, 18, 8], "walk": [5, 5, 5, 5, 5, 5, 5, 5],
	"attack": [5, 9, 2, 3, 4, 6, 6, 8], "skill": [8, 10, 2, 6, 8],
	"roll": [3, 3, 5, 5, 4, 6], "hit": [3, 6, 8], "fall": [6, 12, 4, 0],
}


static func _layers_m(layers: Array) -> Array:
	return layers.map(func(l): return _m(l))


## Idle, walk, roll, hit and fall laid out like the swordsman's, from one character's parts. k names the legs
## (stand, step, crouch, side_stand, side_stride, side_pass, side_crouch) and arms: side_rest [part, x, y] that swings
## while walking, out (a flung arm on the left, mirrored for the right), side_back (thrown back from the side).
static func _common(k: Dictionary) -> Dictionary:
	var stand := [k.stand, false]
	var step := [k.step, false]
	var crouch := [k.crouch, false]
	var s_stride := [k.side_stride, false]
	var s_pass := [k.side_pass, false]
	var s_crouch := [k.side_crouch, false]
	var walk_y := [0, 1, 0, -1, 0, 1, 0, -1]
	var walk_gat := [-1, 0, 1, 0, -1, 0, 1, 0]
	var walk_legs := [step, step, stand, stand, [k.step, true], [k.step, true], stand, stand]
	var walk_skirt := ["l1", "l1", "rest", "r1", "r1", "r1", "rest", "l1"]
	var walk_knot := [-1, -1, 0, 1, 1, 1, 0, -1]
	var side_legs := [s_stride, s_stride, s_pass, s_pass, s_stride, s_stride, s_pass, s_pass]
	var side_skirt := ["l1", "l1", "l2", "l1", "l1", "l1", "l2", "l1"]
	var side_swing := [1, 1, 0, -1, -1, -1, 0, 1]
	var idle := [{ "y": 0, "gat": 0 }, { "y": 1, "gat": 0 }, { "y": 1, "gat": 1, "knot": 1 }, { "y": 0, "gat": 1, "knot": 1 }]
	var front := { "idle": idle.map(func(p): return p.merged({ "rest": true })), "walk": [] }
	var side := { "idle": front.idle, "walk": [] }
	for i in 8:
		front.walk.append({ "y": walk_y[i], "gat": walk_gat[i], "rest": true, "legs": walk_legs[i], "skirt": walk_skirt[i], "knot": walk_knot[i] })
		var r: Array = k.side_rest
		side.walk.append({ "y": walk_y[i], "gat": walk_gat[i], "legs": side_legs[i], "skirt": side_skirt[i],
			"arms": [[r[0], r[1] + side_swing[i], r[2], false]] })
	var o: Array = k.out
	var flung := func(dy: int) -> Array: return [[o[0], o[1], o[2] + dy, false], _m([o[0], o[1], o[2] + dy, false])]
	var b: Array = k.side_back
	var s_back := [[b[0], b[1], b[2], false]]
	front.roll = [
		{ "y": 3, "gat": 1, "skirt": "flare", "legs": crouch, "rest": true },
		{ "y": 4, "gat": 2, "skirt": "flare", "legs": crouch, "rest": true, "knot": -1, "ghosts": [[5, 0.35]] },
		{ "y": 4, "gat": 4, "skirt": "flare", "legs": crouch, "rest": true, "knot": -1, "ghosts": [[12, 0.15], [6, 0.35]] },
		{ "y": 4, "gat": 4, "skirt": "flare", "legs": crouch, "rest": true, "ghosts": [[14, 0.12], [7, 0.3]] },
		{ "y": 1, "gat": 3, "skirt": "flare", "rest": true, "knot": 1, "ghosts": [[6, 0.15]] },
		{ "y": 0, "gat": 1, "rest": true, "knot": 1 },
	]
	side.roll = [
		{ "y": 3, "gat": 1, "skirt": "flare", "legs": s_crouch, "rest": true },
		{ "x": 2, "y": 4, "gat": 2, "gx": -1, "skirt": "l2", "legs": s_crouch, "arms": s_back, "ghosts": [[5, 0.35]] },
		{ "x": 3, "y": 4, "gat": 4, "gx": -1, "skirt": "l2", "legs": s_crouch, "arms": s_back, "ghosts": [[12, 0.15], [6, 0.35]] },
		{ "x": 3, "y": 4, "gat": 4, "skirt": "l2", "legs": s_crouch, "arms": s_back, "ghosts": [[14, 0.12], [7, 0.3]] },
		{ "x": 1, "y": 1, "gat": 3, "skirt": "r1", "rest": true, "ghosts": [[6, 0.15]] },
		{ "y": 0, "gat": 1, "skirt": "r1", "rest": true },
	]
	front.hit = [
		{ "y": 1, "gat": -1, "off": false, "skirt": "flare", "eyes": "hurt", "knot": 1, "arms": flung.call(0) },
		{ "y": -1, "gat": -1, "off": false, "skirt": "r1", "eyes": "hurt", "knot": 1, "arms": flung.call(1) },
		{ "y": 0, "gat": 1, "rest": true, "knot": -1 },
	]
	side.hit = [
		{ "y": 1, "gat": -1, "skirt": "r1", "eyes": "hurt", "arms": s_back },
		{ "y": -1, "gat": -1, "skirt": "r1", "eyes": "hurt", "arms": [[b[0], b[1], b[2] - 1, false]] },
		{ "y": 0, "gat": 1, "rest": true },
	]
	front.fall = [
		{ "y": 2, "gat": 1, "off": false, "skirt": "l1", "eyes": "hurt", "legs": step, "arms": flung.call(3) },
		{ "y": 4, "gat": 6, "skirt": "flare", "eyes": "shut", "legs": crouch, "rest": true },
	]
	side.fall = [
		{ "y": 2, "gat": 1, "skirt": "l1", "eyes": "hurt", "legs": s_stride, "arms": s_back },
		{ "y": 4, "gat": 6, "skirt": "r1", "eyes": "shut", "legs": s_crouch, "rest": true },
	]
	return { "front": front, "side": side }


## Lays out every view of one character's motions as frames named <prefix>_<view>_<motion><n>. acts maps a motion to
## { front, back, side } pose lists (back defaults to front); fallen names the lying parts [on the back, on the face].
static func _character(out: Dictionary, c: Dictionary, prefix: String, acts: Dictionary, fallen: Array, head_ground: String) -> void:
	for view in MD_VIEWS:
		var fam := "side" if view == "side" else ("back" if view.ends_with("up") else "front")
		for act in acts:
			var list: Array = acts[act].get(fam, acts[act].front)
			if view.begins_with("diag"):
				var dx := 1 if view == "diag_down" else -1
				list = list.map(func(p): return p.merged({ "arms": _shift(p.get("arms", []), Vector2i(dx, 0)),
					"back": _shift(p.get("back", []), Vector2i(dx, 0)) }, true))
			var big: bool = act != "idle" and act != "walk"
			for i in list.size():
				var layers := _pose(c, view, list[i])
				out["%s_%s_%s%d" % [prefix, view, act, i]] = { "size": MD_ACT_SIZE if big else MD_SIZE,
					"layers": _at(layers, MD_ACT_AT) if big else layers }
		var body: String = fallen[1] if view.ends_with("up") else fallen[0]
		var ground := [] if head_ground == "" else [[head_ground, -6, 16, false]]
		out["%s_%s_fall2" % [prefix, view]] = { "size": MD_ACT_SIZE, "layers": _at([[body, 0, 29, false]] + ground, MD_ACT_AT) }
		ground = [] if head_ground == "" else [[head_ground, 0, 28, false]]
		out["%s_%s_fall3" % [prefix, view]] = { "size": MD_ACT_SIZE, "layers": _at([[body, 0, 32, false]] + ground, MD_ACT_AT) }


static func _archer(out: Dictionary) -> void:
	var common := _common({ "stand": "ar_legs_stand", "step": "ar_legs_step", "crouch": "ar_legs_crouch",
		"side_stride": "ar_side_legs_stride", "side_pass": "ar_side_legs_pass", "side_crouch": "ar_side_legs_crouch",
		"side_rest": ["ar_side_arm_rest", 16, 21], "out": ["ar_arm_release", 2, 19], "side_back": ["ar_side_arm_release", 7, 20] })
	var step := ["ar_legs_step", false]
	var crouch := ["ar_legs_crouch", false]
	# Front (aiming at the camera): the bow is edge-on in the far fist; the near hand draws back to the cheek.
	var bow := [["ar_bow_edge", 21, 15, false], ["ar_arm_bow", 21, 21, false]]
	var recoil := [["ar_bow_edge", 22, 14, false], ["ar_arm_bow", 22, 21, false]]
	# Pyeonjeon: 0 reach for an arrow, 1 nock, 2 draw (squash), 3 full draw held, 4 release (snap), 5 follow-through,
	# 6 lower, 7 settle.
	var f_attack := [
		{ "y": 1, "gat": 0, "arms": [["ar_arm_reach", 7, 14, false]] },
		{ "y": 1, "gat": 1, "sheath": false, "off": false, "arms": bow + [["ar_arm_draw", 8, 15, false]] },
		{ "y": 2, "gat": 1, "sheath": false, "off": false, "skirt": "flare", "arms": bow + [["ar_arm_draw", 6, 14, false]] },
		{ "y": 1, "gat": 2, "sheath": false, "off": false, "arms": bow + [["ar_arm_draw", 5, 13, false]] },
		{ "y": 0, "gat": 2, "sheath": false, "off": false, "skirt": "l1", "legs": step, "arms": recoil + [["ar_arm_release", 2, 21, false]] },
		{ "y": 1, "gat": 0, "sheath": false, "off": false, "skirt": "r1", "legs": step, "arms": recoil + [["ar_arm_release", 2, 22, false]] },
		{ "y": 0, "gat": 1, "rest": true },
		{ "y": 0, "gat": -1, "rest": true },
	]
	# From behind the bow points away, hidden by the body but for its tips; the drawing elbow shows.
	var b_bow := [_m(["ar_bow_edge", 21, 15, false]), _m(["ar_arm_bow", 21, 21, false])]
	var b_attack := [
		{ "y": 1, "gat": 0, "arms": [_m(["ar_arm_reach", 7, 14, false])] },
		{ "y": 1, "gat": 1, "sheath": false, "off": false, "back": b_bow, "arms": [_m(["ar_arm_draw", 8, 15, false])] },
		{ "y": 2, "gat": 1, "sheath": false, "off": false, "skirt": "flare", "back": b_bow, "arms": [_m(["ar_arm_draw", 6, 14, false])] },
		{ "y": 1, "gat": 2, "sheath": false, "off": false, "back": b_bow, "arms": [_m(["ar_arm_draw", 5, 13, false])] },
		{ "y": 0, "gat": 2, "sheath": false, "off": false, "skirt": "r1", "legs": step, "back": b_bow, "arms": [_m(["ar_arm_release", 2, 21, false])] },
		{ "y": 1, "gat": 0, "sheath": false, "off": false, "skirt": "l1", "legs": step, "back": b_bow, "arms": [_m(["ar_arm_release", 2, 22, false])] },
		{ "y": 0, "gat": 1, "rest": true },
		{ "y": 0, "gat": -1, "rest": true },
	]
	# Side: the far arm holds the bow out at eye height, the arrow runs from the cheek past the grip.
	var s_bow := [["ar_bow", 25, 6, false], ["ar_side_arm_bow", 18, 18, false]]
	var s_drawn := [["ar_bow_drawn", 21, 7, false], ["ar_side_arm_bow", 18, 18, false]]
	var stride := ["ar_side_legs_stride", false]
	var s_attack := [
		{ "y": 1, "gat": 0, "arms": [["ar_side_arm_reach", 13, 15, false]] },
		{ "y": 1, "gat": 1, "sheath": false, "back": s_bow, "arms": [["ar_arrow", 24, 18, false], ["ar_side_arm_draw", 14, 18, false]] },
		{ "y": 2, "gat": 1, "sheath": false, "skirt": "r1", "legs": stride, "back": s_drawn, "arms": [["ar_arrow", 22, 18, false], ["ar_side_arm_draw", 12, 18, false]] },
		{ "y": 1, "gat": 2, "sheath": false, "legs": stride, "back": s_drawn, "arms": [["ar_arrow", 21, 18, false], ["ar_side_arm_draw", 11, 18, false]] },
		{ "y": 0, "gat": 2, "sheath": false, "skirt": "l1", "legs": stride, "back": s_bow, "arms": [["ar_side_arm_release", 7, 20, false]] },
		{ "y": 1, "gat": 0, "sheath": false, "skirt": "r1", "legs": stride, "back": s_bow, "arms": [["ar_side_arm_release", 7, 21, false]] },
		{ "y": 0, "gat": 1, "rest": true },
		{ "y": 0, "gat": -1, "rest": true },
	]
	# Arrow rain: 0 crouch for an arrow, 1 bow raised to the sky and drawn (held), 2 release (stretch), 3 follow-through
	# (squash), 4 recover.
	var f_up := [["ar_bow_edge", 24, 3, false], ["ar_arm_up", 24, 12, false]]
	var f_skill := [
		{ "y": 3, "gat": 2, "skirt": "flare", "legs": crouch, "arms": [["ar_arm_reach", 7, 14, false]] },
		{ "y": -1, "gat": 0, "sheath": false, "off": false, "arms": f_up + [["ar_arm_draw", 5, 13, false]] },
		{ "y": -1, "gat": -1, "sheath": false, "off": false, "skirt": "l1", "arms": f_up + [["ar_arm_release", 2, 20, false]] },
		{ "y": 2, "gat": -1, "sheath": false, "off": false, "skirt": "flare", "legs": step, "arms": f_up + [["ar_arm_release", 2, 22, false]] },
		{ "y": 0, "gat": 1, "rest": true },
	]
	var b_up := [_m(["ar_bow_edge", 24, 3, false]), _m(["ar_arm_up", 24, 12, false])]
	var b_skill := [
		{ "y": 3, "gat": 2, "skirt": "flare", "legs": crouch, "arms": [_m(["ar_arm_reach", 7, 14, false])] },
		{ "y": -1, "gat": 0, "sheath": false, "off": false, "arms": b_up + [_m(["ar_arm_draw", 5, 13, false])] },
		{ "y": -1, "gat": -1, "sheath": false, "off": false, "skirt": "r1", "arms": b_up + [_m(["ar_arm_release", 2, 20, false])] },
		{ "y": 2, "gat": -1, "sheath": false, "off": false, "skirt": "flare", "legs": step, "arms": b_up + [_m(["ar_arm_release", 2, 22, false])] },
		{ "y": 0, "gat": 1, "rest": true },
	]
	var s_up := [["ar_bow_up", 19, 3, false], ["ar_side_arm_up", 18, 12, false]]
	var s_skill := [
		{ "y": 3, "gat": 2, "skirt": "flare", "legs": ["ar_side_legs_crouch", false], "arms": [["ar_side_arm_reach", 13, 15, false]] },
		{ "y": -1, "gat": 0, "sheath": false, "skirt": "r1", "back": s_up, "arms": [["ar_arrow_up", 20, 12, false], ["ar_side_arm_draw", 11, 18, false]] },
		{ "y": -1, "gat": -1, "sheath": false, "skirt": "l1", "back": s_up, "arms": [["ar_side_arm_release", 7, 19, false]] },
		{ "y": 2, "gat": -1, "sheath": false, "skirt": "l2", "legs": stride, "back": s_up, "arms": [["ar_side_arm_release", 7, 21, false]] },
		{ "y": 0, "gat": 1, "rest": true },
	]
	var acts := {
		"idle": { "front": common.front.idle, "side": common.side.idle },
		"walk": { "front": common.front.walk, "side": common.side.walk },
		"attack": { "front": f_attack, "back": b_attack, "side": s_attack },
		"skill": { "front": f_skill, "back": b_skill, "side": s_skill },
		"roll": { "front": common.front.roll, "side": common.side.roll },
		"hit": { "front": common.front.hit, "side": common.side.hit },
		"fall": { "front": common.front.fall, "side": common.side.fall },
	}
	_character(out, AR_PARTS, "ar", acts, ["ar_fallen", "ar_fallen_face_down"], "")


static func _dosa(out: Dictionary) -> void:
	var common := _common({ "stand": "do_feet_stand", "step": "do_feet_step", "crouch": "do_feet_stand",
		"side_stride": "do_side_feet_stride", "side_pass": "do_side_feet_stand", "side_crouch": "do_side_feet_stand",
		"side_rest": ["do_side_arm_rest", 10, 22], "out": ["do_arm_out", 1, 19], "side_back": ["do_side_arm_back", 4, 21] })
	var feet := ["do_feet_step", false]
	# Talisman throw on the swordsman's beats: 0 a talisman drawn from the sleeve, 1 raised to the face and held (the
	# incantation), 2 smear, 3 thrown, 4 overshoot, 5 the sleeve swings through, 6 recover, 7 settle.
	var f_center := ["do_arm_center", 9, 21, false]
	var f_across := ["do_arm_across", 12, 21, false]
	var f_attack := [
		{ "y": 1, "gat": 0, "arms": [["do_charm", 5, 8, false], ["do_arm_raise", 5, 13, false]] },
		{ "y": 2, "gat": 1, "skirt": "flare", "knot": -1, "arms": [["do_charm", 3, 5, false], ["do_arm_raise", 3, 10, false]] },
		{ "y": 0, "gat": 2, "skirt": "l1", "knot": -1, "legs": feet, "arms": [f_center, ["sm_down", 4, 24, false]] },
		{ "y": 0, "gat": 1, "skirt": "l2", "knot": 1, "legs": feet, "arms": [f_across] },
		{ "y": 1, "gat": 0, "skirt": "r1", "knot": 1, "legs": feet, "arms": [["do_arm_across", 13, 22, false]] },
		{ "y": 1, "gat": 1, "skirt": "r2", "knot": 1, "arms": [f_across] },
		{ "y": 0, "gat": 1, "skirt": "r1", "arms": [f_center] },
		{ "y": 0, "gat": -1, "rest": true },
	]
	var b_attack := [
		{ "y": 1, "gat": 0, "arms": [_m(["do_charm", 5, 8, false]), _m(["do_arm_raise", 5, 13, false])] },
		{ "y": 2, "gat": 1, "skirt": "flare", "arms": [_m(["do_charm", 3, 5, false]), _m(["do_arm_raise", 3, 10, false])] },
		{ "y": 0, "gat": 2, "skirt": "r1", "legs": feet, "arms": [_m(f_center)], "back": [["sm_up", 4, 10, false]] },
		{ "y": 0, "gat": 1, "skirt": "r2", "legs": feet, "arms": [_m(f_across)] },
		{ "y": 1, "gat": 0, "skirt": "l1", "legs": feet, "arms": [_m(["do_arm_across", 13, 22, false])] },
		{ "y": 1, "gat": 1, "skirt": "l2", "arms": [_m(f_across)] },
		{ "y": 0, "gat": 1, "skirt": "l1", "arms": [_m(f_center)] },
		{ "y": 0, "gat": -1, "rest": true },
	]
	var stride := ["do_side_feet_stride", false]
	var s_attack := [
		{ "y": 1, "gat": 0, "arms": [["do_charm", 12, 8, false], ["do_side_arm_raise", 12, 14, false]] },
		{ "y": 2, "gat": 1, "skirt": "r1", "arms": [["do_charm", 10, 5, false], ["do_side_arm_raise", 10, 11, false]] },
		{ "y": 0, "gat": 2, "skirt": "l1", "legs": stride, "arms": [["do_side_arm_high", 16, 16, false], ["sm_side", 25, 10, false]] },
		{ "y": 0, "gat": 1, "skirt": "l2", "legs": stride, "arms": [["do_side_arm_fwd", 16, 21, false]] },
		{ "y": 1, "gat": 0, "skirt": "r1", "legs": stride, "arms": [["do_side_arm_low", 16, 21, false]] },
		{ "y": 1, "gat": 1, "skirt": "r1", "arms": [["do_side_arm_low", 16, 22, false]] },
		{ "y": 0, "gat": 1, "arms": [["do_side_arm_low", 16, 21, false]] },
		{ "y": 0, "gat": -1, "rest": true },
	]
	# Seal: 0 gather (squash), 1 both arms up with a fan of talismans (held: the warning), 2 slammed down (smear),
	# 3 held low while the seal spreads, 4 rise.
	var both := func(l: Array) -> Array: return [l, _m(l)]
	var f_skill := [
		{ "y": 3, "gat": 2, "off": false, "skirt": "flare", "arms": both.call(["do_arm_center", 9, 21, false]) },
		{ "y": -1, "gat": 0, "off": false, "knot": -1, "arms": [["do_charms_fan", 14, -1, false]] + both.call(["do_arm_raise", 4, 11, false]) },
		{ "y": 3, "gat": 0, "off": false, "skirt": "flare", "knot": 1, "arms": both.call(["do_arm_out", 1, 24, false]) + [["sm_down", 4, 28, false]] },
		{ "y": 2, "gat": 3, "off": false, "skirt": "flare", "knot": 1, "arms": both.call(["do_arm_out", 1, 23, false]) },
		{ "y": 1, "gat": 2, "rest": true },
	]
	var s_skill := [
		{ "y": 3, "gat": 2, "skirt": "flare", "arms": [["do_side_arm_low", 16, 21, false]] },
		{ "y": -1, "gat": 0, "skirt": "r1", "arms": [["do_charms_fan", 6, 1, false], ["do_side_arm_raise", 10, 11, false]] },
		{ "y": 3, "gat": 0, "skirt": "flare", "arms": [["do_side_arm_low", 16, 23, false], ["sm_side", 25, 14, false]] },
		{ "y": 2, "gat": 3, "skirt": "flare", "arms": [["do_side_arm_low", 16, 22, false]] },
		{ "y": 1, "gat": 2, "rest": true },
	]
	var acts := {
		"idle": { "front": common.front.idle, "side": common.side.idle },
		"walk": { "front": common.front.walk, "side": common.side.walk },
		"attack": { "front": f_attack, "back": b_attack, "side": s_attack },
		"skill": { "front": f_skill, "side": s_skill },
		"roll": { "front": common.front.roll, "side": common.side.roll },
		"hit": { "front": common.front.hit, "side": common.side.hit },
		"fall": { "front": common.front.fall, "side": common.side.fall },
	}
	_character(out, DO_PARTS, "do", acts, ["do_fallen", "do_fallen_face_down"], "do_hat_ground")


const DOK_TIMING := {
	"idle": [16, 8, 16, 8],
	"walk": [5, 5, 5, 5, 5, 5, 5, 5],
	"attack": [8, 14, 2, 6, 5, 8],
}


## A layer mirrored across the 32-wide dokkaebi (the club hand swaps sides from behind).
static func _dm(l: Array) -> Array:
	return [l[0], 32 - l[1] - _width(l[0]), l[2], not l[3]]


## One dokkaebi pose. Keys of p: y body drop, a the arms' and club's own drop (a beat behind the body), legs
## [part, flip], hold layers for the arms and club (body-relative, moved by a), back the same drawn under the body.
static func _dok(view: String, p: Dictionary) -> Array:
	var y: int = p.get("y", 0)
	var a: int = p.get("a", y)
	var side := view == "side"
	var rest: Array = { "down": [["dok_arm_l", 3, 21, false], ["dok_arm_r", 25, 21, false], ["dok_club", 1, 14, false]],
		"up": [["dok_arm_l", 3, 21, false], ["dok_arm_r", 25, 21, false], ["dok_club", 25, 14, true]],
		"side": [["dok_club", 19, 16, false], ["dok_side_arm_fwd", 13, 20, false]] }[view]
	var legs: Array = p.get("legs", ["dok_side_legs_stand" if side else "dok_legs_stand", false])
	return _shift(p.get("back", []), Vector2i(0, a)) + [[legs[0], 0, 27, legs[1]], ["dok_" + view, 0, y, false]] \
		+ _shift(p.get("hold", rest), Vector2i(0, a))


static func _dokkaebi(out: Dictionary) -> void:
	# Kept as the first sample's name; the same picture as dokkaebi_down_idle0.
	out["dokkaebi_down"] = { "size": DOK_SIZE, "layers": _dok("down", {}) }
	var step := ["dok_legs_step", false]
	var step_r := ["dok_legs_step", true]
	var stand := ["dok_legs_stand", false]
	var stride := ["dok_side_legs_stride", false]
	var passing := ["dok_side_legs_pass", false]
	var poses := {}
	# Idle: a breath, the arms and club settling a beat later. Walk: squash on contact, rise on the pass, arms lagging.
	var walk_y := [0, 1, 0, -1, 0, 1, 0, -1]
	var walk_a := [-1, 0, 1, 0, -1, 0, 1, 0]
	for view in ["down", "side", "up"]:
		poses[view + "/idle"] = [{ "y": 0, "a": 0 }, { "y": 1, "a": 0 }, { "y": 1, "a": 1 }, { "y": 0, "a": 1 }]
		var legs := [stride, stride, passing, passing, stride, stride, passing, passing] if view == "side" \
			else [step, step, stand, stand, step_r, step_r, stand, stand]
		var list := []
		for i in 8:
			list.append({ "y": walk_y[i], "a": walk_a[i], "legs": legs[i] })
		poses[view + "/walk"] = list
	# Club swing: 0 lift, 1 raised and held (the warning), 2 smear, 3 smash (squash), 4 bounce, 5 recover.
	var right := ["dok_arm_r", 25, 21, false]
	var down_attack := [
		{ "y": 1, "a": 1, "hold": [right, ["dok_club", 1, 6, false], ["dok_arm_l_up", 2, 15, false]] },
		{ "y": -1, "a": -1, "hold": [right, ["dok_club", 1, 2, false], ["dok_arm_l_up", 2, 11, false]] },
		{ "y": 1, "a": 0, "hold": [right, ["dok_smear_down", 2, 9, false], ["dok_arm_l_fwd", 3, 20, false]] },
		{ "y": 2, "a": 2, "legs": step, "hold": [right, ["dok_club_down", 6, 20, false], ["dok_arm_l_fwd", 3, 20, false]] },
		{ "y": 1, "a": 0, "legs": step, "hold": [right, ["dok_club_down", 6, 19, false], ["dok_arm_l_fwd", 3, 20, false]] },
		{ "y": 0, "a": 1, "hold": [["dok_arm_l", 3, 21, false], right, ["dok_club", 1, 15, false]] },
	]
	var left := ["dok_arm_l", 3, 21, false]
	var up_attack := [
		{ "y": 1, "a": 1, "hold": [left, _dm(["dok_club", 1, 6, false]), _dm(["dok_arm_l_up", 2, 15, false])] },
		{ "y": -1, "a": -1, "hold": [left, _dm(["dok_club", 1, 2, false]), _dm(["dok_arm_l_up", 2, 11, false])] },
		{ "y": 1, "a": 0, "hold": [left, _dm(["dok_arm_l_fwd", 3, 20, false])], "back": [_dm(["dok_smear_down", 2, 9, false])] },
		{ "y": 2, "a": 2, "legs": step, "hold": [left, _dm(["dok_arm_l_fwd", 3, 20, false])], "back": [_dm(["dok_club_down", 6, 18, false])] },
		{ "y": 1, "a": 0, "legs": step, "hold": [left, _dm(["dok_arm_l_fwd", 3, 20, false])], "back": [_dm(["dok_club_down", 6, 16, false])] },
		{ "y": 0, "a": 1, "hold": [left, ["dok_arm_r", 25, 21, false], _dm(["dok_club", 1, 15, false])] },
	]
	var side_attack := [
		{ "y": 1, "a": 1, "hold": [["dok_club", 12, 6, false], ["dok_side_arm_up", 13, 15, false]] },
		{ "y": -1, "a": -1, "hold": [["dok_club", 10, 2, false], ["dok_side_arm_up", 11, 12, false]] },
		{ "y": 1, "a": 0, "hold": [["dok_smear_side", 15, 5, false], ["dok_side_arm_fwd", 13, 20, false]] },
		{ "y": 2, "a": 2, "legs": stride, "hold": [["dok_club_down", 21, 19, false], ["dok_side_arm_fwd", 13, 20, false]] },
		{ "y": 1, "a": 0, "legs": stride, "hold": [["dok_club_down", 21, 17, false], ["dok_side_arm_fwd", 13, 20, false]] },
		{ "y": 0, "a": 1, "hold": [["dok_club", 19, 17, false], ["dok_side_arm_fwd", 13, 20, false]] },
	]
	poses["down/attack"] = down_attack
	poses["up/attack"] = up_attack
	poses["side/attack"] = side_attack
	for key in poses:
		var view: String = key.split("/")[0]
		for i in poses[key].size():
			out["dokkaebi_%s_%s%d" % [view, key.split("/")[1], i]] = { "size": DOK_SIZE, "layers": _dok(view, poses[key][i]) }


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


## A layer whose part is itself a list of layers is an afterimage: that whole pose, see-through by layer[4].
static func _compose(frame: Dictionary) -> Image:
	var size: Vector2i = frame.size
	var img := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	for layer in frame.layers:
		var part: Image
		if layer[0] is Array:
			part = _compose({ "size": size, "layers": layer[0] })
			_fade(part, layer[4])
		else:
			part = image(layer[0])
		if layer[3]:
			part.flip_x()
		img.blend_rect(part, Rect2i(Vector2i.ZERO, part.get_size()), Vector2i(layer[1], layer[2]))
	return img


static func _fade(img: Image, alpha: float) -> void:
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.0:
				c.a *= alpha
				img.set_pixel(x, y, c)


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
		out += _layer_problems(name, all[name].size, all[name].layers)
	return out


static func _layer_problems(name: String, size: Vector2i, layers: Array) -> Array:
	var out := []
	for layer in layers:
		if layer[0] is Array:
			out += _layer_problems(name + " afterimage", size, layer[0])
			continue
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
