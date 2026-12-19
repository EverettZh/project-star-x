extends Node2D

# Purely visual: the drivable road and area-transition rules live in the world.
var area := 1

func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8200 + area
	var asphalt := Color("505b57") if area == 1 else Color("4b5955")
	var shoulder := Color("817b67")
	var dark_wear := Color(0.20, 0.24, 0.21, 0.11)
	var light_wear := Color(0.72, 0.71, 0.61, 0.07)

	# Broken gravel verges create a softer transition into the grass.
	draw_rect(Rect2(-750, -79, 1500, 178), Color("686c5d"))
	draw_rect(Rect2(-750, -73, 1500, 166), shoulder)
	for i in range(480):
		var x := rng.randf_range(-750, 750)
		var top := i % 2 == 0
		var y := rng.randf_range(-79, -64) if top else rng.randf_range(84, 99)
		var stone := Color(0.31, 0.34, 0.28, rng.randf_range(0.18, 0.38)) if i % 3 else Color(0.76, 0.72, 0.59, 0.28)
		draw_circle(Vector2(x, y), rng.randf_range(0.5, 1.6), stone)

	# A continuous surface keeps the lane easy to read under the details.
	draw_rect(Rect2(-750, -65, 1500, 150), asphalt)
	for i in range(55):
		var center := Vector2(rng.randf_range(-760, 760), rng.randf_range(-63, 83))
		var radius := rng.randf_range(6, 25)
		var shade := dark_wear if i % 2 == 0 else light_wear
		var patch := PackedVector2Array()
		for corner in range(8):
			var angle := TAU * corner / 8.0
			var distance := radius * rng.randf_range(0.65, 1.25)
			patch.append(center + Vector2(cos(angle) * distance, sin(angle) * distance * 0.35))
		draw_colored_polygon(patch, shade)
	# Fine aggregate and small bits of dirt add texture at normal zoom.
	for i in range(2100):
		var point := Vector2(rng.randf_range(-749, 749), rng.randf_range(-64, 84))
		var color := Color(0.19, 0.23, 0.21, rng.randf_range(0.14, 0.35)) if i % 3 else Color(0.76, 0.73, 0.62, rng.randf_range(0.08, 0.22))
		draw_circle(point, rng.randf_range(0.35, 0.85), color)

	# Irregular dark patches, fissures, and a few old repairs tell a travel story.
	for i in range(4):
		var center := Vector2(-600 + i * 380 + rng.randf_range(-55, 55), rng.randf_range(-36, 57))
		var patch := PackedVector2Array([center + Vector2(-24, -5), center + Vector2(-15, -10), center + Vector2(10, -9), center + Vector2(25, -3), center + Vector2(20, 7), center + Vector2(-8, 10), center + Vector2(-23, 5)])
		draw_colored_polygon(patch, Color(0.20, 0.23, 0.21, 0.32))
		draw_polyline(patch, Color(0.70, 0.68, 0.58, 0.18), 1.0)
	for i in range(48):
		var point := Vector2(rng.randf_range(-740, 740), rng.randf_range(-53, 71))
		var mid := point + Vector2(rng.randf_range(4, 12), rng.randf_range(-5, 5))
		var end := mid + Vector2(rng.randf_range(4, 15), rng.randf_range(-5, 5))
		draw_polyline(PackedVector2Array([point, mid, end]), Color(0.19, 0.22, 0.20, 0.42), 1.0)
		if i % 3 == 0:
			draw_line(mid, mid + Vector2(3, 5), Color(0.19, 0.22, 0.20, 0.32), 1.0)

	# Edge paint and center dashes are deliberately faded, but still clear.
	for x in range(-750, 750, 40):
		var segment_end: float = minf(x + rng.randf_range(27, 39), 750)
		var paint := Color(0.82, 0.79, 0.65, rng.randf_range(0.38, 0.60))
		draw_line(Vector2(x, -57), Vector2(segment_end, -57), paint, 2)
		draw_line(Vector2(x, 77), Vector2(segment_end, 77), paint, 2)
	for x in range(-730, 730, 90):
		var dash_color := Color(0.85, 0.79, 0.59, rng.randf_range(0.65, 0.85))
		draw_line(Vector2(x, 8), Vector2(x + 42, 8), dash_color, 2)
		draw_line(Vector2(x, 12), Vector2(x + 42, 12), dash_color, 2)
		for i in range(3):
			var chip_x: float = x + rng.randf_range(4, 38)
			draw_line(Vector2(chip_x, 7), Vector2(chip_x + 2, 13), Color(0.30, 0.34, 0.30, 0.5), 1)

	# Little tufts and gravel encroach on the pavement from the shoulders.
	for i in range(85):
		var x := rng.randf_range(-745, 745)
		var y := rng.randf_range(-74, -64) if i % 2 == 0 else rng.randf_range(84, 94)
		var plant := Color(0.31, 0.39, 0.28, rng.randf_range(0.35, 0.65))
		draw_line(Vector2(x, y), Vector2(x - 2, y - 4), plant, 1.2)
		draw_line(Vector2(x, y), Vector2(x + 3, y - 3), plant, 1.2)

	if area == 1:
		draw_string(ThemeDB.fallback_font, Vector2(585, -82), "PINE CROSSING >", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("e7dfbe"))
	else:
		draw_string(ThemeDB.fallback_font, Vector2(-715, -82), "< ROADSIDE", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("e7dfbe"))
