extends SceneTree

var failures: Array[String] = []
var path := "/private/tmp/starx_areas_%d.json" % OS.get_process_id()
var prefix := "/private/tmp/starx_areas_slot_%d_" % OS.get_process_id()

func _initialize() -> void:
	call_deferred("run_tests")

func check(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)
		push_error("FAIL: " + description)

func key(world, code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	world._unhandled_input(event)

func new_world():
	var world = load("res://scenes/main.tscn").instantiate()
	world.save_path = path
	world.checkpoint_prefix = prefix
	root.add_child(world)
	return world

func run_tests() -> void:
	var world = new_world()
	await physics_frame
	world.inventory.wood = 4
	world.inventory.metal = 2
	world.inventory.food = 3
	world.owned_weapons.bat = true
	world.selected_weapon = "bat"
	key(world, KEY_I)
	check(world.bag_open and world.bag.visible and not world.player.active, "open bag and pause walking")
	check(world.bag.details.wood.text == "x 4" and world.bag.details.food.text == "x 3", "bag shows collected resources")
	check(world.bag.details.bat.text == "Equipped" and world.bag.details.knife.text == "Not crafted", "bag shows owned equipment")
	key(world, KEY_ESCAPE)
	check(not world.bag_open and world.player.active, "close bag and resume movement")
	world.containers[0].depleted = true
	world.building_states.roadside_home = world.BuildingInterior.generate_contents("home", RandomNumberGenerator.new())
	world.building_states.roadside_home[0][0].depleted = true
	world.zombie.health = 60
	world.in_van = true
	world.player.set_active(false)
	world.van.active = true
	world.van.engine_ready = true
	world.van.position = Vector2(0, 10)
	key(world, KEY_T)
	check(world.area == 1, "cannot travel away from road end")
	world.van.position = Vector2(630, 10)
	key(world, KEY_T)
	check(world.area == 2 and world.in_van and world.van.position.x < -500, "drive to second area")
	check(world.containers.size() == 4 and world.containers[0].position == Vector2(-325, -120), "second area has its own formation")
	check(world.zombie.health == 100 and not world.containers[0].depleted, "second area has separate resources and zombie")
	world.containers[1].depleted = true
	world.building_states.pine_home = world.BuildingInterior.generate_contents("home", RandomNumberGenerator.new())
	world.building_states.pine_home[1][0].depleted = true
	world.zombie.health = 40
	world.save_game()
	world.queue_free()
	await process_frame
	world = new_world()
	check(world.area == 2 and world.in_van and world.containers[1].depleted, "reload in second area with resources collected")
	check(not world.van.engine_ready, "loaded van requires starting the engine")
	world.van.engine_ready = true
	check(world.building_states.pine_home[1][0].depleted and world.zombie.health == 40, "reload second area building and zombie state")
	world.open_bag()
	check(not world.van.active, "bag stops moving vehicle")
	world.close_bag()
	check(world.van.active, "closing bag resumes driving")
	world.van.position = Vector2(-630, 10)
	world.travel_area()
	check(world.area == 1 and world.containers[0].depleted and world.zombie.health == 60, "return restores first area resources and zombie")
	check(world.building_states.roadside_home[0][0].depleted, "first area building state persists")
	world.van.position = Vector2(630, 10)
	world.travel_area()
	check(world.area == 2 and world.containers[1].depleted and world.zombie.health == 40, "second area state remains after returning")
	world.open_checkpoint_menu()
	world.checkpoint_input(KEY_1)
	world.checkpoint_input(KEY_S)
	world.close_checkpoint_menu()
	world.van.position = Vector2(-630, 10)
	world.travel_area()
	check(world.area == 1, "return to first area before loading checkpoint")
	world.open_checkpoint_menu()
	world.checkpoint_input(KEY_1)
	world.checkpoint_input(KEY_L)
	world.checkpoint_input(KEY_L)
	check(world.area == 2 and world.containers[1].depleted, "checkpoint restores a different area")
	world.checkpoint_input(KEY_N)
	world.checkpoint_input(KEY_N)
	check(world.area == 1 and not world.area_containers.has("2") and not world.containers[0].depleted and world.inventory.wood == 0, "new game resets areas and bag")
	world.queue_free()
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute("%s1.json" % prefix)
	if failures.is_empty():
		print("PASS: bag display, travel in both directions, per-area persistence, reload and reset")
	quit(0 if failures.is_empty() else 1)
