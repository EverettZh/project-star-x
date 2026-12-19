extends SceneTree

var failures: Array[String] = []
var path := "/private/tmp/starx_explore_%d.json" % OS.get_process_id()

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
	var rng := RandomNumberGenerator.new()
	rng.seed = 51
	var home_counts := {"wood": 0, "metal": 0, "food": 0}
	var warehouse_counts := {"wood": 0, "metal": 0, "food": 0}
	for i in range(300):
		for floor_entries in world.BuildingInterior.generate_contents("home", rng):
			for entry in floor_entries:
				home_counts[entry.kind] += 1
		for floor_entries in world.BuildingInterior.generate_contents("warehouse", rng):
			for entry in floor_entries:
				warehouse_counts[entry.kind] += 1
	check(home_counts.food > home_counts.metal and home_counts.wood > home_counts.metal, "homes favor food and wood")
	check(warehouse_counts.metal > warehouse_counts.wood and warehouse_counts.metal > warehouse_counts.food, "warehouse favors metal")
	world.player.global_position = world.BUILDINGS.warehouse.door
	world.interact()
	check(world.in_building and world.current_building == "warehouse" and world.building_floor == 0, "enter warehouse via door")
	check(world.building_states.warehouse.size() == 2 and world.building_room.boxes.size() == 3, "building has two populated floors")
	var original: Array = world.building_states.warehouse.duplicate(true)
	var first_box = world.building_room.boxes[0]
	var resource: String = first_box.kind
	var amount: int = first_box.amount
	world.player.global_position = first_box.global_position + Vector2(0, 40)
	world.interact()
	check(world.inventory[resource] == amount and world.building_states.warehouse[0][0].depleted, "search container and collect resource")
	world.interact()
	check(world.inventory[resource] == amount, "container cannot be looted twice")
	world.player.global_position = world.building_room.to_global(world.building_room.STAIRS + Vector2(0, 40))
	world.interact()
	check(world.building_floor == 1 and world.building_room.boxes.size() == 3, "use stairs to reach floor two")
	world.save_game()
	world.queue_free()
	await process_frame
	world = new_world()
	check(world.in_building and world.current_building == "warehouse" and world.building_floor == 1, "restore inside building on floor two")
	check(world.building_states.warehouse[0][0].depleted and world.inventory[resource] == amount, "restore looted contents and inventory")
	for index in range(3):
		var restored: Dictionary = world.building_states.warehouse[1][index]
		var expected: Dictionary = original[1][index]
		check(restored.kind == expected.kind and int(restored.amount) == expected.amount and restored.depleted == expected.depleted, "generated contents persist")
	world.player.global_position = world.building_room.to_global(world.building_room.STAIRS + Vector2(0, 40))
	world.interact()
	check(world.building_floor == 0 and world.building_room.boxes[0].depleted, "return downstairs without refilling loot")
	world.player.global_position = world.building_room.to_global(world.building_room.DOOR + Vector2(0, -30))
	world.interact()
	check(not world.in_building and world.player.global_position.distance_to(world.BUILDINGS.warehouse.door) < 30, "exit to building entrance")
	world.player.global_position = world.BUILDINGS.roadside_home.door
	world.interact()
	check(world.in_building and world.current_building == "roadside_home" and world.building_states.has("roadside_home"), "enter a separate home")
	world.leave_building()
	world.enter_interior()
	world.inventory.wood = 2
	world.inventory.metal = 2
	world.upgrade_engine()
	check(world.engine_level == 0 and world.inventory.wood == 2, "upgrade requires enough materials")
	world.inventory.wood = 3
	world.upgrade_engine()
	check(world.engine_level == 1 and world.inventory.wood == 0 and world.inventory.metal == 0 and world.van.speed > world.van.SPEED, "upgrade spends resources and increases speed")
	world.upgrade_engine()
	check(world.engine_level == 1 and world.inventory.wood == 0, "upgrade cannot be purchased twice")
	world.save_game()
	world.queue_free()
	await process_frame
	world = new_world()
	check(world.engine_level == 1 and world.van.speed > world.van.SPEED, "engine upgrade persists")
	var legacy: Dictionary = world.SaveGame.read_save(path)
	legacy.erase("engine_level")
	legacy.erase("building_states")
	legacy.erase("building_id")
	legacy.erase("building_floor")
	legacy.inventory.erase("food")
	check(world.validate_save(legacy), "older saves remain valid")
	world.open_checkpoint_menu()
	world.checkpoint_input(KEY_N)
	world.checkpoint_input(KEY_N)
	check(world.engine_level == 0 and world.building_states.is_empty() and world.inventory.food == 0, "new game resets exploration and upgrade")
	world.queue_free()
	DirAccess.remove_absolute(path)
	if failures.is_empty():
		print("PASS: weighted buildings, two floors, loot persistence, transitions and engine upgrade")
	quit(0 if failures.is_empty() else 1)
