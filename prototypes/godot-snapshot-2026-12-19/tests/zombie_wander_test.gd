extends SceneTree

var failures: Array[String] = []
var save_path := "/private/tmp/starx_wander_%d.json" % OS.get_process_id()
var settings_path := "/private/tmp/starx_wander_audio_%d.cfg" % OS.get_process_id()

func _initialize() -> void:
	call_deferred("run_tests")

func check(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)
		push_error("FAIL: " + description)

func run_tests() -> void:
	var world = load("res://scenes/main.tscn").instantiate()
	world.save_path = save_path
	world.audio_settings_path = settings_path
	root.add_child(world)
	world.player.global_position = Vector2(-500, 10)
	world.zombie.global_position = Vector2(0, 10)
	world.zombie.wander_direction = Vector2.RIGHT
	world.zombie.wander_time = 10.0
	for i in range(30):
		await physics_frame
	check(world.zombie.global_position.x > 8, "zombie wanders when player is far away")
	world.zombie.wander_rng.seed = 12345
	world.zombie.wander_time = 0.0
	await physics_frame
	await physics_frame
	check(world.zombie.wander_time > 0.0, "zombie chooses a new timed wander behavior")
	world.player.global_position = world.zombie.global_position + Vector2(100, 0)
	await physics_frame
	await physics_frame
	check(world.zombie.velocity.x > world.zombie.WANDER_SPEED, "nearby player triggers faster pursuit")
	world.in_van = true
	world.player.set_active(false)
	world.zombie.wander_direction = Vector2.LEFT
	world.zombie.wander_time = 10.0
	await physics_frame
	await physics_frame
	check(world.zombie.enabled and world.zombie.velocity.x < 0, "zombie wanders rather than chasing the hidden player in the van")
	world.open_bag()
	await physics_frame
	await physics_frame
	check(not world.zombie.enabled and world.zombie.velocity == Vector2.ZERO, "bag pauses wandering")
	world.close_bag()
	world.peaceful_mode = true
	await physics_frame
	await physics_frame
	check(not world.zombie.enabled and not world.zombie.visible, "peaceful mode disables wandering")
	world.queue_free()
	await process_frame
	DirAccess.remove_absolute(save_path)
	DirAccess.remove_absolute(settings_path)
	if failures.is_empty():
		print("PASS: zombie wandering, pursuit, van behavior, and pause modes")
	quit(0 if failures.is_empty() else 1)
