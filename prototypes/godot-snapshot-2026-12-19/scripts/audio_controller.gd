extends Node

signal settings_changed
signal settings_save_failed
signal effect_triggered(name: String)

const MUSIC = preload("res://assets/audio/roadside-theme-v1.wav")
const EFFECTS := {
	"door": preload("res://assets/audio/effects/door.wav"),
	"car_door": preload("res://assets/audio/effects/car_door.wav"),
	"stairs_up": preload("res://assets/audio/effects/stairs_up.wav"),
	"stairs_down": preload("res://assets/audio/effects/stairs_down.wav"),
	"zombie_step": preload("res://assets/audio/effects/zombie_step.wav"),
	"footstep": preload("res://assets/audio/effects/footstep.wav"),
	"pickup": preload("res://assets/audio/effects/pickup.wav"),
	"upgrade": preload("res://assets/audio/effects/upgrade.wav"),
	"sit": preload("res://assets/audio/effects/sit.wav"),
	"zombie": preload("res://assets/audio/effects/zombie.wav"),
	"swing": preload("res://assets/audio/effects/swing.wav"),
	"impact": preload("res://assets/audio/effects/impact.wav"),
}
const ENGINE = preload("res://assets/audio/effects/engine.wav")
const ENGINE_START = preload("res://assets/audio/effects/car_start_snakebarney.mp3")
const EFFECT_VOLUME := {
	"door": -12.0, "car_door": -12.0, "stairs_up": -14.0, "stairs_down": -14.0,
	"footstep": -20.0, "zombie_step": -17.0, "pickup": -19.0, "upgrade": -17.0,
	"sit": -20.0, "zombie": -15.0, "swing": -20.0, "impact": -18.0,
}
const DEFAULT_SETTINGS_PATH := "user://audio_settings.cfg"

var settings_path := DEFAULT_SETTINGS_PATH
var music_muted := false
var effects_muted := false
var master_muted := false
var music_player: AudioStreamPlayer
var engine_player: AudioStreamPlayer
var engine_start_player: AudioStreamPlayer
var effect_players: Array[AudioStreamPlayer] = []
var next_effect_player := 0
var engine_active := false
var engine_fade := 0.0
var footstep_timer := 0.0
var zombie_timer := 0.25
var zombie_step_timer := 0.0

func _ready() -> void:
	_ensure_bus("Music")
	_ensure_bus("Effects")
	_load_settings()
	_apply_settings()
	music_player = AudioStreamPlayer.new()
	music_player.name = "BackgroundMusic"
	music_player.bus = "Music"
	music_player.volume_db = -14.0
	music_player.stream = _looping_stream(MUSIC)
	add_child(music_player)
	engine_player = AudioStreamPlayer.new()
	engine_player.name = "Engine"
	engine_player.bus = "Effects"
	engine_player.volume_db = -60.0
	engine_player.stream = _looping_stream(ENGINE)
	add_child(engine_player)
	engine_start_player = AudioStreamPlayer.new()
	engine_start_player.name = "EngineStart"
	engine_start_player.bus = "Effects"
	engine_start_player.volume_db = -4.0
	engine_start_player.pitch_scale = 1.5
	engine_start_player.stream = ENGINE_START
	add_child(engine_start_player)
	for i in range(8):
		var voice := AudioStreamPlayer.new()
		voice.bus = "Effects"
		add_child(voice)
		effect_players.append(voice)
	# Headless Godot has no audible output; its dummy driver can retain looping
	# WAV playbacks at shutdown. Streams remain configured for headless tests.
	if DisplayServer.get_name() != "headless":
		music_player.play()

func _looping_stream(original: AudioStreamWAV) -> AudioStreamWAV:
	var stream: AudioStreamWAV = original.duplicate()
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = int(round(stream.get_length() * stream.mix_rate))
	return stream

func _exit_tree() -> void:
	for voice in effect_players:
		voice.stop()
		voice.stream = null
	for player in [music_player, engine_player, engine_start_player]:
		if is_instance_valid(player):
			player.stop()
			player.stream = null

func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) < 0:
		AudioServer.add_bus()
		var index := AudioServer.get_bus_count() - 1
		AudioServer.set_bus_name(index, bus_name)
		AudioServer.set_bus_send(index, "Master")

func play_effect(effect_name: String) -> void:
	if not EFFECTS.has(effect_name):
		return
	effect_triggered.emit(effect_name)
	if DisplayServer.get_name() == "headless":
		return
	var voice: AudioStreamPlayer = effect_players[next_effect_player]
	next_effect_player = (next_effect_player + 1) % effect_players.size()
	voice.stop()
	voice.stream = EFFECTS[effect_name]
	voice.volume_db = EFFECT_VOLUME[effect_name]
	voice.play()

func play_engine_start() -> void:
	effect_triggered.emit("engine_start")
	if DisplayServer.get_name() != "headless":
		engine_start_player.play()

func stop_engine_start() -> void:
	engine_start_player.stop()

func update_world_audio(delta: float, walking: bool, driving: bool, zombie_near: bool, zombie_moving: bool) -> void:
	if walking:
		footstep_timer -= delta
		if footstep_timer <= 0.0:
			play_effect("footstep")
			footstep_timer = 0.38
	else:
		footstep_timer = 0.0
	# The running motor plays only while the van is moving.
	if driving:
		if not engine_active:
			engine_active = true
			if DisplayServer.get_name() != "headless":
				engine_player.play()
		engine_fade = move_toward(engine_fade, 1.0, delta * 4.0)
		engine_player.volume_db = -30.0 + linear_to_db(maxf(engine_fade, 0.001))
		engine_player.pitch_scale = 1.04
	else:
		engine_active = false
		engine_fade = 0.0
		if engine_player.playing:
			engine_player.stop()
	if zombie_near:
		zombie_timer -= delta
		if zombie_timer <= 0.0:
			play_effect("zombie")
			zombie_timer = 5.0 / 1.5
		if zombie_moving:
			zombie_step_timer -= delta
			if zombie_step_timer <= 0.0:
				play_effect("zombie_step")
				zombie_step_timer = 0.65
		else:
			zombie_step_timer = 0.0
	else:
		zombie_timer = 0.25
		zombie_step_timer = 0.0

func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(settings_path) != OK:
		return
	var saved_music: Variant = config.get_value("audio", "music_muted", false)
	var saved_effects: Variant = config.get_value("audio", "effects_muted", false)
	var saved_master: Variant = config.get_value("audio", "master_muted", false)
	if saved_music is bool:
		music_muted = saved_music
	if saved_effects is bool:
		effects_muted = saved_effects
	if saved_master is bool:
		master_muted = saved_master

func _apply_settings() -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), music_muted)
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Effects"), effects_muted)
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), master_muted)

func set_music_muted(value: bool) -> void:
	music_muted = value
	_update_settings()

func set_effects_muted(value: bool) -> void:
	effects_muted = value
	_update_settings()

func set_master_muted(value: bool) -> void:
	master_muted = value
	_update_settings()

func _update_settings() -> void:
	_apply_settings()
	var config := ConfigFile.new()
	config.set_value("audio", "music_muted", music_muted)
	config.set_value("audio", "effects_muted", effects_muted)
	config.set_value("audio", "master_muted", master_muted)
	if config.save(settings_path) != OK:
		settings_save_failed.emit()
	settings_changed.emit()
