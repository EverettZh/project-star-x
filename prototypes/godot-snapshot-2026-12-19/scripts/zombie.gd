extends CharacterBody2D

signal attack
signal respawned
const ZOMBIE_ART = preload("res://assets/world/zombie-v1.png")
const SpriteOutline = preload("res://scripts/sprite_outline.gd")
const SPEED := 78.0
const WANDER_SPEED := 28.0
const DETECTION_RANGE := 250.0
const ATTACK_RANGE := 25.0
const ATTACK_INTERVAL := 1.5
const MAX_HEALTH := 100
const RESPAWN_DELAY := 30.0
var target: CharacterBody2D
var enabled := false
var attack_timer := 0.0
var health := MAX_HEALTH
var respawn_remaining := 0.0
var walk_phase := 0.0
var sprite_outline: Node2D
var wander_rng := RandomNumberGenerator.new()
var wander_direction := Vector2.ZERO
var wander_time := 0.0

func _ready() -> void:
	wander_rng.randomize()
	var collider := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 11.0
	collider.shape = shape
	add_child(collider)
	collision_layer = 0
	collision_mask = 1
	sprite_outline = SpriteOutline.new()
	sprite_outline.configure(ZOMBIE_ART, Rect2(Vector2.ZERO, ZOMBIE_ART.get_size()), Rect2(-28, -31, 56, 64), Color("ef7e71"), 24.0)
	add_child(sprite_outline)

func set_enabled(value: bool, peaceful: bool, solid_for_van: bool = false) -> void:
	enabled = value and health > 0
	visible = not peaceful and health > 0
	collision_layer = 4 if health > 0 and not peaceful and (enabled or solid_for_van) else 0
	if not enabled:
		velocity = Vector2.ZERO

func take_damage(amount: int) -> void:
	if health <= 0:
		return
	health = maxi(health - amount, 0)
	queue_redraw()
	if health == 0:
		respawn_remaining = RESPAWN_DELAY
		enabled = false
		visible = false
		collision_layer = 0
		velocity = Vector2.ZERO

func tick_respawn(delta: float, player_position: Vector2) -> void:
	if health > 0:
		return
	respawn_remaining = maxf(0.0, respawn_remaining - delta)
	if respawn_remaining <= 0.0:
		global_position = Vector2(470, 10) if player_position.distance_to(Vector2(470, 10)) > 150.0 else Vector2(-400, 10)
		health = MAX_HEALTH
		attack_timer = 1.5
		respawned.emit()

func _physics_process(delta: float) -> void:
	if not enabled:
		return
	attack_timer = maxf(0.0, attack_timer - delta)
	var can_chase := is_instance_valid(target) and bool(target.get("active"))
	var distance := global_position.distance_to(target.global_position) if can_chase else INF
	if can_chase and distance <= ATTACK_RANGE:
		velocity = Vector2.ZERO
		if attack_timer <= 0.0:
			attack_timer = ATTACK_INTERVAL
			attack.emit()
	elif can_chase and distance < DETECTION_RANGE:
		velocity = global_position.direction_to(target.global_position) * SPEED
	else:
		wander_time -= delta
		if wander_time <= 0.0:
			wander_time = wander_rng.randf_range(1.5, 4.0)
			wander_direction = Vector2.RIGHT.rotated(wander_rng.randf_range(0.0, TAU)) if wander_rng.randf() < 0.8 else Vector2.ZERO
		velocity = wander_direction * WANDER_SPEED
	move_and_slide()
	if distance >= DETECTION_RANGE and wander_direction != Vector2.ZERO and get_slide_collision_count() > 0:
		wander_time = 0.0
	if velocity.length_squared() > 0:
		walk_phase += delta * 7.0
		queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2(1, 15), 0.0, Vector2(1.0, 0.42))
	draw_circle(Vector2.ZERO, 13, Color(0.12, 0.16, 0.13, 0.32))
	var bob := sin(walk_phase * 2.0) * 1.0 if velocity.length_squared() > 0 else 0.0
	draw_set_transform(Vector2(0, bob), sin(walk_phase) * 0.025, Vector2.ONE)
	draw_texture_rect(ZOMBIE_ART, Rect2(-28, -31, 56, 64), false)
	if sprite_outline != null:
		sprite_outline.set_frame(Rect2(Vector2.ZERO, ZOMBIE_ART.get_size()), Rect2(-28, -31, 56, 64), Vector2(0, bob), sin(walk_phase) * 0.025)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if enabled and is_instance_valid(target) and bool(target.get("active")) and global_position.distance_to(target.global_position) < DETECTION_RANGE:
		draw_rect(Rect2(-13, -38, 26, 3), Color("4c3932"))
		draw_rect(Rect2(-13, -38, 26.0 * health / MAX_HEALTH, 3), Color("bc6e54"))
