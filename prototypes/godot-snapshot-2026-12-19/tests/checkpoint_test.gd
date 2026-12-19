extends SceneTree

var failures: Array[String] = []
var prefix := "/private/tmp/starx_checkpoints_%d_" % OS.get_process_id()
var path := "/private/tmp/starx_checkpoint_auto_%d.json" % OS.get_process_id()

func _initialize() -> void:
	call_deferred("run_tests")

func check(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)
		push_error("FAIL: " + description)

func new_world():
	var world = load("res://scenes/main.tscn").instantiate()
	world.save_path = path
	world.checkpoint_prefix = prefix
	root.add_child(world)
	return world

func run_tests() -> void:
	var world = new_world()
	world.inventory.wood = 3
	world.player.position = Vector2(-100, 100)
	world.open_checkpoint_menu()
	check(not world.player.active and not world.van.active, "controls paused while menu is open")
	world.checkpoint_input(KEY_1)
	world.checkpoint_input(KEY_S)
	check(FileAccess.file_exists(world.checkpoint_path(1)), "save first checkpoint")
	world.inventory.wood = 5
	world.checkpoint_input(KEY_2)
	world.checkpoint_input(KEY_S)
	world.inventory.wood = 7
	world.checkpoint_input(KEY_3)
	world.checkpoint_input(KEY_S)
	world.inventory.wood = 9
	world.checkpoint_input(KEY_1)
	world.checkpoint_input(KEY_S)
	check(world.checkpoint_confirmation == "save", "overwrite requests confirmation")
	check(world.SaveGame.read_save(world.checkpoint_path(1)).inventory.wood == 3, "first save is not overwritten before confirmation")
	world.checkpoint_input(KEY_2)
	world.checkpoint_input(KEY_L)
	check(world.inventory.wood == 9 and world.checkpoint_confirmation == "load", "load requests confirmation")
	world.checkpoint_input(KEY_L)
	check(world.inventory.wood == 5 and not world.player.active, "load second checkpoint and keep menu paused")
	check(world.SaveGame.read_save(path).inventory.wood == 5, "loaded checkpoint becomes autosave")
	world.checkpoint_input(KEY_P)
	check(world.player.active and not world.checkpoint_open, "closing menu resumes movement")
	world.queue_free()
	await process_frame
	world = new_world()
	check(world.inventory.wood == 5, "loaded checkpoint persists across restart")
	world.open_checkpoint_menu()
	world.checkpoint_input(KEY_3)
	world.checkpoint_input(KEY_L)
	world.checkpoint_input(KEY_L)
	check(world.inventory.wood == 7, "third checkpoint remains separate")
	world.checkpoint_input(KEY_1)
	world.checkpoint_input(KEY_L)
	world.checkpoint_input(KEY_L)
	check(world.inventory.wood == 3, "first checkpoint remains separate")
	world.checkpoint_input(KEY_S)
	world.checkpoint_input(KEY_S)
	check(world.SaveGame.read_save(world.checkpoint_path(1)).inventory.wood == 3, "confirmed overwrite succeeds")
	world.containers[0].depleted = true
	world.inventory.metal = 4
	world.interior.furnishings[Vector2i(7, 4)] = 1
	world.save_game()
	world.checkpoint_input(KEY_N)
	check(world.checkpoint_confirmation == "new" and world.inventory.wood == 3, "new game asks for confirmation")
	world.checkpoint_input(KEY_N)
	check(world.inventory.wood == 0 and world.inventory.metal == 0, "new game clears inventory")
	check(not world.containers[0].depleted and world.interior.furnishings.is_empty(), "new game resets resources and furnishings")
	check(world.player.position == Vector2(-95, 70) and world.van.position == Vector2.ZERO + Vector2(0, 45), "new game restores starting positions")
	check(not world.player.active and world.checkpoint_open, "new game stays paused in menu")
	check(world.SaveGame.read_save(world.checkpoint_path(1)).inventory.wood == 3, "new game preserves checkpoint")
	world.queue_free()
	await process_frame
	world = new_world()
	check(world.inventory.wood == 0 and not world.containers[0].depleted, "new game persists across restart")
	world.open_checkpoint_menu()
	world.checkpoint_input(KEY_1)
	world.checkpoint_input(KEY_L)
	world.checkpoint_input(KEY_L)
	check(world.inventory.wood == 3, "checkpoint remains loadable after starting over")
	world.queue_free()
	for slot in range(1, 4):
		DirAccess.remove_absolute("%s%d.json" % [prefix, slot])
	DirAccess.remove_absolute(path)
	if failures.is_empty():
		print("PASS: three checkpoints, confirmations, restore, autosave and restart")
	quit(0 if failures.is_empty() else 1)
