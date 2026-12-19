extends CharacterBody2D

const SPEED := 235.0
const OutdoorAtlas = preload("res://scripts/outdoor_atlas.gd")
const SpriteOutline = preload("res://scripts/sprite_outline.gd")
const CAMPER_DIRECTIONS = preload("res://assets/world/camper-directions-v1.png")
const DIRECTION_FRAME := Vector2(443.5, 443.5)
const DIRECTION_DEST := Rect2(-42, -42, 84, 84)
const UP_FRAME_INSET := 12.0
var active := false
var engine_ready := false
var speed := SPEED
var facing_right := false
var facing := "left"
var outline: Node2D

func _ready() -> void:
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(70, 38)
	collider.shape = shape
	add_child(collider)
	collision_layer = 1
	collision_mask = 1 | 4
	outline = SpriteOutline.new()
	var source: Rect2 = OutdoorAtlas.REGIONS.van.grow(16.0)
	var destination := Rect2(-39.0, -25.1, 78.0, 50.2)
	outline.configure(OutdoorAtlas.TEXTURE, source, destination, Color("f1d795"), 16.0)
	add_child(outline)

func _physics_process(_delta: float) -> void:
	if not active or not engine_ready:
		velocity = Vector2.ZERO
		return
	velocity = Input.get_vector("move_left", "move_right", "move_up", "move_down") * speed
	var next_facing := facing
	if not is_zero_approx(velocity.x):
		next_facing = "right" if velocity.x > 0.0 else "left"
	elif not is_zero_approx(velocity.y):
		next_facing = "down" if velocity.y > 0.0 else "up"
	if next_facing != facing:
		facing = next_facing
		facing_right = facing == "right"
		if facing == "up" or facing == "down":
			outline.configure(CAMPER_DIRECTIONS, vertical_source(), vertical_destination(), Color("f1d795"), 8.0)
			outline.scale.x = 1.0
		else:
			outline.configure(OutdoorAtlas.TEXTURE, OutdoorAtlas.REGIONS.van.grow(16.0), Rect2(-39.0, -25.1, 78.0, 50.2), Color("f1d795"), 16.0)
			outline.scale.x = -1.0 if facing_right else 1.0
		queue_redraw()
	move_and_slide()

func vertical_source() -> Rect2:
	var inset := UP_FRAME_INSET if facing == "up" else 0.0
	return Rect2(Vector2(2.0 * DIRECTION_FRAME.x + inset, DIRECTION_FRAME.y if facing == "down" else 0.0), Vector2(DIRECTION_FRAME.x - inset, DIRECTION_FRAME.y))

func vertical_destination() -> Rect2:
	# Keep the image in the same place after excluding the neighboring frame.
	var inset := UP_FRAME_INSET * DIRECTION_DEST.size.x / DIRECTION_FRAME.x if facing == "up" else 0.0
	return Rect2(DIRECTION_DEST.position + Vector2(inset, 0), DIRECTION_DEST.size - Vector2(inset, 0))

func _draw() -> void:
	var shadow := PackedVector2Array([Vector2(-33, -8), Vector2(-29, -14), Vector2(30, -14), Vector2(37, -10), Vector2(37, 17), Vector2(30, 22), Vector2(-28, 22), Vector2(-33, 16)])
	if facing == "up" or facing == "down":
		draw_set_transform(Vector2.ZERO, PI / 2.0)
	draw_colored_polygon(shadow, Color(0.12, 0.15, 0.12, 0.25))
	draw_set_transform(Vector2.ZERO, 0.0)
	if facing == "up" or facing == "down":
		draw_texture_rect_region(CAMPER_DIRECTIONS, vertical_destination(), vertical_source())
	else:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1, 1) if facing_right else Vector2.ONE)
		draw_texture_rect_region(OutdoorAtlas.TEXTURE, Rect2(-37, -23, 74, 46), OutdoorAtlas.REGIONS.van)
