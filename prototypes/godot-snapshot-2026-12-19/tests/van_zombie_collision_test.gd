extends SceneTree

var failures: Array[String] = []
var save_path := "/private/tmp/starx_van_zombie_%d.json" % OS.get_process_id()
var settings_path := "/private/tmp/starx_van_zombie_audio_%d.cfg" % OS.get_process_id()

func _initialize() -> void:
	call_deferred("run_tests")

func check(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)
		push_error("FAIL: " + description)

func drive_toward_zombie(world) -> void:
	world.van.position = Vector2(0, 10)
	world.zombie.position = Vector2(120, 10)
	world.zombie.wander_direction = Vector2.ZERO
	world.zombie.wander_time = 10.0
	world.van.velocity = Vector2.ZERO
	await physics_frame
	Input.action_press("move_right")
	for i in range(75):
		await physics_frame
	Input.action_release("move_right")
	await physics_frame

func run_tests() -> void:
	var world = load("res://scenes/main.tscn").instantiate()
	world.save_path = save_path
	world.audio_settings_path = settings_path
	root.add_child(world)
	world.in_van = true
	world.player.set_active(false)
	world.van.active = true
	world.van.engine_ready = true
	world.peaceful_mode = false
	await drive_toward_zombie(world)
	check(world.van.position.x < 80 and world.van.position.x > 25, "living zombie stops the moving van")
	check(world.zombie.health == 100 and world.zombie.enabled, "collision does not damage the wandering zombie")
	world.peaceful_mode = true
	await drive_toward_zombie(world)
	check(world.van.position.x > 125 and world.zombie.collision_layer == 0, "peaceful mode removes zombie collision")
	world.peaceful_mode = false
	world.zombie.health = 0
	world.zombie.respawn_remaining = 25.0
	await drive_toward_zombie(world)
	check(world.van.position.x > 125 and world.zombie.collision_layer == 0, "defeated zombie does not block the van")
	world.queue_free()
	await process_frame
	DirAccess.remove_absolute(save_path)
	DirAccess.remove_absolute(settings_path)
	if failures.is_empty():
		print("PASS: van collision with living, peaceful, and defeated zombies")
	quit(0 if failures.is_empty() else 1)
