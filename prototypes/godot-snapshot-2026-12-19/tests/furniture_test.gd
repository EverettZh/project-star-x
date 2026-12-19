extends SceneTree

var failures: Array[String] = []
var path := "/private/tmp/starx_furniture_%d.json" % OS.get_process_id()

func _initialize() -> void:
	call_deferred("run_tests")

func check(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)
		push_error("FAIL: " + description)

func walk_right(world, start: Vector2) -> Vector2:
	world.player.global_position = world.interior.to_global(start)
	await physics_frame
	Input.action_press("move_right")
	for i in range(30):
		await physics_frame
	Input.action_release("move_right")
	return world.interior.to_local(world.player.global_position)

func run_tests() -> void:
	var world = load("res://scenes/main.tscn").instantiate()
	world.save_path = path
	root.add_child(world)
	world.enter_interior()
	var room = world.interior
	room.furnishings[Vector2i(7, 3)] = 1
	room.furnishings[Vector2i(10, 3)] = 2
	room.furnishings[Vector2i(4, 5)] = 0
	room.sync_collisions()
	await physics_frame
	var chair_center: Vector2 = room.cell_center(Vector2i(7, 3))
	var plant_center: Vector2 = room.cell_center(Vector2i(10, 3))
	var rug_center: Vector2 = room.cell_center(Vector2i(4, 5))
	var end: Vector2 = await walk_right(world, chair_center + Vector2(-60, 0))
	check(end.x < chair_center.x - 20, "chair blocks walking")
	end = await walk_right(world, plant_center + Vector2(-60, 0))
	check(end.x < plant_center.x - 18, "plant blocks walking")
	end = await walk_right(world, rug_center + Vector2(-50, 0))
	check(end.x > rug_center.x + 10, "rug is walkable")
	world.player.global_position = room.to_global(chair_center + Vector2(-35, 0))
	var before_sitting: Vector2 = world.player.global_position
	world.interact()
	check(world.player.sitting and not world.player.active and world.player.visible, "sit in a nearby chair")
	world.open_checkpoint_menu()
	world.close_checkpoint_menu()
	check(world.player.sitting and not world.player.active, "menu preserves sitting")
	world.save_game()
	check(world.SaveGame.read_save(path).player == [before_sitting.x, before_sitting.y], "sitting saves a safe standing position")
	world.interact()
	check(not world.player.sitting and world.player.active and world.player.global_position.is_equal_approx(before_sitting), "stand up safely")
	room.cursor = Vector2i(13, 1)
	world.inventory.wood = 3
	room.select_item(2)
	var count: int = room.furnishings.size()
	room.place()
	check(room.furnishings.size() == count, "do not place plant over corner wall")
	var save_data: Dictionary = world.SaveGame.read_save(path)
	save_data.player = [room.to_global(chair_center).x, room.to_global(chair_center).y]
	world.SaveGame.write_save(path, save_data)
	check(world.load_game(), "load older save with player inside furniture")
	check(room.clear_player_position(room.to_local(world.player.global_position)), "loaded player is moved out of furniture")
	world.queue_free()
	DirAccess.remove_absolute(path)
	if failures.is_empty():
		print("PASS: furniture collision, rugs, sitting, standing, placement and safe loading")
	quit(0 if failures.is_empty() else 1)
