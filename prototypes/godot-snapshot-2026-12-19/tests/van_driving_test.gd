extends SceneTree

var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("run_tests")

func check(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)
		push_error("FAIL: " + description)

func run_tests() -> void:
	var scene := Node2D.new()
	root.add_child(scene)
	var van = load("res://scripts/van.gd").new()
	scene.add_child(van)
	van.active = true
	van.engine_ready = true
	await physics_frame
	for entry in [["move_left", Vector2.LEFT], ["move_right", Vector2.RIGHT], ["move_up", Vector2.UP], ["move_down", Vector2.DOWN]]:
		Input.action_press(entry[0])
		van._physics_process(0.1)
		check(van.velocity.is_equal_approx(entry[1] * van.speed), "%s moves in that direction" % entry[0])
		check(is_zero_approx(van.rotation), "sprite stays in its original orientation")
		if entry[0] == "move_left" or entry[0] == "move_right":
			check(van.facing_right == (entry[0] == "move_right") and van.outline.scale.x == (-1.0 if van.facing_right else 1.0), "camper and outline face the horizontal direction of travel")
		else:
			check(van.facing == ("up" if entry[0] == "move_up" else "down") and van.outline.image == van.CAMPER_DIRECTIONS, "straight vertical travel selects the matching camper view")
			if entry[0] == "move_up":
				check(van.vertical_source().position.x >= 2.0 * van.DIRECTION_FRAME.x + 8.0 and van.outline.source == van.vertical_source(), "upward outline cannot sample neighboring frame")
		Input.action_release(entry[0])
	Input.action_press("move_up")
	Input.action_press("move_right")
	van._physics_process(0.1)
	check(van.velocity.is_equal_approx(Vector2(1, -1).normalized() * van.speed), "diagonal driving is normalized")
	check(van.facing == "right" and van.outline.image == van.OutdoorAtlas.TEXTURE, "diagonal driving uses the original side view")
	Input.action_release("move_up")
	Input.action_release("move_right")
	van._physics_process(0.1)
	check(van.facing == "right", "stopped camper keeps its last view")
	van.engine_ready = false
	Input.action_press("move_right")
	van._physics_process(0.1)
	check(van.velocity == Vector2.ZERO, "van cannot drive before starting")
	Input.action_release("move_right")
	scene.queue_free()
	await process_frame
	if failures.is_empty():
		print("PASS: directional driving, diagonal movement, and engine control")
	quit(0 if failures.is_empty() else 1)
