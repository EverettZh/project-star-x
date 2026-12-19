extends SceneTree

var failures: Array[String] = []
var heard: Array[String] = []
var save_path := "/private/tmp/starx_effects_save_%d.json" % OS.get_process_id()
var settings_path := "/private/tmp/starx_effects_settings_%d.cfg" % OS.get_process_id()

func _initialize() -> void:
	call_deferred("run_tests")

func check(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)
		push_error("FAIL: " + description)

func record(effect_name: String) -> void:
	heard.append(effect_name)

func run_tests() -> void:
	var world = load("res://scenes/main.tscn").instantiate()
	world.save_path = save_path
	world.audio_settings_path = settings_path
	root.add_child(world)
	var audio = world.audio_controller
	audio.effect_triggered.connect(record)
	await physics_frame
	world.containers[0].interact()
	check(heard.has("pickup"), "collecting resources plays pickup sound")
	world.enter_building("warehouse")
	check(heard.has("door"), "entering a building plays door sound")
	heard.clear()
	world.player.global_position = world.building_room.to_global(world.building_room.STAIRS + Vector2(0, 40))
	world.interact()
	world.player.global_position = world.building_room.to_global(world.building_room.STAIRS + Vector2(0, 40))
	world.interact()
	check(heard.has("stairs_up") and heard.has("stairs_down"), "both stair directions play sounds")
	heard.clear()
	world.leave_building()
	world.enter_interior()
	check(heard.has("door") and heard.has("car_door"), "building exit and camper entry play distinct door sounds")
	world.inventory.wood = 3
	world.inventory.metal = 2
	heard.clear()
	world.upgrade_engine()
	check(heard.has("upgrade"), "upgrading plays sound")
	world.interior.furnishings[Vector2i(7, 3)] = 1
	world.interior.sync_collisions()
	world.player.global_position = world.interior.to_global(world.interior.cell_center(Vector2i(7, 3)) + Vector2(-35, 0))
	heard.clear()
	world.interact()
	world.interact()
	check(heard.count("sit") == 2, "sitting and standing play sounds")
	heard.clear()
	audio.update_world_audio(0.4, true, false, false, false)
	check(heard.has("footstep"), "walking triggers footsteps")
	heard.clear()
	audio.update_world_audio(0.5, false, false, true, true)
	check(heard.has("zombie") and heard.has("zombie_step"), "nearby moving zombie triggers growls and footsteps")
	check(is_equal_approx(audio.zombie_timer, 5.0 / 1.5), "zombie growls occur 50 percent more frequently")
	heard.clear()
	audio.update_world_audio(3.3, false, false, true, false)
	check(not heard.has("zombie"), "growl waits for its interval")
	audio.update_world_audio(0.1, false, false, true, false)
	check(heard.has("zombie"), "growl repeats after the faster interval")
	world.start_driving()
	world.van.velocity = Vector2.ZERO
	heard.clear()
	world._physics_process(0.4)
	check(not audio.engine_active and not audio.engine_player.playing and not audio.engine_start_player.playing and not heard.has("engine_start"), "stationary van has no engine sound")
	Input.action_press("move_right")
	world.van._physics_process(0.1)
	check(world.van.velocity == Vector2.ZERO, "van cannot move before starting")
	Input.action_release("move_right")
	world.update_hint()
	check(world.engine_button.visible and not world.engine_button.disabled, "start button is available in the driver's seat")
	var start_key := InputEventKey.new()
	start_key.physical_keycode = KEY_R
	start_key.pressed = true
	world._unhandled_input(start_key)
	world.engine_button.pressed.emit()
	check(heard.count("engine_start") == 1 and world.van.engine_ready, "starting plays the cue once and immediately enables driving")
	check(is_equal_approx(audio.engine_start_player.pitch_scale, 1.5) and is_equal_approx(world.engine_start_remaining, audio.engine_start_player.stream.get_length() / 1.5), "start sound plays 50 percent faster and indicator matches its duration")
	check(world.engine_button.disabled, "start button is disabled during ignition")
	Input.action_press("move_right")
	world.van._physics_process(0.1)
	check(world.van.velocity.x > 0, "van can drive while the start cue plays")
	Input.action_release("move_right")
	world.van.velocity = Vector2.ZERO
	world._physics_process(audio.engine_start_player.stream.get_length() + 0.1)
	check(world.van.engine_ready, "engine remains ready when the start cue finishes")
	world.van.velocity = Vector2(100, 0)
	world._physics_process(0.4)
	check(audio.engine_active and heard.count("engine_start") == 1 and audio.engine_player.volume_db == -30.0, "movement starts running engine without repeating ignition")
	world._physics_process(0.4)
	check(heard.count("engine_start") == 1, "start cue does not repeat while moving")
	world.van.velocity = Vector2.ZERO
	world._physics_process(0.1)
	check(not audio.engine_active and not audio.engine_player.playing and not audio.engine_start_player.playing, "engine stops immediately when motion stops")
	world.van.velocity = Vector2(100, 0)
	world._physics_process(0.4)
	check(heard.count("engine_start") == 1, "start cue does not repeat after stopping")
	world.open_bag()
	world._physics_process(0.5)
	check(not audio.engine_active, "opening bag stops engine sound")
	world.close_bag()
	check(world.van.engine_ready, "engine stays started through bag menu")
	heard.clear()
	check(world.exit_van() and heard.has("car_door"), "exiting the car plays the car-door sound")
	check(not world.van.engine_ready, "exiting turns the engine off")
	world.player.position = Vector2(-100, 0)
	world.zombie.position = Vector2(-62, 0)
	world.zombie.set_enabled(true, false)
	world.player.facing = Vector2.RIGHT
	world.attack_cooldown = 0
	heard.clear()
	world.attack_with_weapon()
	check(heard.has("swing") and heard.has("impact"), "successful attack plays swing and impact")
	world.health = 100
	heard.clear()
	world._on_zombie_attack()
	check(heard.has("impact") and heard.has("zombie"), "zombie attack plays impact and vocal sound")
	world.player.position = Vector2(-100, 0)
	world.zombie.position = Vector2(100, 0)
	world.zombie.velocity = Vector2(-78, 0)
	audio.zombie_step_timer = 0
	audio.zombie_timer = 0
	heard.clear()
	world._physics_process(0.3)
	check(heard.has("zombie") and heard.has("zombie_step"), "nearby moving zombie produces both sounds outdoors")
	world.peaceful_mode = true
	heard.clear()
	world._physics_process(1.0)
	check(not heard.has("zombie") and not heard.has("zombie_step"), "peaceful mode stops zombie sounds")
	world.peaceful_mode = false
	if DisplayServer.get_name() != "headless":
		var effects_bus := AudioServer.get_bus_index("Effects")
		var capture := AudioEffectCapture.new()
		capture.buffer_length = 1.0
		AudioServer.add_bus_effect(effects_bus, capture)
		for voice in audio.effect_players:
			voice.stop()
		world.in_van = true
		world.van.active = true
		world.van.position = Vector2(0, 10)
		world.player.set_active(false)
		heard.clear()
		world.start_engine()
		Input.action_press("move_right")
		await create_timer(0.3).timeout
		check(audio.engine_start_player.playing and heard.count("engine_start") == 1 and world.van.velocity.x > 0, "start sound plays while the van moves")
		await create_timer(audio.engine_start_player.stream.get_length()).timeout
		capture.clear_buffer()
		await create_timer(0.25).timeout
		var frames := capture.get_buffer(capture.get_frames_available())
		var peak := 0.0
		for frame in frames:
			peak = maxf(peak, maxf(absf(frame.x), absf(frame.y)))
		check(audio.engine_player.playing and peak > 0.001, "moving car produces non-silent engine audio")
		Input.action_release("move_right")
		await create_timer(0.15).timeout
		check(not audio.engine_player.playing and not audio.engine_start_player.playing, "desktop motor audio stops with the van")
		audio.play_effect("pickup")
		var playing := false
		for voice in audio.effect_players:
			playing = playing or voice.playing
		check(playing, "one-shot effects play in desktop game")
	world.queue_free()
	await process_frame
	DirAccess.remove_absolute(save_path)
	DirAccess.remove_absolute(settings_path)
	if failures.is_empty():
		print("PASS: car and room doors, stairs, audible engine, zombie movement, effects and combat")
	quit(0 if failures.is_empty() else 1)
