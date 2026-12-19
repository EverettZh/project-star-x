extends Node2D

const Player = preload("res://scripts/player.gd")
const Van = preload("res://scripts/van.gd")
const ResourceContainer = preload("res://scripts/container.gd")
const CamperInterior = preload("res://scripts/camper_interior.gd")
const SaveGame = preload("res://scripts/save_game.gd")
const BuildingInterior = preload("res://scripts/building_interior.gd")
const Zombie = preload("res://scripts/zombie.gd")
const AreaData = preload("res://scripts/area_data.gd")
const RoadVisual = preload("res://scripts/road_visual.gd")
const ItemIcon = preload("res://scripts/item_icon.gd")
const BagMenu = preload("res://scripts/bag_menu.gd")
const AudioController = preload("res://scripts/audio_controller.gd")
const BUILDINGS := {
	"roadside_home": {"name": "Roadside Home", "type": "home", "door": Vector2(-340, -82), "area": 1},
	"warehouse": {"name": "Warehouse", "type": "warehouse", "door": Vector2(310, -82), "area": 1},
	"small_home": {"name": "Abandoned Home", "type": "home", "door": Vector2(370, 217), "area": 1},
	"pine_home": {"name": "Pine Home", "type": "home", "door": Vector2(-220, -82), "area": 2},
	"pine_warehouse": {"name": "Old Depot", "type": "warehouse", "door": Vector2(280, -87), "area": 2},
	"pine_cottage": {"name": "Cottage", "type": "home", "door": Vector2(390, 217), "area": 2},
}
const INTERACT_DISTANCE := 72.0
const WEAPONS := {
	"fists": {"name": "Fists", "damage": 20, "reach": 46.0, "cooldown": 0.45},
	"bat": {"name": "Bat", "damage": 40, "reach": 68.0, "cooldown": 0.7},
	"knife": {"name": "Knife", "damage": 30, "reach": 54.0, "cooldown": 0.4},
}
var player: CharacterBody2D
var van: CharacterBody2D
var camera: Camera2D
var inventory := {"wood": 0, "metal": 0, "food": 0}
var engine_level := 0
var health := 100
var owned_weapons := {"bat": false, "knife": false}
var selected_weapon := "fists"
var attack_cooldown := 0.0
var peaceful_mode := false
var zombie: CharacterBody2D
var status_label: Label
var notice_label: Label
var notice_time := 0.0
var in_building := false
var current_building := ""
var building_floor := 0
var building_states := {}
var building_room: Node2D
var containers: Array[StaticBody2D] = []
var resource_counts := {}
var bag: PanelContainer
var bag_open := false
var area := 1
var environment: Node2D
var area_containers := {}
var area_zombies := {}
var hint_label: Label
var furniture_label: Label
var in_van := false
var engine_start_remaining := 0.0
var engine_button: Button
var inside := false
var interior: Node2D
var standing_position := Vector2.ZERO
var save_path := SaveGame.DEFAULT_PATH
var save_enabled := true
var autosave_elapsed := 0.0
var save_label: Label
var audio_settings_path := AudioController.DEFAULT_SETTINGS_PATH
var audio_controller: Node
var music_button: Button
var effects_button: Button
var master_button: Button
var checkpoint_prefix := "user://star_x_slot_"
var checkpoint_open := false
var selected_slot := 1
var checkpoint_confirmation := ""
var checkpoint_message := "Choose a slot, then press S to save or L to load."
var checkpoint_panel: PanelContainer
var checkpoint_text: Label

func _ready() -> void:
	build_environment()
	player = Player.new()
	player.position = Vector2(-95, 70)
	add_child(player)
	van = Van.new()
	van.position = Vector2(0, 45)
	add_child(van)
	camera = Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 6.0
	add_child(camera)
	camera.global_position = player.global_position
	interior = CamperInterior.new()
	interior.position = Vector2(3000, 0)
	interior.inventory = inventory
	interior.player = player
	interior.inventory_changed.connect(_on_inventory_changed)
	add_child(interior)
	building_room = BuildingInterior.new()
	building_room.position = Vector2(6000, 0)
	building_room.resource_collected.connect(_on_building_resource)
	add_child(building_room)
	zombie = Zombie.new()
	zombie.position = Vector2(470, 10)
	zombie.target = player
	zombie.attack.connect(_on_zombie_attack)
	zombie.respawned.connect(_on_zombie_respawned)
	add_child(zombie)
	audio_controller = AudioController.new()
	audio_controller.settings_path = audio_settings_path
	add_child(audio_controller)
	build_ui()
	audio_controller.settings_changed.connect(update_audio_buttons)
	audio_controller.settings_save_failed.connect(_on_audio_settings_save_failed)
	update_audio_buttons()
	load_game()
	update_status()
	update_hint()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		save_game()

func _process(delta: float) -> void:
	if checkpoint_open:
		update_checkpoint_menu()
		return
	if bag_open:
		return
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	autosave_elapsed += delta
	if autosave_elapsed >= 5.0:
		autosave_elapsed = 0.0
		save_game()
	if inside:
		camera.global_position = interior.global_position
	elif in_building:
		camera.global_position = building_room.global_position
	else:
		camera.global_position = van.global_position if in_van else player.global_position
	if notice_time > 0:
		notice_time = maxf(0.0, notice_time - delta)
		notice_label.visible = notice_time > 0
	update_status()
	update_hint()

func _physics_process(delta: float) -> void:
	if engine_start_remaining > 0.0 and in_van:
		engine_start_remaining = maxf(0.0, engine_start_remaining - delta)
	if not peaceful_mode and not checkpoint_open and not bag_open and not inside and not in_building:
		zombie.tick_respawn(delta, van.global_position if in_van else player.global_position)
	zombie.set_enabled(not peaceful_mode and not checkpoint_open and not bag_open and not inside and not in_building, peaceful_mode, in_van and not inside and not in_building)
	var walking: bool = player.active and not in_van and player.velocity.length_squared() > 64.0
	var driving: bool = in_van and van.active and not checkpoint_open and not bag_open and van.velocity.length_squared() > 64.0
	var zombie_near: bool = zombie.enabled and not in_van and zombie.global_position.distance_to(player.global_position) < zombie.DETECTION_RANGE
	var zombie_moving: bool = zombie_near and zombie.velocity.length_squared() > 64.0
	audio_controller.update_world_audio(delta, walking, driving, zombie_near, zombie_moving)
	if inside and not checkpoint_open and not bag_open:
		var local_player: Vector2 = interior.to_local(player.global_position)
		if absf(local_player.x) < 42.0 and local_player.y >= 132.0:
			leave_interior()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var menu_key: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		if bag_open:
			if menu_key == KEY_I or menu_key == KEY_ESCAPE:
				close_bag()
			get_viewport().set_input_as_handled()
			return
		if checkpoint_open:
			checkpoint_input(menu_key)
			get_viewport().set_input_as_handled()
			return
		if menu_key == KEY_I:
			open_bag()
			get_viewport().set_input_as_handled()
			return
		if menu_key == KEY_R and in_van:
			start_engine()
			get_viewport().set_input_as_handled()
			return
		if menu_key == KEY_T:
			travel_area()
			get_viewport().set_input_as_handled()
			return
		if menu_key == KEY_M:
			toggle_peaceful()
			get_viewport().set_input_as_handled()
			return
		if menu_key == KEY_P:
			open_checkpoint_menu()
			get_viewport().set_input_as_handled()
			return
	if checkpoint_open or bag_open:
		return
	if not inside and not in_van and event is InputEventKey and event.pressed and not event.echo:
		var combat_key: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		if combat_key in [KEY_1, KEY_2, KEY_3]:
			select_weapon(["fists", "bat", "knife"][combat_key - KEY_1])
			get_viewport().set_input_as_handled()
			return
		if combat_key == KEY_SPACE:
			attack_with_weapon()
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("interior"):
		if in_building:
			return
		if inside and player.sitting:
			interior.message = "Press E to stand up first."
			return
		if inside:
			start_driving()
		elif in_van or player.global_position.distance_to(van.global_position) < INTERACT_DISTANCE:
			enter_interior()
		get_viewport().set_input_as_handled()
		return
	if inside and event is InputEventKey and event.pressed and not event.echo:
		if player.sitting:
			if event.is_action_pressed("interact"):
				interact()
				get_viewport().set_input_as_handled()
			return
		var key: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		if key in [KEY_1, KEY_2, KEY_3]:
			interior.select_item(key - KEY_1)
		elif key == KEY_LEFT:
			interior.move_cursor(Vector2i.LEFT)
		elif key == KEY_RIGHT:
			interior.move_cursor(Vector2i.RIGHT)
		elif key == KEY_UP:
			interior.move_cursor(Vector2i.UP)
		elif key == KEY_DOWN:
			interior.move_cursor(Vector2i.DOWN)
		elif key == KEY_U:
			upgrade_engine()
		elif key == KEY_B:
			craft_weapon("bat")
		elif key == KEY_K:
			craft_weapon("knife")
		elif key == KEY_SPACE:
			interior.place()
		elif key == KEY_X:
			interior.remove()
		else:
			if event.is_action_pressed("interact"):
				interact()
				get_viewport().set_input_as_handled()
			return
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("interact"):
		interact()
		get_viewport().set_input_as_handled()

func interact() -> void:
	if in_building:
		interact_in_building()
		return
	if inside:
		if player.sitting:
			player.global_position = standing_position
			player.set_sitting(false)
			audio_controller.play_effect("sit")
			interior.editing = true
			interior.queue_redraw()
			interior.message = ""
			return
		var chair: Variant = interior.nearest_chair(player.global_position, 55.0)
		if chair != null:
			standing_position = player.global_position
			player.global_position = interior.to_global(interior.cell_center(chair))
			player.set_sitting(true)
			audio_controller.play_effect("sit")
			interior.editing = false
			interior.queue_redraw()
			interior.message = "Resting in your chair. Press E to stand."
		else:
			leave_interior()
		return
	if in_van:
		exit_van()
		return
	for id in BUILDINGS:
		if BUILDINGS[id].area == area and player.global_position.distance_to(BUILDINGS[id].door) < 42.0:
			enter_building(id)
			return
	var nearest: Node2D = null
	var closest := INTERACT_DISTANCE
	if player.global_position.distance_to(van.global_position) < closest:
		nearest = van
		closest = player.global_position.distance_to(van.global_position)
	for box in containers:
		var distance := player.global_position.distance_to(box.global_position)
		if not box.depleted and distance < closest:
			nearest = box
			closest = distance
	if nearest == van:
		in_van = true
		player.set_active(false)
		van.active = true
		audio_controller.play_effect("car_door")
		save_game()
	elif nearest != null:
		nearest.interact()

func enter_building(id: String) -> void:
	if not building_states.has(id):
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		building_states[id] = BuildingInterior.generate_contents(BUILDINGS[id].type, rng)
	current_building = id
	audio_controller.play_effect("door")
	building_floor = 0
	in_building = true
	building_room.show_floor(BUILDINGS[id].type, building_floor, building_states[id][building_floor])
	player.set_active(true)
	player.global_position = building_room.to_global(Vector2(0, 100))
	camera.zoom = Vector2(1.25, 1.25)
	camera.global_position = building_room.global_position
	camera.reset_smoothing()
	save_game()

func interact_in_building() -> void:
	var local: Vector2 = building_room.to_local(player.global_position)
	if local.distance_to(building_room.STAIRS) < 65.0:
		building_floor = 1 - building_floor
		audio_controller.play_effect("stairs_up" if building_floor == 1 else "stairs_down")
		building_room.show_floor(BUILDINGS[current_building].type, building_floor, building_states[current_building][building_floor])
		player.global_position = building_room.to_global(Vector2(215, -35))
		save_game()
		return
	if building_floor == 0 and local.distance_to(building_room.DOOR) < 65.0:
		leave_building()
		return
	var nearest: StaticBody2D = null
	var closest := 65.0
	for box in building_room.boxes:
		var distance := player.global_position.distance_to(box.global_position)
		if not box.depleted and distance < closest:
			closest = distance
			nearest = box
	if nearest != null:
		nearest.interact()

func _on_building_resource(kind: String, amount: int, index: int) -> void:
	building_states[current_building][building_floor][index].depleted = true
	add_resource(kind, amount)

func leave_building() -> void:
	var door: Vector2 = BUILDINGS[current_building].door
	audio_controller.play_effect("door")
	in_building = false
	current_building = ""
	player.global_position = door + Vector2(0, 20)
	camera.zoom = Vector2.ONE
	camera.global_position = player.global_position
	camera.reset_smoothing()
	save_game()

func upgrade_engine() -> void:
	if engine_level > 0:
		interior.message = "The engine is already upgraded."
	elif inventory.wood < 3 or inventory.metal < 2:
		interior.message = "Engine needs 3 wood and 2 metal."
	else:
		inventory.wood -= 3
		inventory.metal -= 2
		engine_level = 1
		van.speed = van.SPEED * 1.3
		interior.message = "Engine upgraded! The camper drives faster."
		audio_controller.play_effect("upgrade")
		_on_inventory_changed()

func enter_interior() -> void:
	stop_engine()
	audio_controller.play_effect("car_door")
	inside = true
	interior.editing = true
	interior.queue_redraw()
	in_van = false
	van.active = false
	van.velocity = Vector2.ZERO
	player.set_active(true)
	player.global_position = interior.global_position + Vector2(0, 110)
	camera.zoom = Vector2(1.25, 1.25)
	camera.global_position = interior.global_position
	camera.reset_smoothing()
	save_game()

func start_driving() -> void:
	audio_controller.play_effect("car_door")
	interior.editing = false
	interior.queue_redraw()
	inside = false
	in_van = true
	player.set_active(false)
	van.active = true
	camera.zoom = Vector2.ONE
	camera.global_position = van.global_position
	camera.reset_smoothing()
	save_game()

func start_engine() -> void:
	if not in_van or checkpoint_open or bag_open or van.engine_ready or engine_start_remaining > 0.0:
		return
	engine_start_remaining = audio_controller.engine_start_player.stream.get_length() / audio_controller.engine_start_player.pitch_scale
	van.engine_ready = true
	audio_controller.play_engine_start()
	update_hint()

func stop_engine() -> void:
	engine_start_remaining = 0.0
	van.engine_ready = false
	audio_controller.stop_engine_start()

func leave_interior() -> void:
	# Use the same safe exit checks as leaving the driver's seat.
	if exit_van():
		audio_controller.play_effect("car_door")
		interior.editing = false
		interior.queue_redraw()
		inside = false
		camera.zoom = Vector2.ONE
		camera.global_position = player.global_position
		camera.reset_smoothing()
		save_game()
	else:
		interior.message = "The exit is blocked outside. Move the van to a clear spot."

func exit_van() -> bool:
	# Check several positions so exiting beside a wall never embeds the player.
	var offsets := [Vector2(0, 46), Vector2(0, -46), Vector2(58, 0), Vector2(-58, 0)]
	var shape := CircleShape2D.new()
	shape.radius = 11.0
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.collision_mask = 1 | 4
	for offset in offsets:
		query.transform = Transform2D(0, van.global_position + offset)
		if get_world_2d().direct_space_state.intersect_shape(query).is_empty():
			stop_engine()
			player.global_position = van.global_position + offset
			player.set_active(true)
			van.active = false
			van.velocity = Vector2.ZERO
			in_van = false
			if not inside:
				audio_controller.play_effect("car_door")
				save_game()
			return true
	return false

func add_resource(kind: String, amount: int) -> void:
	inventory[kind] += amount
	audio_controller.play_effect("pickup")
	_on_inventory_changed()

func _on_inventory_changed() -> void:
	update_inventory_label()
	save_game()

func update_inventory_label() -> void:
	for kind in ["wood", "metal", "food"]:
		resource_counts[kind].text = str(inventory[kind])
	if bag_open:
		bag.refresh(inventory, owned_weapons, selected_weapon)

func update_hint() -> void:
	furniture_label.visible = inside and not player.sitting
	engine_button.visible = in_van and not checkpoint_open and not bag_open
	engine_button.disabled = van.engine_ready or engine_start_remaining > 0.0
	engine_button.text = "Starting..." if engine_start_remaining > 0.0 else ("Engine running" if van.engine_ready else "Start engine [R]")
	if in_building:
		var local: Vector2 = building_room.to_local(player.global_position)
		var action := "Explore and search containers"
		if local.distance_to(building_room.STAIRS) < 65:
			action = "E  Use stairs to floor %d" % (2 if building_floor == 0 else 1)
		elif building_floor == 0 and local.distance_to(building_room.DOOR) < 65:
			action = "E  Exit building"
		else:
			for box in building_room.boxes:
				if not box.depleted and player.global_position.distance_to(box.global_position) < 65:
					action = "E  Search container (%s)" % box.rarity.capitalize()
					break
		hint_label.text = "%s  |  Floor %d  |  WASD Move  |  %s" % [BUILDINGS[current_building].name, building_floor + 1, action]
		return
	if inside:
		if player.sitting:
			hint_label.text = "E  Stand up"
			return
		var item: Dictionary = interior.ITEMS[interior.selected]
		furniture_label.text = "1 Rug   2 Chair   3 Plant\n%s  %d/%d  |  Cost: %d wood, %d metal\n%s\n%s\n%s\n%s" % [item.name, interior.count_item(interior.selected), item.limit, item.wood, item.metal, interior.message, "Engine upgraded" if engine_level > 0 else "U: Engine upgrade (3 wood, 2 metal)", "Bat crafted" if owned_weapons.bat else "B: Craft bat (2 wood)", "Knife crafted" if owned_weapons.knife else "K: Craft knife (1 wood, 2 metal)"]
		hint_label.text = "WASD Walk   |   Arrow keys Move outline   |   Space Place   |   X Remove   |   F Drive   |   E Sit / Stand / Exit   |   Walk to EXIT"
		return
	if in_van:
		var travel_hint := "     T  Travel at road end"
		if area == 1 and van.position.x >= 610 and absf(van.position.y - 10) < 75:
			travel_hint = "     T  Travel to Pine Crossing"
		elif area == 2 and van.position.x <= -610 and absf(van.position.y - 10) < 75:
			travel_hint = "     T  Return to Roadside"
		var drive_hint := "WASD  Drive" if van.engine_ready else "R  Start engine"
		hint_label.text = drive_hint + "     F  Camper interior     E  Exit van" + travel_hint
		return
	var message := "WASD  Move     Explore the roadside"
	var closest := INTERACT_DISTANCE
	var van_distance := player.global_position.distance_to(van.global_position)
	if van_distance < closest:
		closest = van_distance
		message = "E  Drive van     F  Camper interior"
	for box in containers:
		var distance := player.global_position.distance_to(box.global_position)
		if not box.depleted and distance < closest:
			closest = distance
			message = "E  Collect %s (%s)" % [box.kind, box.rarity.capitalize()]
	for id in BUILDINGS:
		if BUILDINGS[id].area == area and player.global_position.distance_to(BUILDINGS[id].door) < 42.0:
			message = "E  Enter " + BUILDINGS[id].name
			break
	hint_label.text = message

func select_weapon(weapon: String) -> void:
	if weapon != "fists" and not owned_weapons[weapon]:
		show_notice("Craft the %s inside the camper first." % WEAPONS[weapon].name.to_lower())
		return
	selected_weapon = weapon
	show_notice("Equipped: " + WEAPONS[weapon].name)
	save_game()

func craft_weapon(weapon: String) -> void:
	if owned_weapons[weapon]:
		interior.message = "You already have a " + WEAPONS[weapon].name.to_lower() + "."
		return
	var wood_cost := 2 if weapon == "bat" else 1
	var metal_cost := 0 if weapon == "bat" else 2
	if inventory.wood < wood_cost or inventory.metal < metal_cost:
		interior.message = "%s needs %d wood and %d metal." % [WEAPONS[weapon].name, wood_cost, metal_cost]
		return
	inventory.wood -= wood_cost
	inventory.metal -= metal_cost
	owned_weapons[weapon] = true
	selected_weapon = weapon
	interior.message = "%s crafted and equipped." % WEAPONS[weapon].name
	audio_controller.play_effect("upgrade")
	_on_inventory_changed()

func attack_with_weapon() -> void:
	if checkpoint_open or inside or in_van or player.sitting or attack_cooldown > 0.0:
		return
	var weapon: Dictionary = WEAPONS[selected_weapon]
	attack_cooldown = weapon.cooldown
	player.show_attack(weapon.reach, selected_weapon)
	audio_controller.play_effect("swing")
	var offset: Vector2 = zombie.global_position - player.global_position
	if peaceful_mode or not zombie.enabled or offset.length() > weapon.reach or offset.length() < 0.01 or player.facing.dot(offset.normalized()) < 0.25:
		show_notice("Swing missed.")
		return
	var query := PhysicsRayQueryParameters2D.create(player.global_position, zombie.global_position, 1)
	if not get_world_2d().direct_space_state.intersect_ray(query).is_empty():
		show_notice("The way is blocked.")
		return
	zombie.take_damage(weapon.damage)
	audio_controller.play_effect("impact")
	if zombie.health == 0:
		show_notice("Zombie defeated! Another will return later.")
	else:
		show_notice("Hit! Zombie health: %d / %d" % [zombie.health, zombie.MAX_HEALTH])
	save_game()

func _on_zombie_respawned() -> void:
	show_notice("A zombie has returned to the road.")
	save_game()

func toggle_peaceful() -> void:
	peaceful_mode = not peaceful_mode
	if not peaceful_mode:
		# Give the player a moment to react when threats are enabled again.
		zombie.attack_timer = 1.5
	show_notice("Peaceful mode on" if peaceful_mode else "Survival mode on")
	save_game()

func _on_zombie_attack() -> void:
	if peaceful_mode or checkpoint_open or bag_open or inside or in_van or in_building:
		return
	audio_controller.play_effect("impact")
	audio_controller.play_effect("zombie")
	health = maxi(health - 20, 0)
	if health == 0:
		health = 100
		player.global_position = find_respawn_position()
		player.velocity = Vector2.ZERO
		zombie.global_position = Vector2(470, 10)
		zombie.attack_timer = 2.0
		show_notice("You were overwhelmed. You returned to the roadside.")
	else:
		show_notice("Zombie attack! -20 health")
	save_game()

func find_respawn_position() -> Vector2:
	var shape := CircleShape2D.new()
	shape.radius = 11.0
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.collision_mask = 1 | 4
	for point in [Vector2(-95, 70), Vector2(-160, 60), Vector2(-220, 60), Vector2(0, 120), Vector2(-600, 80)]:
		query.transform = Transform2D(0, point)
		if get_world_2d().direct_space_state.intersect_shape(query).is_empty():
			return point
	return Vector2(-600, 80)

func show_notice(message: String) -> void:
	notice_label.text = message
	notice_label.visible = true
	notice_time = 4.0

func update_status() -> void:
	var location: String = AreaData.AREAS[area].name
	if inside:
		location = "Camper interior"
	elif in_building:
		location = "%s\n%s  |  Floor %d / 2" % [AreaData.AREAS[area].name, BUILDINGS[current_building].name, building_floor + 1]
	elif in_van:
		location = "%s\nDriving" % AreaData.AREAS[area].name
	var combat_controls := "1 Fists  2 Bat  3 Knife\nSpace: Attack"
	if inside:
		combat_controls = "Craft weapons: B / K"
	elif in_van:
		combat_controls = "Leave van to fight"
	status_label.text = "%s\nVan level %d\nHealth %d / 100\n%s  |  M: Switch\nWeapon: %s\n%s" % [location, engine_level + 1, health, "PEACEFUL" if peaceful_mode else "SURVIVAL", WEAPONS[selected_weapon].name, combat_controls]

func build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(20, 20)
	layer.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	var title := Label.new()
	title.text = "PROJECT STAR X"
	title.add_theme_font_size_override("font_size", 20)
	column.add_child(title)
	var resources := HBoxContainer.new()
	resources.add_theme_constant_override("separation", 8)
	column.add_child(resources)
	for kind in ["wood", "metal", "food"]:
		var icon := ItemIcon.new()
		icon.kind = kind
		icon.custom_minimum_size = Vector2(25, 25)
		icon.tooltip_text = kind.capitalize()
		resources.add_child(icon)
		var count := Label.new()
		count.text = "0"
		resources.add_child(count)
		resource_counts[kind] = count
	save_label = Label.new()
	save_label.text = "I: Bag  |  P: Save slots"
	column.add_child(save_label)
	var audio_buttons := HBoxContainer.new()
	audio_buttons.position = Vector2(415, 20)
	layer.add_child(audio_buttons)
	music_button = Button.new()
	music_button.toggle_mode = true
	music_button.focus_mode = Control.FOCUS_NONE
	music_button.tooltip_text = "Mute or unmute the background music"
	music_button.toggled.connect(audio_controller.set_music_muted)
	audio_buttons.add_child(music_button)
	effects_button = Button.new()
	effects_button.toggle_mode = true
	effects_button.focus_mode = Control.FOCUS_NONE
	effects_button.tooltip_text = "Mute or unmute sound effects"
	effects_button.toggled.connect(audio_controller.set_effects_muted)
	audio_buttons.add_child(effects_button)
	master_button = Button.new()
	master_button.toggle_mode = true
	master_button.focus_mode = Control.FOCUS_NONE
	master_button.tooltip_text = "Mute or unmute all game audio"
	master_button.toggled.connect(audio_controller.set_master_muted)
	audio_buttons.add_child(master_button)
	engine_button = Button.new()
	engine_button.position = Vector2(415, 62)
	engine_button.focus_mode = Control.FOCUS_NONE
	engine_button.visible = false
	engine_button.pressed.connect(start_engine)
	layer.add_child(engine_button)
	var status_panel := PanelContainer.new()
	status_panel.position = Vector2(910, 20)
	status_panel.custom_minimum_size = Vector2(220, 0)
	layer.add_child(status_panel)
	status_label = Label.new()
	status_panel.add_child(status_label)
	notice_label = Label.new()
	notice_label.position = Vector2(20, 180)
	notice_label.visible = false
	layer.add_child(notice_label)
	bag = BagMenu.new()
	layer.add_child(bag)
	bag.visible = false
	checkpoint_panel = PanelContainer.new()
	checkpoint_panel.position = Vector2(250, 155)
	checkpoint_panel.custom_minimum_size = Vector2(650, 310)
	checkpoint_panel.visible = false
	layer.add_child(checkpoint_panel)
	checkpoint_text = Label.new()
	checkpoint_text.add_theme_font_size_override("font_size", 18)
	checkpoint_panel.add_child(checkpoint_text)
	furniture_label = Label.new()
	furniture_label.position = Vector2(20, 95)
	furniture_label.visible = false
	layer.add_child(furniture_label)
	hint_label = Label.new()
	hint_label.position = Vector2(24, 610)
	layer.add_child(hint_label)

func update_audio_buttons() -> void:
	music_button.set_pressed_no_signal(audio_controller.music_muted)
	effects_button.set_pressed_no_signal(audio_controller.effects_muted)
	master_button.set_pressed_no_signal(audio_controller.master_muted)
	music_button.text = "Music: Muted" if audio_controller.music_muted else "Music: On"
	effects_button.text = "Effects: Muted" if audio_controller.effects_muted else "Effects: On"
	master_button.text = "All sound: Muted" if audio_controller.master_muted else "All sound: On"

func _on_audio_settings_save_failed() -> void:
	show_notice("Audio settings could not be saved.")

func open_bag() -> void:
	bag_open = true
	bag.visible = true
	bag.refresh(inventory, owned_weapons, selected_weapon)
	player.active = false
	player.velocity = Vector2.ZERO
	van.active = false
	van.velocity = Vector2.ZERO
	update_hint()

func close_bag() -> void:
	bag_open = false
	bag.visible = false
	player.active = not in_van and not player.sitting
	van.active = in_van
	update_hint()

func capture_area_state() -> Dictionary:
	var collected := {}
	for box in containers:
		collected[container_id(box)] = box.depleted
	area_containers[str(area)] = collected
	area_zombies[str(area)] = {
		"position": [zombie.position.x, zombie.position.y],
		"health": zombie.health,
		"respawn": zombie.respawn_remaining,
	}
	return collected

func travel_area() -> void:
	if not in_van or inside or in_building:
		show_notice("Drive the camper to the end of the road to travel.")
		return
	if not van.engine_ready:
		show_notice("Start the engine before traveling.")
		return
	var next_area := 0
	if area == 1 and van.position.x >= 610 and absf(van.position.y - 10) < 75:
		next_area = 2
	elif area == 2 and van.position.x <= -610 and absf(van.position.y - 10) < 75:
		next_area = 1
	if next_area == 0:
		show_notice("Drive to the marked end of the road to travel.")
		return
	capture_area_state()
	zombie.set_enabled(false, peaceful_mode)
	area = next_area
	build_environment()
	var collected: Dictionary = area_containers.get(str(area), AreaData.empty_containers(area))
	for box in containers:
		box.depleted = collected[container_id(box)]
		box.queue_redraw()
	var previous: Dictionary = area_zombies.get(str(area), {"position": [470, 10], "health": 100, "respawn": 0.0})
	zombie.position = Vector2(previous.position[0], previous.position[1])
	zombie.health = int(previous.health)
	zombie.respawn_remaining = float(previous.respawn)
	zombie.attack_timer = 1.5
	van.position = Vector2(-570, 10) if area == 2 else Vector2(570, 10)
	van.velocity = Vector2.ZERO
	camera.global_position = van.global_position
	camera.reset_smoothing()
	show_notice("Arrived at " + AreaData.AREAS[area].name)
	save_game()

func checkpoint_path(slot: int) -> String:
	return "%s%d.json" % [checkpoint_prefix, slot]

func open_checkpoint_menu() -> void:
	checkpoint_open = true
	checkpoint_panel.visible = true
	checkpoint_confirmation = ""
	checkpoint_message = "Choose a slot, then press S to save or L to load."
	player.active = false
	player.velocity = Vector2.ZERO
	van.active = false
	van.velocity = Vector2.ZERO
	update_hint()
	update_checkpoint_menu()

func close_checkpoint_menu() -> void:
	checkpoint_open = false
	checkpoint_panel.visible = false
	player.active = not in_van and not player.sitting
	van.active = in_van
	update_hint()

func checkpoint_input(key: int) -> void:
	if key == KEY_P or key == KEY_ESCAPE:
		close_checkpoint_menu()
		return
	if key in [KEY_1, KEY_2, KEY_3]:
		selected_slot = key - KEY_1 + 1
		checkpoint_confirmation = ""
		checkpoint_message = "Choose a slot, then press S to save or L to load."
		return
	var path := checkpoint_path(selected_slot)
	if key == KEY_S:
		if FileAccess.file_exists(path) and checkpoint_confirmation != "save":
			checkpoint_confirmation = "save"
			checkpoint_message = "This replaces slot %d. Press S again to confirm." % selected_slot
			return
		checkpoint_confirmation = ""
		checkpoint_message = "Saved to slot %d." % selected_slot if save_game(path) else "Could not write this save slot."
	elif key == KEY_N:
		if checkpoint_confirmation != "new":
			checkpoint_confirmation = "new"
			checkpoint_message = "Reset current progress? Press N again. Slots stay saved."
		elif not save_enabled:
			checkpoint_confirmation = ""
			checkpoint_message = "Autosave is paused; the existing save was not changed."
		else:
			checkpoint_confirmation = ""
			if start_new_game():
				checkpoint_message = "New game started. Press P to play."
			else:
				checkpoint_message = "Could not start a new game; current progress remains."
	elif key == KEY_L:
		if not FileAccess.file_exists(path):
			checkpoint_confirmation = ""
			checkpoint_message = "This slot is empty."
		elif checkpoint_confirmation != "load":
			checkpoint_confirmation = "load"
			checkpoint_message = "Loading replaces current progress. Press L again to confirm."
		else:
			checkpoint_confirmation = ""
			if load_game(path):
				# Keep the loaded snapshot as the current autosave, too.
				save_game()
				player.active = false
				van.active = false
				checkpoint_message = "Loaded slot %d. Press P to continue." % selected_slot
			else:
				checkpoint_message = "This slot could not be loaded; progress is unchanged."

func update_checkpoint_menu() -> void:
	var lines := ["SAVE SLOTS", "", "1 / 2 / 3: Choose a slot", ""]
	for slot in range(1, 4):
		var data: Variant = SaveGame.read_save(checkpoint_path(slot))
		var description := "Empty"
		if data != null:
			description = "Saved - %s | wood %d | metal %d" % [data.mode, data.inventory.wood, data.inventory.metal] if validate_save(data) else "Unavailable or unreadable"
		lines.append("%s Slot %d: %s" % [">" if slot == selected_slot else " ", slot, description])
	lines.append_array(["", "S: Save    L: Load    N: New game    P / Esc: Close", "", checkpoint_message])
	checkpoint_text.text = "\n".join(lines)

func start_new_game() -> bool:
	# Replace only the autosave, and only after a complete new snapshot is written.
	var boxes := AreaData.empty_containers(1)
	var fresh := {
		"version": SaveGame.VERSION,
		"mode": "walking",
		"area": 1,
		"area_containers": {},
		"area_zombies": {},
		"player": [-95, 70],
		"van": [0, 45],
		"inventory": {"wood": 0, "metal": 0, "food": 0},
		"engine_level": 0,
		"health": 100,
		"peaceful_mode": false,
		"zombie_position": [470, 10],
		"zombie_health": 100,
		"zombie_respawn": 0.0,
		"owned_weapons": {"bat": false, "knife": false},
		"selected_weapon": "fists",
		"building_states": {},
		"containers": boxes,
		"furnishings": [],
	}
	if not validate_save(fresh) or not SaveGame.write_save(save_path, fresh):
		return false
	if not load_game():
		return false
	interior.cursor = Vector2i(7, 4)
	interior.select_item(0)
	interior.message = "Choose a furnishing and move the outline."
	player.active = false
	van.active = false
	autosave_elapsed = 0.0
	save_label.text = "I: Bag  |  P: Save slots"
	return true

func save_game(path: String = "") -> bool:
	if not is_node_ready() or (path == "" and not save_enabled):
		return false
	var destination := save_path if path == "" else path
	var collected := capture_area_state()
	var furnishings := []
	for cell in interior.furnishings:
		furnishings.append({"x": cell.x, "y": cell.y, "item": interior.furnishings[cell]})
	var saved_player: Vector2 = standing_position if inside and player.sitting else player.position
	var data := {
		"version": SaveGame.VERSION,
		"mode": "building" if in_building else ("interior" if inside else ("driving" if in_van else "walking")),
		"area": area,
		"area_containers": area_containers,
		"area_zombies": area_zombies,
		"building_id": current_building,
		"building_floor": building_floor,
		"building_states": building_states,
		"engine_level": engine_level,
		"health": health,
		"peaceful_mode": peaceful_mode,
		"zombie_position": [zombie.position.x, zombie.position.y],
		"zombie_health": zombie.health,
		"zombie_respawn": zombie.respawn_remaining,
		"owned_weapons": owned_weapons.duplicate(),
		"selected_weapon": selected_weapon,
		"player": [saved_player.x, saved_player.y],
		"van": [van.position.x, van.position.y],
		"inventory": {"wood": inventory.wood, "metal": inventory.metal, "food": inventory.food},
		"containers": collected,
		"furnishings": furnishings,
	}
	if not SaveGame.write_save(destination, data):
		if path == "":
			save_label.text = "Could not save progress"
		return false
	if path == "":
		save_label.text = "I: Bag  |  P: Save slots"
	return true

func container_id(box: Node2D) -> String:
	return AreaData.container_id(box.position)

func valid_position(value: Variant, bounds: Rect2) -> bool:
	if not value is Array or value.size() != 2:
		return false
	if not (value[0] is float or value[0] is int) or not (value[1] is float or value[1] is int):
		return false
	return is_finite(value[0]) and is_finite(value[1]) and bounds.has_point(Vector2(value[0], value[1]))

func load_game(path: String = "") -> bool:
	var source := save_path if path == "" else path
	var data: Variant = SaveGame.read_save(source)
	if data == null:
		return false
	if not validate_save(data):
		# Never overwrite an unreadable or newer autosave with a fresh game.
		if path == "":
			save_enabled = false
			save_label.text = "Save could not be loaded; autosave paused"
		return false
	var loaded_area := int(data.get("area", 1))
	area_containers = data.get("area_containers", {}).duplicate(true)
	area_zombies = data.get("area_zombies", {}).duplicate(true)
	if loaded_area != area:
		area = loaded_area
		build_environment()
	area_containers[str(area)] = data.containers.duplicate(true)
	inventory.wood = int(data.inventory.wood)
	inventory.metal = int(data.inventory.metal)
	inventory.food = int(data.inventory.get("food", 0))
	engine_level = int(data.get("engine_level", 0))
	health = int(data.get("health", 100))
	peaceful_mode = data.get("peaceful_mode", false)
	var zombie_position: Array = data.get("zombie_position", [470, 10])
	zombie.position = Vector2(zombie_position[0], zombie_position[1])
	zombie.velocity = Vector2.ZERO
	zombie.attack_timer = 1.5
	zombie.health = int(data.get("zombie_health", 100))
	zombie.respawn_remaining = float(data.get("zombie_respawn", 0.0))
	owned_weapons = data.get("owned_weapons", {"bat": false, "knife": false}).duplicate()
	selected_weapon = data.get("selected_weapon", "fists")
	attack_cooldown = 0.0
	van.speed = van.SPEED * (1.3 if engine_level > 0 else 1.0)
	building_states = data.get("building_states", {}).duplicate(true)
	in_building = data.mode == "building"
	current_building = data.get("building_id", "") if in_building else ""
	building_floor = int(data.get("building_floor", 0)) if in_building else 0
	if in_building:
		building_room.show_floor(BUILDINGS[current_building].type, building_floor, building_states[current_building][building_floor])
	for box in containers:
		box.depleted = data.containers[container_id(box)]
		box.queue_redraw()
	interior.furnishings.clear()
	for entry in data.furnishings:
		interior.furnishings[Vector2i(int(entry.x), int(entry.y))] = int(entry.item)
	interior.sync_collisions()
	interior.queue_redraw()
	van.position = Vector2(data.van[0], data.van[1])
	van.rotation = 0.0
	van.velocity = Vector2.ZERO
	player.position = Vector2(data.player[0], data.player[1])
	inside = data.mode == "interior"
	stop_engine()
	if inside:
		player.global_position = interior.safe_player_position(player.global_position)
	in_van = data.mode == "driving"
	interior.editing = inside
	player.set_sitting(false)
	player.set_active(not in_van)
	van.active = in_van
	camera.zoom = Vector2(1.25, 1.25) if inside or in_building else Vector2.ONE
	camera.global_position = interior.global_position if inside else (building_room.global_position if in_building else (van.global_position if in_van else player.global_position))
	camera.reset_smoothing()
	update_inventory_label()
	return true

func validate_save(data: Variant) -> bool:
	if not data is Dictionary or data.get("version") != SaveGame.VERSION:
		return false
	var saved_area: Variant = data.get("area", 1)
	if not (saved_area is int or saved_area is float) or (saved_area != 1 and saved_area != 2):
		return false
	var mode: Variant = data.get("mode")
	if mode not in ["walking", "driving", "interior", "building"]:
		return false
	if not valid_position(data.get("van"), Rect2(-700, -380, 1400, 760)):
		return false
	var player_bounds := Rect2(2721, -159, 558, 318) if mode == "interior" else (Rect2(5721, -159, 558, 318) if mode == "building" else Rect2(-730, -395, 1460, 790))
	# The hidden player position is not relevant while driving.
	if mode != "driving" and not valid_position(data.get("player"), player_bounds):
		return false
	if mode == "driving" and not valid_position(data.get("player"), Rect2(-10000, -10000, 20000, 20000)):
		return false
	var stock: Variant = data.get("inventory")
	if not stock is Dictionary:
		return false
	for resource in ["wood", "metal", "food"]:
		var quantity: Variant = stock.get(resource, 0 if resource == "food" else null)
		if not (quantity is int or quantity is float) or not is_finite(quantity) or quantity < 0 or quantity > 100000 or quantity != floor(quantity):
			return false
	var saved_health: Variant = data.get("health", 100)
	if not (saved_health is int or saved_health is float) or not is_finite(saved_health) or saved_health < 1 or saved_health > 100 or saved_health != floor(saved_health):
		return false
	if not data.get("peaceful_mode", false) is bool:
		return false
	if not valid_position(data.get("zombie_position", [470, 10]), Rect2(-730, -395, 1460, 790)):
		return false
	var zombie_health: Variant = data.get("zombie_health", 100)
	if not (zombie_health is int or zombie_health is float) or not is_finite(zombie_health) or zombie_health < 0 or zombie_health > 100 or zombie_health != floor(zombie_health):
		return false
	var respawn: Variant = data.get("zombie_respawn", 0.0)
	if not (respawn is int or respawn is float) or not is_finite(respawn) or respawn < 0 or respawn > zombie.RESPAWN_DELAY:
		return false
	var weapons: Variant = data.get("owned_weapons", {"bat": false, "knife": false})
	if not weapons is Dictionary or not weapons.get("bat") is bool or not weapons.get("knife") is bool:
		return false
	var selected: Variant = data.get("selected_weapon", "fists")
	if not selected is String or not WEAPONS.has(selected) or (selected != "fists" and not weapons[selected]):
		return false
	var level: Variant = data.get("engine_level", 0)
	if not (level is int or level is float) or (level != 0 and level != 1):
		return false
	var states: Variant = data.get("building_states", {})
	if not validate_building_states(states):
		return false
	if mode == "building":
		var id: Variant = data.get("building_id")
		var floor_index: Variant = data.get("building_floor")
		if not id is String or not BUILDINGS.has(id) or not states.has(id) or BUILDINGS[id].area != int(saved_area) or not (floor_index is int or floor_index is float) or (floor_index != 0 and floor_index != 1):
			return false
	var boxes: Variant = data.get("containers")
	if not boxes is Dictionary:
		return false
	for entry in AreaData.AREAS[int(saved_area)].containers:
		if not boxes.get(AreaData.container_id(entry[0])) is bool:
			return false
	if not validate_area_data(data.get("area_containers", {}), data.get("area_zombies", {})):
		return false
	var items: Variant = data.get("furnishings")
	if not items is Array or items.size() > 8:
		return false
	var occupied := {}
	var counts := [0, 0, 0]
	for entry in items:
		if not entry is Dictionary:
			return false
		for field in ["x", "y", "item"]:
			var number: Variant = entry.get(field)
			if not (number is int or number is float) or not is_finite(number) or number != floor(number):
				return false
		var x: int = int(entry.x)
		var y: int = int(entry.y)
		var item: int = int(entry.item)
		if x < 2 or x > 13 or y < 0 or y > 7 or (y == 7 and x in [6, 7]) or item < 0 or item >= interior.ITEMS.size():
			return false
		var cell := Vector2i(x, y)
		if occupied.has(cell):
			return false
		occupied[cell] = true
		counts[item] += 1
		if counts[item] > interior.ITEMS[item].limit:
			return false
	return true

func validate_area_data(saved_containers: Variant, saved_zombies: Variant) -> bool:
	if not saved_containers is Dictionary or not saved_zombies is Dictionary:
		return false
	for key in saved_containers:
		if key not in ["1", "2"] or not saved_containers[key] is Dictionary:
			return false
		for entry in AreaData.AREAS[int(key)].containers:
			if not saved_containers[key].get(AreaData.container_id(entry[0])) is bool:
				return false
	for key in saved_zombies:
		if key not in ["1", "2"] or not saved_zombies[key] is Dictionary:
			return false
		var state: Dictionary = saved_zombies[key]
		if not valid_position(state.get("position"), Rect2(-730, -395, 1460, 790)):
			return false
		var hp: Variant = state.get("health")
		var remaining: Variant = state.get("respawn")
		if not (hp is int or hp is float) or not is_finite(hp) or hp < 0 or hp > 100 or hp != floor(hp):
			return false
		if not (remaining is int or remaining is float) or not is_finite(remaining) or remaining < 0 or remaining > zombie.RESPAWN_DELAY:
			return false
	return true

func validate_building_states(states: Variant) -> bool:
	if not states is Dictionary:
		return false
	for id in states:
		if not BUILDINGS.has(id) or not states[id] is Array or states[id].size() != 2:
			return false
		for floor_entries in states[id]:
			if not floor_entries is Array or floor_entries.size() != BuildingInterior.BOX_COUNT:
				return false
			for entry in floor_entries:
				if not entry is Dictionary or entry.get("kind") not in ["wood", "metal", "food"] or not entry.get("depleted") is bool:
					return false
				if not ResourceContainer.RARITY_COLORS.has(entry.get("rarity", "common")):
					return false
				var amount: Variant = entry.get("amount")
				if not (amount is int or amount is float) or not is_finite(amount) or amount < 1 or amount > 3 or amount != floor(amount):
					return false
	return true

func build_environment() -> void:
	if environment != null:
		remove_child(environment)
		environment.queue_free()
	containers.clear()
	environment = Node2D.new()
	add_child(environment)
	move_child(environment, 0)
	var road := RoadVisual.new()
	road.area = area
	environment.add_child(road)
	for position in AreaData.AREAS[area].trees:
		add_obstacle(position, Vector2(32, 32), "tree")
	for index in range(AreaData.AREAS[area].buildings.size()):
		var building: Array = AreaData.AREAS[area].buildings[index]
		add_obstacle(building[0], building[1], "warehouse" if index == 1 else "home")
	for boundary in [[Vector2(0, -405), Vector2(1500, 20)], [Vector2(0, 405), Vector2(1500, 20)], [Vector2(-740, 0), Vector2(20, 820)], [Vector2(740, 0), Vector2(20, 820)]]:
		add_obstacle(boundary[0], boundary[1], "boundary")
	for entry in AreaData.AREAS[area].containers:
		add_container(entry[0], entry[1], entry[2], entry[3] if entry.size() > 3 else "common")
	queue_redraw()

func add_container(pos: Vector2, kind: String, amount: int, rarity: String = "common") -> void:
	var box := ResourceContainer.new()
	box.position = pos
	box.kind = kind
	box.rarity = rarity
	box.amount = amount
	box.collected.connect(add_resource)
	environment.add_child(box)
	containers.append(box)

func add_obstacle(pos: Vector2, size: Vector2, kind: String) -> void:
	var body := StaticBody2D.new()
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 0
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	collider.shape = shape
	body.add_child(collider)
	environment.add_child(body)
	if kind != "boundary":
		var visual := ObstacleVisual.new()
		visual.size = size
		visual.kind = kind
		body.add_child(visual)

func _draw() -> void:
	# A deterministic set of subtle details keeps the two areas stable across visits.
	var rng := RandomNumberGenerator.new()
	rng.seed = 4100 + area
	var grass := Color("75816b") if area == 1 else Color("687b6c")
	draw_rect(Rect2(-750, -415, 1500, 830), grass)
	# Broad patches and small tufts soften the repeated grass without hiding paths.
	for i in range(160):
		var point := Vector2(rng.randf_range(-745, 745), rng.randf_range(-410, 410))
		if point.y > -82 and point.y < 102:
			continue
		var patch_color := Color(0.40, 0.47, 0.37, rng.randf_range(0.05, 0.16))
		var radius := rng.randf_range(8, 28)
		draw_set_transform(point, rng.randf_range(-0.5, 0.5), Vector2(1.0, 0.45))
		draw_circle(Vector2.ZERO, radius, patch_color)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for i in range(220):
		var point := Vector2(rng.randf_range(-745, 745), rng.randf_range(-410, 410))
		if point.y > -83 and point.y < 103:
			continue
		var shade := Color(0.29, 0.37, 0.27, rng.randf_range(0.16, 0.42))
		draw_line(point, point + Vector2(-2, -4), shade, 1)
		draw_line(point, point + Vector2(2, -3), shade, 1)

class ObstacleVisual extends Node2D:
	const OutdoorAtlas = preload("res://scripts/outdoor_atlas.gd")
	var size := Vector2.ZERO
	var kind := ""
	func _draw() -> void:
		if kind == "tree":
			draw_set_transform(Vector2(4, 11), 0.0, Vector2(1.0, 0.4))
			draw_circle(Vector2.ZERO, 25, Color(0.17, 0.2, 0.15, 0.28))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			draw_texture_rect_region(OutdoorAtlas.TEXTURE, Rect2(-28, -27, 56, 52), OutdoorAtlas.REGIONS.tree)
		else:
			draw_rect(Rect2(-size / 2 + Vector2(5, 8), size), Color(0.22, 0.25, 0.2, 0.3))
			var extra := Vector2(10, 20) if kind == "home" else Vector2(10, 10)
			draw_texture_rect_region(OutdoorAtlas.TEXTURE, Rect2(-(size + extra) / 2, size + extra), OutdoorAtlas.REGIONS[kind])
