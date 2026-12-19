extends Node2D

# A separate, persistent room in the same world keeps furnishings when the van moves.
const ROOM_SIZE := Vector2(560, 320)
const GRID := 40.0
const FLOOR := Rect2(-280, -160, 560, 320)
const ROOM_ART = preload("res://assets/interior/camper-room-v1.png")
const RUG_ART = preload("res://assets/interior/rug-v1.png")
const CHAIR_ART = preload("res://assets/interior/chair-v1.png")
const PLANT_ART = preload("res://assets/interior/plant-v1.png")
signal inventory_changed

const ITEMS := [
	{"name": "Rug", "limit": 2, "wood": 1, "metal": 0},
	{"name": "Chair", "limit": 3, "wood": 1, "metal": 1},
	{"name": "Plant", "limit": 3, "wood": 1, "metal": 0},
]
var selected := 0
var furnishings: Dictionary = {}
var inventory: Dictionary = {}
var cursor := Vector2i(7, 4)
var message := "Choose a furnishing and move the outline."
var editing := false
var player: CharacterBody2D
var furniture_bodies: Dictionary = {}

func _ready() -> void:
	z_index = -1
	for wall in [
		[Vector2(0, -170), Vector2(580, 20)],
		[Vector2(0, 170), Vector2(580, 20)],
		[Vector2(-290, 0), Vector2(20, 360)],
		[Vector2(290, 0), Vector2(20, 360)]
	]:
		var body := StaticBody2D.new()
		body.position = wall[0]
		var collider := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = wall[1]
		collider.shape = shape
		body.add_child(collider)
		add_child(body)
	# The two built-in cab seats are solid too.
	for seat_position in [Vector2(-235, -80), Vector2(-235, 65)]:
		var seat := StaticBody2D.new()
		seat.position = seat_position
		var collider := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = Vector2(70, 100)
		collider.shape = shape
		seat.add_child(collider)
		add_child(seat)

func cell_center(cell: Vector2i) -> Vector2:
	return FLOOR.position + Vector2(cell) * GRID + Vector2(20, 20)

func sync_collisions() -> void:
	for body in furniture_bodies.values():
		remove_child(body)
		body.queue_free()
	furniture_bodies.clear()
	for cell in furnishings:
		if furnishings[cell] == 0:
			continue
		var body := StaticBody2D.new()
		body.position = cell_center(cell)
		body.collision_layer = 1
		body.collision_mask = 0
		var collision := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = Vector2(26, 24) if furnishings[cell] == 1 else Vector2(20, 20)
		collision.shape = shape
		body.add_child(collision)
		add_child(body)
		furniture_bodies[cell] = body

func clear_player_position(local: Vector2) -> bool:
	if local.x < -268 or local.x > 268 or local.y < -148 or local.y > 128:
		return false
	for seat_position in [Vector2(-235, -80), Vector2(-235, 65)]:
		if absf(local.x - seat_position.x) < 46 and absf(local.y - seat_position.y) < 61:
			return false
	for cell in furnishings:
		if furnishings[cell] == 0:
			continue
		var center := cell_center(cell)
		var half_size := Vector2(13, 12) if furnishings[cell] == 1 else Vector2(10, 10)
		if absf(local.x - center.x) < half_size.x + 11 and absf(local.y - center.y) < half_size.y + 11:
			return false
	return true

func safe_player_position(world_position: Vector2) -> Vector2:
	var local := to_local(world_position)
	if clear_player_position(local):
		return world_position
	var best := Vector2(0, 110)
	var best_distance := INF
	for y in range(-120, 121, 20):
		for x in range(-260, 261, 20):
			var candidate := Vector2(x, y)
			var distance := local.distance_squared_to(candidate)
			if distance < best_distance and clear_player_position(candidate):
				best = candidate
				best_distance = distance
	return to_global(best)

func nearest_chair(world_position: Vector2, max_distance: float) -> Variant:
	var nearest: Variant = null
	var closest := max_distance
	for cell in furnishings:
		if furnishings[cell] != 1:
			continue
		var distance := world_position.distance_to(to_global(cell_center(cell)))
		if distance < closest:
			nearest = cell
			closest = distance
	return nearest

func select_item(index: int) -> void:
	selected = clampi(index, 0, ITEMS.size() - 1)
	message = ""

func count_item(index: int) -> int:
	var count := 0
	for item in furnishings.values():
		if item == index:
			count += 1
	return count

func move_cursor(direction: Vector2i) -> void:
	cursor.x = clampi(cursor.x + direction.x, 0, 13)
	cursor.y = clampi(cursor.y + direction.y, 0, 7)
	message = ""
	queue_redraw()

func place() -> void:
	var item: Dictionary = ITEMS[selected]
	if cursor.x < 3 or cursor.x > 12 or cursor.y < 1 or cursor.y > 6 or (cursor.y == 6 and cursor.x in [6, 7]):
		message = "Keep the walls, seats and doorway clear."
	elif furnishings.has(cursor):
		message = "This spot is occupied. Press X to remove it first."
	elif selected != 0 and player != null and player.global_position.distance_to(to_global(cell_center(cursor))) < 27.0:
		message = "Move away from this spot before placing furniture."
	elif count_item(selected) >= item.limit:
		message = "Maximum %d %ss reached." % [item.limit, item.name.to_lower()]
	elif inventory.wood < item.wood or inventory.metal < item.metal:
		message = "Not enough materials. Search the roadside containers."
	else:
		inventory.wood -= item.wood
		inventory.metal -= item.metal
		furnishings[cursor] = selected
		sync_collisions()
		message = "%s placed." % item.name
		inventory_changed.emit()
	queue_redraw()

func remove() -> void:
	if not furnishings.has(cursor):
		message = "There is no furnishing at this spot."
		return
	var item: Dictionary = ITEMS[furnishings[cursor]]
	inventory.wood += item.wood
	inventory.metal += item.metal
	furnishings.erase(cursor)
	sync_collisions()
	message = "%s removed; materials returned." % item.name
	inventory_changed.emit()
	queue_redraw()

func _draw() -> void:
	# The dark surround masks the outdoor world and frames the small room.
	draw_rect(Rect2(-1000, -700, 2000, 1400), Color("263333"))
	# The backdrop includes the cab seats and the doorway at the bottom.
	draw_texture_rect(ROOM_ART, Rect2(-300, -180, 600, 360), false)
	draw_string(ThemeDB.fallback_font, Vector2(-17, 140), "EXIT", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("f7e9c9"))
	for cell in furnishings:
		var center := cell_center(cell)
		match furnishings[cell]:
			0:
				draw_texture_rect(RUG_ART, Rect2(center - Vector2(24, 16), Vector2(48, 32)), false)
			1:
				draw_texture_rect(CHAIR_ART, Rect2(center - Vector2(22, 25), Vector2(44, 50)), false)
			2:
				draw_texture_rect(PLANT_ART, Rect2(center - Vector2(22, 25), Vector2(44, 50)), false)
	if editing:
		var top_left := FLOOR.position + Vector2(cursor) * GRID
		draw_rect(Rect2(top_left + Vector2(1, 1), Vector2(GRID - 2, GRID - 2)), Color("f8e6a8"), false, 2)
