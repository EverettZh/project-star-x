extends RefCounted

# Source rectangles isolate the four generated props without changing the source image.
const TEXTURE = preload("res://assets/world/outdoor-props-v1.png")
const REGIONS := {
	"tree": Rect2(211, 5, 466, 433),
	"home": Rect2(1074, 7, 512, 430),
	"warehouse": Rect2(125, 462, 636, 412),
	"van": Rect2(1039, 486, 591, 356),
}
