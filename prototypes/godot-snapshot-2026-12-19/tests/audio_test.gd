extends SceneTree

var failures: Array[String] = []
var save_path := "/private/tmp/starx_audio_save_%d.json" % OS.get_process_id()
var settings_path := "/private/tmp/starx_audio_settings_%d.cfg" % OS.get_process_id()

func _initialize() -> void:
	call_deferred("run_tests")

func check(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)
		push_error("FAIL: " + description)

func new_world():
	var world = load("res://scenes/main.tscn").instantiate()
	world.save_path = save_path
	world.audio_settings_path = settings_path
	root.add_child(world)
	return world

func run_tests() -> void:
	var world = new_world()
	var controller = world.audio_controller
	var music_index := AudioServer.get_bus_index("Music")
	var master_index := AudioServer.get_bus_index("Master")
	var effects_index := AudioServer.get_bus_index("Effects")
	check(music_index >= 0 and effects_index >= 0, "music and effects have separate buses")
	check(not controller.music_muted and not controller.effects_muted and not controller.master_muted, "audio defaults to on")
	check(controller.music_player.stream is AudioStreamWAV, "music stream is loaded")
	check(controller.music_player.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD and controller.music_player.stream.loop_end > 0, "music loops")
	if DisplayServer.get_name() != "headless":
		check(controller.music_player.playing, "music plays in the desktop game")
		controller.music_player.seek(31.9)
		await create_timer(0.45).timeout
		check(controller.music_player.playing and controller.music_player.get_playback_position() < 2.0, "music continues through the loop boundary")
	world.music_button.button_pressed = true
	check(controller.music_muted and AudioServer.is_bus_mute(music_index), "music button mutes music")
	check(not AudioServer.is_bus_mute(master_index), "music mute does not mute all sound")
	world.effects_button.button_pressed = true
	check(controller.effects_muted and AudioServer.is_bus_mute(effects_index), "effects button mutes effects")
	world.master_button.button_pressed = true
	check(controller.master_muted and AudioServer.is_bus_mute(master_index), "master button mutes all audio")
	world.music_button.button_pressed = false
	check(not controller.music_muted and not AudioServer.is_bus_mute(music_index) and AudioServer.is_bus_mute(master_index), "music and master settings are independent")
	world.music_button.button_pressed = true
	world.open_checkpoint_menu()
	world.checkpoint_input(KEY_N)
	world.checkpoint_input(KEY_N)
	check(controller.music_muted and controller.effects_muted and controller.master_muted, "new game does not reset audio preferences")
	world.queue_free()
	await process_frame
	world = new_world()
	controller = world.audio_controller
	check(controller.music_muted and controller.effects_muted and controller.master_muted, "mute preferences persist across restart")
	check(world.music_button.button_pressed and world.effects_button.button_pressed and world.master_button.button_pressed, "buttons reflect saved preferences")
	world.master_button.button_pressed = false
	check(not AudioServer.is_bus_mute(master_index) and AudioServer.is_bus_mute(music_index) and AudioServer.is_bus_mute(effects_index), "unmuting master preserves music and effects mute")
	world.queue_free()
	await process_frame
	var old_settings := ConfigFile.new()
	old_settings.set_value("audio", "music_muted", true)
	old_settings.set_value("audio", "master_muted", false)
	old_settings.save(settings_path)
	world = new_world()
	check(world.audio_controller.music_muted and not world.audio_controller.effects_muted, "older audio settings keep effects on by default")
	world.queue_free()
	await process_frame
	DirAccess.remove_absolute(save_path)
	DirAccess.remove_absolute(settings_path)
	if failures.is_empty():
		print("PASS: music loop, desktop playback, independent mute controls, and saved preferences")
	quit(0 if failures.is_empty() else 1)
