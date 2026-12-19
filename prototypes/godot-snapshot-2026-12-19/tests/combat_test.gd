extends SceneTree

var failures: Array[String] = []
var path := "/private/tmp/starx_combat_%d.json" % OS.get_process_id()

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
	root.add_child(world)
	return world

func run_tests() -> void:
	var world = new_world()
	world.player.position = Vector2(-100, 0)
	world.zombie.position = Vector2(-62, 0)
	await physics_frame
	world.zombie.set_enabled(true, false)
	check(world.selected_weapon == "fists", "start with fists")
	world.player.facing = Vector2.LEFT
	key(world, KEY_SPACE)
	check(world.zombie.health == 100, "fists miss behind player")
	world.attack_cooldown = 0
	world.player.facing = Vector2.RIGHT
	key(world, KEY_SPACE)
	check(world.zombie.health == 80, "fists damage zombie in range")
	key(world, KEY_SPACE)
	check(world.zombie.health == 80, "attack cooldown prevents repeated hits")
	world.attack_cooldown = 0
	world.peaceful_mode = true
	key(world, KEY_SPACE)
	check(world.zombie.health == 80, "peaceful mode prevents damage")
	world.peaceful_mode = false
	world.attack_cooldown = 0
	key(world, KEY_2)
	check(world.selected_weapon == "fists", "cannot select uncrafted bat")
	world.enter_interior()
	world.inventory.wood = 1
	world.inventory.metal = 1
	key(world, KEY_B)
	check(not world.owned_weapons.bat and world.inventory.wood == 1, "bat requires enough wood")
	world.inventory.wood = 3
	world.inventory.metal = 2
	key(world, KEY_B)
	check(world.owned_weapons.bat and world.selected_weapon == "bat" and world.inventory.wood == 1, "craft bat and spend materials")
	key(world, KEY_K)
	check(world.owned_weapons.knife and world.selected_weapon == "knife" and world.inventory.wood == 0 and world.inventory.metal == 0, "craft knife and spend materials")
	world.leave_interior()
	world.player.position = Vector2(-100, 0)
	world.zombie.position = Vector2(-50, 0)
	world.player.facing = Vector2.RIGHT
	world.zombie.set_enabled(true, false)
	world.attack_cooldown = 0
	key(world, KEY_SPACE)
	check(world.zombie.health == 50, "knife hits at knife range")
	key(world, KEY_2)
	world.attack_cooldown = 0
	key(world, KEY_SPACE)
	check(world.zombie.health == 10 and world.selected_weapon == "bat", "bat hits and can be selected")
	world.attack_cooldown = 0
	key(world, KEY_SPACE)
	check(world.zombie.health == 0 and world.zombie.respawn_remaining > 0, "defeat zombie and start respawn timer")
	world.save_game()
	world.queue_free()
	await process_frame
	world = new_world()
	check(world.owned_weapons.bat and world.owned_weapons.knife and world.selected_weapon == "bat", "weapons persist after reload")
	check(world.zombie.health == 0 and world.zombie.respawn_remaining > 0, "defeated zombie stays defeated on reload")
	world.zombie.tick_respawn(31.0, world.player.position)
	check(world.zombie.health == 100, "zombie eventually returns")
	var legacy: Dictionary = world.SaveGame.read_save(path)
	legacy.erase("owned_weapons")
	legacy.erase("selected_weapon")
	legacy.erase("zombie_health")
	legacy.erase("zombie_respawn")
	check(world.validate_save(legacy), "older saves remain valid")
	world.queue_free()
	DirAccess.remove_absolute(path)
	if failures.is_empty():
		print("PASS: fists, bat and knife combat, crafting, peaceful mode, saves and zombie return")
	quit(0 if failures.is_empty() else 1)
