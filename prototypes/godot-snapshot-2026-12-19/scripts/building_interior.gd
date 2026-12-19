extends Node2D

const ResourceContainer = preload("res://scripts/container.gd")
const DOOR := Vector2(0, 130)
const STAIRS := Vector2(215, -100)
const BOX_COUNT := 3
const BOX_LAYOUTS := {
	"home": [
		[Vector2(-150, -20), Vector2(10, -75), Vector2(150, 60)],
		[Vector2(-200, 70), Vector2(-60, 10), Vector2(80, -80)],
	],
	"warehouse": [
		[Vector2(-170, -65), Vector2(-40, -10), Vector2(100, 65)],
		[Vector2(-200, 70), Vector2(-40, -80), Vector2(120, 20)],
	],
}
signal resource_collected(kind: String, amount: int, index: int)
var boxes: Array[StaticBody2D] = []
var building_type := "home"
var floor_number := 0

static func generate_contents(type: String, rng: RandomNumberGenerator) -> Array:
	var floors := []
	for floor_index in range(2):
		var entries := []
		for i in range(3):
			var roll := rng.randi_range(0, 99)
			var kind := "metal" if roll < 65 else ("wood" if roll < 85 else "food")
			if type == "home":
				kind = "food" if roll < 45 else ("wood" if roll < 85 else "metal")
			entries.append({"kind": kind, "amount": rng.randi_range(1, 3), "depleted": false, "rarity": "common"})
		floors.append(entries)
	return floors

func _ready() -> void:
	z_index = -1
	for wall in [[Vector2(0, -170), Vector2(580, 20)], [Vector2(0, 170), Vector2(580, 20)], [Vector2(-290, 0), Vector2(20, 360)], [Vector2(290, 0), Vector2(20, 360)]]:
		var body := StaticBody2D.new()
		body.position = wall[0]
		var collider := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = wall[1]
		collider.shape = shape
		body.add_child(collider)
		add_child(body)
	# The staircase is solid: approach it and press E to change floors.
	var stairs := StaticBody2D.new()
	stairs.position = STAIRS
	var stair_collider := CollisionShape2D.new()
	var stair_shape := RectangleShape2D.new()
	stair_shape.size = Vector2(80, 60)
	stair_collider.shape = stair_shape
	stairs.add_child(stair_collider)
	add_child(stairs)

func show_floor(type: String, floor_index: int, entries: Array) -> void:
	building_type = type
	floor_number = floor_index
	for box in boxes:
		remove_child(box)
		box.queue_free()
	boxes.clear()
	for index in range(entries.size()):
		var box := ResourceContainer.new()
		box.position = BOX_LAYOUTS[type][floor_index][index]
		box.kind = entries[index].kind
		box.rarity = entries[index].get("rarity", "common")
		box.amount = int(entries[index].amount)
		box.depleted = entries[index].depleted
		box.collected.connect(_on_collected.bind(index))
		add_child(box)
		boxes.append(box)
	queue_redraw()

func _on_collected(kind: String, amount: int, index: int) -> void:
	resource_collected.emit(kind, amount, index)

func _draw() -> void:
	draw_rect(Rect2(-1000, -700, 2000, 1400), Color("263333"))
	draw_rect(Rect2(-300, -180, 600, 360), Color("615c51"))
	var floor_color := Color("9b856c") if building_type == "home" else Color("72766b")
	if floor_number == 1:
		floor_color = floor_color.darkened(0.12)
	draw_rect(Rect2(-280, -160, 560, 320), floor_color)
	for x in range(-280, 281, 40):
		draw_line(Vector2(x, -160), Vector2(x, 160), floor_color.darkened(0.13), 2)
	# Simple built-in fixtures distinguish the rooms while keeping paths clear.
	if building_type == "home":
		draw_rect(Rect2(-255, -145, 110, 24), Color("71604e"))
		draw_rect(Rect2(30, -145, 100, 22), Color("b4b49b"))
	else:
		for x in [-245, -130, -15]:
			draw_rect(Rect2(x, -145, 80, 25), Color("535d58"))
	draw_rect(Rect2(STAIRS - Vector2(40, 30), Vector2(80, 60)), Color("584e40"))
	for y in range(-120, -75, 10):
		draw_line(Vector2(180, y), Vector2(250, y), Color("b29d7b"), 3)
	draw_string(ThemeDB.fallback_font, Vector2(181, -55), "STAIRS", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("f2e4c7"))
	if floor_number == 0:
		draw_rect(Rect2(-45, 140, 90, 20), Color("c7b68d"))
		draw_string(ThemeDB.fallback_font, Vector2(-16, 155), "EXIT", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("514636"))
