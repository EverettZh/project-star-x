extends CharacterBody2D

const SPEED := 165.0
const ATTACK_DURATION := 0.24
const TRAVELER_SHEET = preload("res://assets/world/traveler-directions-v1.png")
const SpriteOutline = preload("res://scripts/sprite_outline.gd")
const SKIN := Color("dbb291")
const COAT_DARK := Color("97653f")

var active := true
var sitting := false
var facing := Vector2.DOWN
var walk_phase := 0.0
var moving := false
var attack_flash := 0.0
var attack_reach := 44.0
var attack_weapon := "fists"
var sprite_outline: Node2D

func _ready() -> void:
	var collider := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 11.0
	collider.shape = shape
	add_child(collider)
	collision_layer = 2
	collision_mask = 5
	sprite_outline = SpriteOutline.new()
	sprite_outline.configure(TRAVELER_SHEET, Rect2(Vector2.ZERO, TRAVELER_SHEET.get_size() / 2.0), Rect2(-36, -32, 72, 64), Color("8de0e0"), 14.0)
	add_child(sprite_outline)
	queue_redraw()

func _physics_process(delta: float) -> void:
	if not active:
		return
	var movement := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	moving = movement.length_squared() > 0.0
	if moving:
		facing = movement.normalized()
		walk_phase += delta * 9.0
	velocity = movement * SPEED
	move_and_slide()
	queue_redraw()

func _process(delta: float) -> void:
	if attack_flash > 0.0:
		attack_flash = maxf(0.0, attack_flash - delta)
		queue_redraw()

func show_attack(reach: float, weapon: String = "fists") -> void:
	attack_reach = reach
	attack_weapon = weapon
	attack_flash = ATTACK_DURATION
	queue_redraw()

func set_active(value: bool) -> void:
	active = value
	visible = value
	collision_layer = 2 if value else 0
	collision_mask = 5 if value else 0
	velocity = Vector2.ZERO
	moving = false
	queue_redraw()

func set_sitting(value: bool) -> void:
	sitting = value
	active = not value
	collision_layer = 0 if value else 2
	collision_mask = 0 if value else 5
	velocity = Vector2.ZERO
	moving = false
	queue_redraw()

func view_direction() -> String:
	if absf(facing.x) > absf(facing.y):
		return "right" if facing.x > 0 else "left"
	return "front" if facing.y >= 0 else "back"

func _draw() -> void:
	# The sheet contains one consistently dressed traveler in four directions.
	draw_set_transform(Vector2(1, 15), 0.0, Vector2(1.0, 0.42))
	draw_circle(Vector2.ZERO, 13, Color(0.12, 0.16, 0.13, 0.30))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var cell := TRAVELER_SHEET.get_size() / 2.0
	var origin := Vector2.ZERO
	if not sitting:
		match view_direction():
			"back": origin.x = cell.x
			"left": origin.y = cell.y
			"right": origin = cell
	var source := Rect2(origin, cell)
	var destination := Rect2(-36, -32, 72, 64)
	if sitting:
		source.size.y *= 0.66
		destination = Rect2(-30, -28, 60, 38)
	var bob := sin(walk_phase * 2.0) * 1.1 if moving and not sitting else 0.0
	var lean := sin(walk_phase) * 0.025 if moving and not sitting else 0.0
	draw_set_transform(Vector2(0, bob), lean, Vector2.ONE)
	draw_texture_rect_region(TRAVELER_SHEET, destination, source)
	if sprite_outline != null:
		sprite_outline.set_frame(source, destination, Vector2(0, bob), lean)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if attack_flash > 0.0 and not sitting:
		_draw_attack()

func _draw_attack() -> void:
	var progress := 1.0 - attack_flash / ATTACK_DURATION
	var swing_angle := facing.angle() + lerpf(-0.65, 0.65, progress)
	var swing := Vector2.from_angle(swing_angle)
	var hand := swing * (12.0 + sin(progress * PI) * 8.0)
	draw_line(Vector2.ZERO, hand, Color("604631"), 7)
	draw_line(Vector2.ZERO, hand, COAT_DARK, 4.5)
	draw_circle(hand, 4.2, Color("644d3e"))
	draw_circle(hand, 3.0, SKIN)
	match attack_weapon:
		"bat":
			draw_line(hand, hand + swing * 22.0, Color("543b2a"), 7)
			draw_line(hand + swing * 5.0, hand + swing * 21.0, Color("a7784d"), 4)
			draw_line(hand + swing * 9.0, hand + swing * 19.0, Color("c69a66"), 1)
		"knife":
			draw_line(hand, hand + swing * 7.0, Color("654938"), 4)
			draw_line(hand + swing * 7.0, hand + swing * 17.0, Color("76887e"), 4)
			draw_line(hand + swing * 8.0, hand + swing * 17.0, Color("dbe1d9"), 2)
	draw_arc(Vector2.ZERO, attack_reach * 0.72, facing.angle() - 0.7, facing.angle() + 0.7, 16, Color(1.0, 0.88, 0.6, attack_flash / ATTACK_DURATION * 0.5), 1.5)
