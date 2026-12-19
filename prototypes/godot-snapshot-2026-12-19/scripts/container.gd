extends StaticBody2D

signal collected(kind: String, amount: int)

# Only common loot is currently generated. The other colors are ready for later.
const RARITY_COLORS := {
	"common": Color("e8e5d9"),
	"uncommon": Color("80cf83"),
	"rare": Color("77b9f2"),
	"epic": Color("c194e8"),
	"legendary": Color("f4c467"),
}
var kind := "wood"
var rarity := "common"
var amount := 3
var depleted := false

func _ready() -> void:
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(28, 24)
	collider.shape = shape
	add_child(collider)
	collision_layer = 1
	collision_mask = 0

func interact() -> void:
	if depleted:
		return
	depleted = true
	collected.emit(kind, amount)
	queue_redraw()

func _draw() -> void:
	var color := Color("806a50") if kind == "wood" else (Color("82918c") if kind == "metal" else Color("a88758"))
	if depleted:
		color = Color("555a50")
	if not depleted:
		draw_rect(Rect2(-16, -14, 32, 28), RARITY_COLORS.get(rarity, RARITY_COLORS.common), false, 2.0)
	draw_rect(Rect2(-14, -12, 28, 24), color)
	draw_rect(Rect2(-11, -9, 22, 18), color.darkened(0.2), false, 2)
	if not depleted:
		draw_line(Vector2(-10, 8), Vector2(10, -8), color.lightened(0.3), 2)
