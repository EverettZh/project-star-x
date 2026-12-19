extends SceneTree

var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("run_tests")

func check(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)
		push_error("FAIL: " + description)

func send_key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)

func run_tests() -> void:
	var world = load("res://scenes/main.tscn").instantiate()
	world.save_path = "/private/tmp/starx_smoke_%d.json" % OS.get_process_id()
	root.add_child(world)
	await physics_frame
	for pair in [[KEY_W, "move_up"], [KEY_A, "move_left"], [KEY_S, "move_down"], [KEY_D, "move_right"], [KEY_E, "interact"], [KEY_F, "interior"]]:
		var key_event := InputEventKey.new()
		key_event.physical_keycode = pair[0]
		key_event.pressed = true
		check(key_event.is_action(pair[1]), "physical key matches " + pair[1])
	var start: Vector2 = world.player.position
	send_key(KEY_D, true)
	for i in range(10):
		await physics_frame
	send_key(KEY_D, false)
	check(world.player.position.x > start.x, "WASD moves the player")
	world.player.position = world.van.position + Vector2(-50, 0)
	world.interact()
	check(world.in_van and world.van.active and not world.player.visible, "enter van")
	world.start_engine()
	world._physics_process(world.audio_controller.engine_start_player.stream.get_length() + 0.1)
	var van_start: Vector2 = world.van.position
	send_key(KEY_D, true)
	for i in range(10):
		await physics_frame
	send_key(KEY_D, false)
	check(world.van.position.x > van_start.x, "WASD moves the van")
	world.interact()
	check(not world.in_van and world.player.visible and not world.van.active, "exit van")
	var box = world.containers[0]
	world.player.position = box.position + Vector2(0, 40)
	world.interact()
	check(world.inventory.wood == 3 and box.depleted, "collect wood")
	world.interact()
	check(world.inventory.wood == 3, "container cannot be collected twice")
	var metal_box = world.containers[1]
	world.player.position = metal_box.position + Vector2(0, 40)
	world.interact()
	check(world.inventory.metal == 2, "collect metal")
	world.player.position = Vector2(-340, -75)
	await physics_frame
	Input.action_press("move_up")
	for i in range(30):
		await physics_frame
	Input.action_release("move_up")
	check(world.player.position.y >= -95.0, "player collides with building")
	world.player.position = world.van.position + Vector2(-50, 0)
	var open_interior := InputEventAction.new()
	open_interior.action = "interior"
	open_interior.pressed = true
	world._unhandled_input(open_interior)
	check(world.inside and world.player.visible and not world.van.active, "enter camper interior")
	await process_frame
	await process_frame
	check("Rug" in world.furniture_label.text, "interior controls appear")
	var interior_start: Vector2 = world.player.position
	send_key(KEY_W, true)
	for i in range(10):
		await physics_frame
	send_key(KEY_W, false)
	check(world.player.position.y < interior_start.y, "WASD moves the player inside the camper")
	var room = world.interior
	world.inventory.wood = 0
	world.inventory.metal = 0
	room.select_item(1)
	room.place()
	check(room.furnishings.is_empty(), "cannot place furniture without materials")
	world.inventory.wood = 10
	world.inventory.metal = 10
	var key_event := InputEventKey.new()
	key_event.physical_keycode = KEY_SPACE
	key_event.pressed = true
	world._unhandled_input(key_event)
	check(room.furnishings.size() == 1 and world.inventory.wood == 9 and world.inventory.metal == 9, "keyboard placement deducts chair materials")
	room.place()
	check(world.inventory.wood == 9 and room.furnishings.size() == 1, "occupied spot cannot consume materials")
	for i in range(2):
		room.move_cursor(Vector2i.RIGHT)
		room.place()
	room.move_cursor(Vector2i.RIGHT)
	room.place()
	check(room.count_item(1) == 3 and world.inventory.wood == 7, "chair limit is three")
	room.select_item(0)
	room.place()
	room.move_cursor(Vector2i.RIGHT)
	room.place()
	room.move_cursor(Vector2i.RIGHT)
	room.place()
	check(room.count_item(0) == 2 and world.inventory.wood == 5, "rug limit is two")
	room.move_cursor(Vector2i.LEFT)
	key_event.physical_keycode = KEY_X
	world._unhandled_input(key_event)
	check(room.count_item(0) == 1 and world.inventory.wood == 6, "keyboard removal returns materials")
	world._unhandled_input(open_interior)
	check(not world.inside and world.in_van and world.van.active, "return to driving")
	world.enter_interior()
	check(room.count_item(1) == 3 and room.count_item(0) == 1, "furnishings remain after driving")
	send_key(KEY_E, true)
	await process_frame
	await process_frame
	send_key(KEY_E, false)
	check(not world.inside and not world.in_van and world.player.visible, "E exits interior to outdoors")
	world.enter_interior()
	await physics_frame
	check(world.inside, "entering the interior does not immediately trigger the doorway")
	var old_count: int = room.furnishings.size()
	room.cursor = Vector2i(6, 7)
	room.place()
	check(room.furnishings.size() == old_count, "doorway stays clear of furniture")
	room.cursor = Vector2i(0, 3)
	room.place()
	check(room.furnishings.size() == old_count, "front seats stay clear of furniture")
	send_key(KEY_S, true)
	for i in range(20):
		await physics_frame
	send_key(KEY_S, false)
	check(not world.inside and not world.in_van and world.player.visible, "walking through the doorway exits the camper")
	if failures.is_empty():
		print("PASS: movement, van, resources, collision, camper interior, and furnishings")
	DirAccess.remove_absolute(world.save_path)
	world.queue_free()
	quit(0 if failures.is_empty() else 1)
