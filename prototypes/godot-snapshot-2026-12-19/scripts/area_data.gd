extends RefCounted

const AREAS := {
	1: {
		"name": "Roadside",
		"trees": [Vector2(-500,-270), Vector2(-390,-310), Vector2(-250,-230), Vector2(190,-300), Vector2(310,-260), Vector2(500,-280), Vector2(-500,270), Vector2(-390,220), Vector2(-180,300), Vector2(100,290), Vector2(340,280), Vector2(510,220), Vector2(620,80), Vector2(-620,-20)],
		"buildings": [[Vector2(-340,-145), Vector2(130,90)], [Vector2(310,-150), Vector2(155,100)], [Vector2(370,160), Vector2(115,78)]],
		"containers": [[Vector2(-220,-120), "wood", 3], [Vector2(210,-130), "metal", 2], [Vector2(285,130), "wood", 2], [Vector2(-450,150), "metal", 3]],
	},
	2: {
		"name": "Pine Crossing",
		"trees": [Vector2(-580,-280), Vector2(-455,-220), Vector2(-330,-310), Vector2(-80,-280), Vector2(95,-235), Vector2(350,-290), Vector2(520,-240), Vector2(-530,240), Vector2(-380,285), Vector2(-180,245), Vector2(40,300), Vector2(240,250), Vector2(520,285), Vector2(620,220)],
		"buildings": [[Vector2(-220,-145), Vector2(130,90)], [Vector2(280,-155), Vector2(155,100)], [Vector2(390,160), Vector2(115,78)]],
		"containers": [[Vector2(-325,-120), "wood", 3], [Vector2(180,-130), "metal", 2], [Vector2(300,130), "wood", 2], [Vector2(-440,150), "food", 2]],
	},
}

static func container_id(position: Vector2) -> String:
	return "%d,%d" % [int(position.x), int(position.y)]

static func empty_containers(area: int) -> Dictionary:
	var result := {}
	for entry in AREAS[area].containers:
		result[container_id(entry[0])] = false
	return result
