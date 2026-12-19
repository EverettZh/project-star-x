extends PanelContainer

const ItemIcon = preload("res://scripts/item_icon.gd")
var details := {}

func _ready() -> void:
	position = Vector2(350, 115)
	custom_minimum_size = Vector2(450, 400)
	var margin := MarginContainer.new()
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 18)
	add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	margin.add_child(column)
	var title := Label.new()
	title.text = "YOUR BAG"
	title.add_theme_font_size_override("font_size", 23)
	column.add_child(title)
	for item in ["wood", "metal", "food", "fists", "bat", "knife"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		column.add_child(row)
		var icon := ItemIcon.new()
		icon.kind = item
		icon.custom_minimum_size = Vector2(34, 34)
		row.add_child(icon)
		var label := Label.new()
		label.text = item.capitalize()
		label.custom_minimum_size = Vector2(110, 0)
		row.add_child(label)
		var value := Label.new()
		row.add_child(value)
		details[item] = value
	var instruction := Label.new()
	instruction.text = "I / Esc: Close bag"
	column.add_child(instruction)

func refresh(inventory: Dictionary, weapons: Dictionary, selected: String) -> void:
	for item in ["wood", "metal", "food"]:
		details[item].text = "x %d" % inventory[item]
	for item in ["fists", "bat", "knife"]:
		var has_item: bool = item == "fists" or weapons.get(item, false)
		details[item].text = "Equipped" if item == selected else ("Owned" if has_item else "Not crafted")
