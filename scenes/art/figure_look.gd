class_name FigureLook
extends RefCounted
## Who one seat is drawn as (#878), from the seat alone, so the crew are people of 1912 and
## no two the same — the Unity port's FigureLook, on this game's seat colours: which body
## (a man of middling build, a heavy man, a slight youth, a broad stoker; a woman of
## middling build, a fuller one, a slender one); a man as a deckhand in a collarless shirt
## under a waistcoat or braces and a flat cap, a second-class passenger in a jacket over a
## collar and tie, or a first-class one in a dark three-piece suit and a bowler or none; a
## woman in a blouse and a long skirt, in a hat or with her hair put up; a young, a grown or
## an old skin; the hair; and the seat's colour, which the coat, the shirt or the blouse is
## dyed. Nothing of it is the sim's: every figure fills the one body the sim has.
##
## A part of the clothes Figure tints is drawn in a weave about a linear grey (GREY): its
## tint is the colour wanted over that grey (over()).

enum Body { MAN, WOMAN, STOUT, SLIGHT, BROAD, FULLER, SLENDER }

## Each Body's file under assets/characters/figures.
const FILES: Array[String] = ["person", "woman", "stout", "slight", "broad", "fuller", "slender"]
const GREY := 0.5
## How many seats before a body comes round again: as many as a ship has at most.
const ROUND := 16
## Who each of sixteen seats is: of any eight in a row two or three women of two builds or
## three, a heavy man and a slight one, the rest of middling build or broad.
const WHO: Array[Body] = [
	Body.MAN,
	Body.WOMAN,
	Body.STOUT,
	Body.SLIGHT,
	Body.SLENDER,
	Body.BROAD,
	Body.MAN,
	Body.STOUT,
	Body.FULLER,
	Body.SLIGHT,
	Body.BROAD,
	Body.WOMAN,
	Body.STOUT,
	Body.SLIGHT,
	Body.SLENDER,
	Body.MAN,
]
## A man's outfits, by their mesh's name in his file.
const OUTFITS: Array[String] = ["Hand", "Jacket", "Suit"]
## What an outfit is buttoned up with, each a mesh named for the outfit and the piece
## (HandFront, SuitCollar). The hand's waistcoat is worn only by some.
const PIECES: Array[String] = ["Front", "Band", "Collar", "Tie", "Waistcoat", "Cuffs"]
## A man's heads of hair, each a mesh of his file, and the same cut under a cap (CAPPED).
const HAIR_STYLES: Array[String] = ["Hair", "HairCrop", "HairSlick", BALD]
const BALD := "Bald"
const CAPPED := "Capped"
const VESTED := "Vested"
## The blend shapes a face may take (the port's tools/figures/person.py, FACES), in groups
## of which a seat takes one or none, each FACE_WEIGHT of the way.
const FACES: Array[Array] = [
	["JawWide", "JawNarrow"],
	["NoseLong", "NoseBroad", "NoseSmall"],
	["CheekBones", "Gaunt", "Jowls"],
	["ChinOut"],
]
const FACE_WEIGHT := 0.6
## By seat as WHO: each man's head of hair (HAIR_STYLES), and who wears a moustache.
const HEADS: Array[int] = [2, 0, 1, 0, 0, 3, 1, 2, 0, 3, 2, 0, 3, 0, 0, 1]
const WHISKERED: Array[bool] = [
	true,
	false,
	true,
	false,
	false,
	true,
	true,
	false,
	true,
	true,
	true,
	false,
	true,
	true,
	false,
	false
]
const HAIRS: Array[Color] = [
	Color(0.20, 0.13, 0.08),
	Color(0.48, 0.47, 0.45),
	Color(0.50, 0.38, 0.20),
	Color(0.07, 0.06, 0.05),
	Color(0.30, 0.19, 0.10),
	Color(0.62, 0.61, 0.58),
	Color(0.42, 0.20, 0.10),
	Color(0.13, 0.10, 0.08),
]
const TROUSERS: Array[Color] = [
	Color(0.16, 0.15, 0.14),
	Color(0.26, 0.22, 0.17),
	Color(0.20, 0.20, 0.22),
	Color(0.30, 0.27, 0.22)
]
## A shirt under a jacket: bleached cotton, unbleached, a blue-grey flannel, a twill's grey.
const SHIRTS: Array[Color] = [
	Color(0.80, 0.79, 0.75),
	Color(0.74, 0.69, 0.58),
	Color(0.52, 0.56, 0.60),
	Color(0.62, 0.61, 0.58)
]
## Felt: a black, a brown, a navy, a dove grey.
const FELTS: Array[Color] = [
	Color(0.06, 0.055, 0.05),
	Color(0.22, 0.15, 0.10),
	Color(0.10, 0.12, 0.20),
	Color(0.40, 0.39, 0.37)
]
## A working man's waistcoat: a brown, a charcoal, a navy, a moleskin.
const WAISTCOATS: Array[Color] = [
	Color(0.22, 0.15, 0.10),
	Color(0.20, 0.20, 0.21),
	Color(0.11, 0.13, 0.22),
	Color(0.30, 0.26, 0.20)
]
## A second-class man's tie: a maroon, a navy, a black, a bottle green.
const TIES: Array[Color] = [
	Color(0.20, 0.05, 0.06),
	Color(0.06, 0.08, 0.18),
	Color(0.03, 0.03, 0.03),
	Color(0.05, 0.13, 0.08)
]
## By colour: the skin (0 young, 1 grown, 2 old), a cap or hat, and a hand's waistcoat.
const SKINS: Array[int] = [1, 2, 0, 0, 1, 2, 1, 0]
const CAPS: Array[bool] = [true, true, false, false, false, true, true, true]
const VESTS: Array[bool] = [true, false, false, false, false, false, true, false]
## How tall each stands, as a share of the sim's body: nobody taller, a woman of 1912 some
## 8 cm under a man.
const HEIGHTS: Array[float] = [1.0, 0.975, 0.99, 0.965, 1.0, 0.98, 0.97, 0.99]
const WOMENS: Array[float] = [0.94, 0.93, 0.955, 0.945, 0.935, 0.95, 0.94, 0.93]
## How far a seat's colour is drawn toward its own grey, and darkened, as a wool's dye is
## duller than paint; a suit is darker again.
const DULL := 0.3
const DYE := 0.8
const SUIT_DARK := 0.55

var body: Body
var is_woman: bool
## The mesh of its clothes, and of what is on its feet.
var outfit: String
var feet: String
var cap: bool
var braces: bool
var waistcoat: bool
## Which skin map: skin_young, _middle or _old, a woman's skin_woman_ the same.
var skin: String
var hair: Color
var upper: Color
var lower: Color
var shirt: Color
var leather: Color
var cloth: Color
var vest: Color
var tie: Color
var height: float
var hair_style: String
var moustached: bool
var _face: Array[int] = []


func _init(seat: int) -> void:
	var at := posmod(seat, HAIRS.size())
	var turn := posmod(seat, ROUND)
	body = WHO[turn]
	is_woman = body in [Body.WOMAN, Body.FULLER, Body.SLENDER]
	outfit = "Blouse" if is_woman else OUTFITS[at % OUTFITS.size()]
	var suit := outfit == "Suit"
	feet = "Shoes" if suit else "Boots"
	cap = CAPS[at]
	waistcoat = outfit == "Hand" and VESTS[at]
	braces = outfit == "Hand" and not waistcoat
	var ages: Array[String] = ["young", "middle", "old"]
	skin = ("skin_woman_" if is_woman else "skin_") + ages[SKINS[at]]
	hair = HAIRS[at]
	var colour := ArtPalette.seat_colour(seat)
	var grey := colour.get_luminance()
	var dye := colour.lerp(Color(grey, grey, grey), DULL) * DYE
	upper = dye * SUIT_DARK if suit else dye
	lower = upper if suit else TROUSERS[at % TROUSERS.size()]
	shirt = SHIRTS[at % SHIRTS.size()]
	leather = Color(0.20, 0.11, 0.06) if suit else Color(0.07, 0.06, 0.055)
	if is_woman:
		cloth = FELTS[at % FELTS.size()]
	elif suit:
		cloth = FELTS[at % 2]
	else:
		cloth = TROUSERS[(at + 1) % TROUSERS.size()]
	vest = WAISTCOATS[at % WAISTCOATS.size()]
	tie = Color(0.025, 0.025, 0.03) if suit else TIES[at % TIES.size()]
	height = WOMENS[at] if is_woman else HEIGHTS[at]
	hair_style = "Hair" if is_woman else HAIR_STYLES[HEADS[turn]]
	moustached = not is_woman and WHISKERED[turn]
	_face = [(turn % 3) - 1, ((turn * 3 + turn / 4) % 4) - 1, ((turn * 5) + 1) % 4 - 1]
	_face.append(0 if (turn * 7) % 3 == 0 else -1)


## Its body's file.
func file() -> String:
	return "res://assets/characters/figures/%s.glb" % FILES[body]


## How far its face goes toward [param shape], one of FACES' blend shapes: 0 for one it
## does not take.
func face(shape: String) -> float:
	for group in FACES.size():
		var at: int = FACES[group].find(shape)
		if at >= 0:
			return FACE_WEIGHT if _face[group] == at else 0.0
	return 0.0


## The mesh of its outfit it is drawn in: a hand in a waistcoat wears the shirt cut for it.
func dressed() -> String:
	return outfit + VESTED if waistcoat else outfit


## Whether [param part], a mesh of its body's file, is worn.
func wears(part: String) -> bool:
	var suit := outfit == "Suit"
	var worn := {
		"Body": true,
		dressed(): true,
		feet: true,
		"Cap": cap and not is_woman and not suit,
		"Bowler": cap and suit,
		"Hat": cap and is_woman,
		"Braces": braces,
		"Skirt": is_woman,
		"Moustache": moustached,
	}
	if hair_style != BALD:
		worn[hair_style + CAPPED if cap else hair_style] = true
	return worn.get(part, false) or is_piece(part)


## Whether [param part] is one of the pieces its outfit is buttoned up with.
func is_piece(part: String) -> bool:
	if is_woman or not part.begins_with(outfit) or part.length() == outfit.length():
		return false
	var piece := part.substr(outfit.length())
	return piece in PIECES and (piece != "Waistcoat" or outfit != "Hand" or waistcoat)


## Whether [param part] is drawn on its own arms before its eyes (FirstPersonArms): its
## body, its outfit and the cuffs at its sleeves.
func on_arms(part: String) -> bool:
	return part == "Body" or part == dressed() or (part == outfit + "Cuffs" and is_piece(part))


## What the material slot [param slot] of its file ("Jacket.Coat", "Hair") is tinted with:
## white for a slot drawn in its own colours. A hand's shirt is the seat's colour, a
## jacket's the shirt's, a suit's its own white.
func tint(slot: String) -> Color:
	var kit := slot.get_slice(".", 0)
	var part := slot.get_slice(".", 1) if "." in slot else slot
	var hair_tint := over(hair)
	var shirts := {"Hand": over(upper), "Jacket": over(shirt)}
	var tints := {
		"Coat": over(upper),
		"Bodice": over(upper),
		"Shirt": shirts.get(kit, Color.WHITE),
		"Trousers": over(lower),
		"Skirt": over(lower),
		"Leather": over(leather),
		"Hair": hair_tint,
		"HairUp": hair_tint,
		"HairCrop": hair_tint,
		"HairSlick": hair_tint,
		"Brows": hair_tint,
		"Moustache": hair_tint,
		"Cap": over(cloth),
		"Hat": over(cloth),
		"Bowler": over(cloth),
		"Waistcoat": over(vest),
		# Plain silk, linen, horn and leather, drawn as the colour itself.
		"Ribbon": Color(upper * 0.8, 1.0),
		"Stockings": Color(0.035, 0.032, 0.032),
		"Collar": Color(0.80, 0.79, 0.76),
		"Tie": tie,
		"Hatband": Color(0.02, 0.02, 0.02),
		"Buttons": Color(0.06, 0.05, 0.04),
		"Braces": Color(0.16, 0.11, 0.07),
	}
	return tints.get(part, Color.WHITE)


## The tint that brings a map woven about GREY to [param wanted].
static func over(wanted: Color) -> Color:
	var linear := wanted.srgb_to_linear()
	return Color(linear.r / GREY, linear.g / GREY, linear.b / GREY).linear_to_srgb()
