extends SceneTree

var failures: Array[String] = []
var path := "/private/tmp/starx_outlines_%d.json" % OS.get_process_id()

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
	await process_frame
	check(world.player.sprite_outline != null and world.zombie.sprite_outline != null, "character and enemy have outline nodes")
	check(world.player.sprite_outline.outline_material.get_shader_parameter("outline_color") != world.zombie.sprite_outline.outline_material.get_shader_parameter("outline_color"), "character and enemy use different colors")
	var colors: Dictionary = world.ResourceContainer.RARITY_COLORS
	var distinct := {}
	for rarity in ["common", "uncommon", "rare", "epic", "legendary"]:
		distinct[colors[rarity]] = true
	check(distinct.size() == 5, "rarity colors are distinct")
	for box in world.containers:
		check(box.rarity == "common", "roadside resources start common")
	world.enter_building("warehouse")
	for floor_entries in world.building_states.warehouse:
		for entry in floor_entries:
			check(entry.rarity == "common", "generated building resources are common")
	world.building_states.warehouse[0][0].rarity = "rare"
	world.building_room.show_floor("warehouse", 0, world.building_states.warehouse[0])
	check(world.building_room.boxes[0].rarity == "rare", "future rarity reaches container outline")
	world.save_game()
	var data: Dictionary = world.SaveGame.read_save(path)
	check(world.validate_save(data), "rarity is valid save data")
	data.building_states.warehouse[0][1].erase("rarity")
	check(world.validate_save(data), "older loot without rarity remains valid")
	data.building_states.warehouse[0][2].rarity = "unknown"
	check(not world.validate_save(data), "unrecognized rarity is rejected")
	world.queue_free()
	await process_frame
	world = new_world()
	check(world.in_building and world.building_room.boxes[0].rarity == "rare", "rarity persists on load")
	world.queue_free()
	DirAccess.remove_absolute(path)
	if failures.is_empty():
		print("PASS: entity outlines, rarity colors, common loot, and save compatibility")
	quit(0 if failures.is_empty() else 1)
