extends SceneTree

var failures: Array[String] = []
var path := "/private/tmp/starx_save_test_%d.json" % OS.get_process_id()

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
	world.player.position = Vector2(-100, 100)
	world.van.position = Vector2(70, 45)
	world.van.rotation = 0.7
	world.containers[0].interact()
	world.inventory.metal = 2
	world.save_game()
	world.queue_free()
	await process_frame
	world = new_world()
	check(world.player.position.is_equal_approx(Vector2(-100, 100)), "restore walking position")
	check(world.van.position.is_equal_approx(Vector2(70, 45)), "restore parked van")
	check(is_zero_approx(world.van.rotation), "restored camper uses original sprite orientation")
	check(world.inventory.wood == 3 and world.inventory.metal == 2, "restore inventory")
	check(world.containers[0].depleted and not world.containers[1].depleted, "restore collected containers")
	world.containers[0].interact()
	check(world.inventory.wood == 3, "collected containers stay empty")
	world.enter_interior()
	world.player.position = world.interior.position + Vector2(30, 80)
	world.interior.cursor = Vector2i(7, 4)
	world.interior.select_item(1)
	world.interior.place()
	world.save_game()
	world.queue_free()
	await process_frame
	world = new_world()
	check(world.inside and world.player.visible and not world.van.active, "restore interior mode")
	check(world.player.position.is_equal_approx(world.interior.position + Vector2(30, 80)), "restore interior position")
	check(world.interior.furnishings.get(Vector2i(7, 4)) == 1, "restore furniture")
	check(world.inventory.wood == 2 and world.inventory.metal == 1, "restore furniture costs")
	world.start_driving()
	world.van.position = Vector2(130, 45)
	world.save_game()
	world.queue_free()
	await process_frame
	world = new_world()
	check(world.in_van and world.van.active and not world.player.visible, "restore driving mode")
	check(world.van.position.is_equal_approx(Vector2(130, 45)), "restore driven van position")
	world.queue_free()
	await process_frame
	var legacy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	legacy["van_rotation"] = 0.7
	var legacy_file := FileAccess.open(path, FileAccess.WRITE)
	legacy_file.store_string(JSON.stringify(legacy))
	legacy_file.close()
	world = new_world()
	check(world.in_van and is_zero_approx(world.van.rotation), "save with previous driving orientation still loads")
	world.queue_free()
	await process_frame
	var invalid := FileAccess.open(path, FileAccess.WRITE)
	invalid.store_string("broken save data")
	invalid.close()
	world = new_world()
	check(not world.save_enabled, "disable autosave for unreadable save")
	world.save_game()
	check(FileAccess.get_file_as_string(path) == "broken save data", "preserve unreadable save")
	world.queue_free()
	DirAccess.remove_absolute(path)
	if failures.is_empty():
		print("PASS: save/load in all modes, inventory, containers, furnishings, and corrupt-save protection")
	quit(0 if failures.is_empty() else 1)
