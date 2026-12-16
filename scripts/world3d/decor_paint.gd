class_name DecorPaint
extends RefCounted
## The decorations' shared colours: DecorModel, LinkModels (hedges) and YoungModel paint with them.

const SOFTEN := 0.22   # a decoration's boxes (and every building's, fence's) have this much of their thinnest side
                       # cut from each edge (here, so the light builders need not load DecorModel)
const WOOD := Color("#a8743f")
const DARK_WOOD := Color("#6e4a2a")
const STONE := Color("#9aa4ad")
const WHITE := Color("#f4efe4")
const HAY := Color("#e3c46a")
const LEAF := Color("#3c8a2e")
## Paint that stands for white on a decoration (a gazebo's posts, an awning's stripes, a letter): a warm cream,
## so it reads as painted wood in the sun and not as a pale glare (owner, 12 Dec).
const CREAM := Color("#ad9b76")   # (deep on purpose: the sun lifts a light colour to white on screen)
const HELD_MOST := 0.68   # the brightest a decoration's colour is painted (its value): lighter shows white on screen
const NEAR_WHITE := 0.2   # a colour greyer than this..
const WHITE_FROM := 0.85  # ..and this light is a white, painted cream..
const GREY_MOST := 0.56   # ..and any other is a grey, painted at most this light (a lit grey reads white sooner)


## `col` as a decoration paints it: a white held back to cream, a light grey darkened to `GREY_MOST`, any other
## light colour to `HELD_MOST` keeping its hue (a pastel stays a pastel on screen), the rest as they are.
## Holding twice is holding once.
static func held(col: Color) -> Color:
	if col.s < NEAR_WHITE:
		if col.v > WHITE_FROM:
			return Color(CREAM, col.a)
		return Color.from_hsv(col.h, col.s, GREY_MOST, col.a) if col.v > GREY_MOST else col
	return Color.from_hsv(col.h, col.s, HELD_MOST, col.a) if col.v > HELD_MOST else col
