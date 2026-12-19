extends SceneTree

var failures: Array[String] = []
var path := "/private/tmp/starx_survival_%d.json" % OS.get_process_id()

func _initialize() -> void:
	call_deferred("run_tests")

func check(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)
		push_error("FAIL: " + description)

func new_world():
	var world = load("res://scenes/main.tscn").instantiate()
	world.save_path = path
	root.add_child(world)
	return world

func run_tests() -> void:
	var world = new_world()
	world.player.global_position = Vector2(-100, 0)
	world.zombie.global_position = Vector2(-200, 0)
	var start_x: float = world.zombie.global_position.x
	for i in range(100):
		await physics_frame
	check(world.zombie.global_position.x > start_x, "zombie follows nearby player")
	check(world.health < 100, "zombie attack reduces health")
	var m := InputEventKey.new()
	m.physical_keycode = KEY_M
	m.pressed = true
	world._unhandled_input(m)
	var health_before: int = world.health
	for i in range(100):
		await physics_frame
	check(world.peaceful_mode and not world.zombie.visible and world.health == health_before, "peaceful mode hides and disables zombie")
	world.save_game()
	world.queue_free()
	await process_frame
	world = new_world()
	check(world.peaceful_mode and world.health == health_before, "mode and health survive reload")
	world.enter_building("warehouse")
	await physics_frame
	world.player.global_position = world.building_room.to_global(world.building_room.STAIRS + Vector2(0, 90))
	Input.action_press("move_up")
	for i in range(45):
		await physics_frame
	Input.action_release("move_up")
	var local: Vector2 = world.building_room.to_local(world.player.global_position)
	check(local.y >= world.building_room.STAIRS.y + 39, "cannot walk through stairs")
	check(world.building_floor == 0, "walking into stairs does not change floor")
	world.interact()
	check(world.building_floor == 1, "E near stairs changes floor")
	world.engine_level = 1
	world.update_status()
	check("Warehouse" in world.status_label.text and "Floor 2 / 2" in world.status_label.text and "Van level 2" in world.status_label.text, "building, floor and van level shown")
	world.leave_building()
	world.peaceful_mode = false
	world.health = 20
	world._on_zombie_attack()
	check(world.health == 100 and world.player.global_position.distance_to(Vector2(-95, 70)) < 300, "defeat returns player with full health")
	world.queue_free()
	DirAccess.remove_absolute(path)
	if failures.is_empty():
		print("PASS: stairs, location and level display, zombie, peaceful mode, health and respawn")
	quit(0 if failures.is_empty() else 1)
