extends SceneTree

var failures: Array[String] = []
var path := "/private/tmp/starx_animation_%d.json" % OS.get_process_id()

func _initialize() -> void:
	call_deferred("run_tests")

func check(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)
		push_error("FAIL: " + description)

func run_tests() -> void:
	var world = load("res://scenes/main.tscn").instantiate()
	world.save_path = path
	root.add_child(world)
	world.peaceful_mode = true
	world.player.position = Vector2(-100, 0)
	await physics_frame
	for pair in [["move_up", "back"], ["move_left", "left"], ["move_right", "right"], ["move_down", "front"]]:
		Input.action_press(pair[0])
		await physics_frame
		await physics_frame
		Input.action_release(pair[0])
		check(world.player.view_direction() == pair[1], "movement selects " + pair[1] + " view")
	world.player.show_attack(68.0, "bat")
	check(world.player.attack_weapon == "bat" and world.player.attack_flash > 0, "bat swing starts")
	await create_timer(0.35).timeout
	check(world.player.attack_flash == 0.0, "attack animation ends")
	world.player.show_attack(54.0, "knife")
	check(world.player.attack_weapon == "knife" and world.player.attack_reach == 54.0, "knife swing uses equipped weapon")
	world.player.set_sitting(true)
	check(world.player.sitting and not world.player.active, "sitting still disables movement")
	world.player.set_sitting(false)
	check(world.player.active, "standing restores movement")
	world.queue_free()
	DirAccess.remove_absolute(path)
	if failures.is_empty():
		print("PASS: four movement views, weapon swings, timing and sitting")
	quit(0 if failures.is_empty() else 1)
