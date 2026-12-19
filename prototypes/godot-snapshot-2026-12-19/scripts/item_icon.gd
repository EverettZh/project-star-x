extends Control

var kind := "wood"

func _draw() -> void:
	var scale_factor := minf(size.x, size.y) / 40.0
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(scale_factor, scale_factor))
	match kind:
		"wood":
			draw_rect(Rect2(5, 11, 27, 18), Color("8a5b36"))
			draw_circle(Vector2(31, 20), 9, Color("c7965f"))
			draw_arc(Vector2(31, 20), 5, 0, TAU, 16, Color("865b39"), 1.5)
			draw_line(Vector2(8, 15), Vector2(24, 15), Color("b4814f"), 2)
		"metal":
			draw_colored_polygon(PackedVector2Array([Vector2(5, 27), Vector2(10, 14), Vector2(31, 14), Vector2(36, 27)]), Color("9eafb0"))
			draw_line(Vector2(10, 14), Vector2(31, 14), Color("dbe3dd"), 3)
		"food":
			draw_rect(Rect2(11, 7, 18, 27), Color("b99b65"))
			draw_rect(Rect2(11, 14, 18, 13), Color("cb7959"))
			draw_line(Vector2(11, 8), Vector2(29, 8), Color("e3dbc5"), 2)
		"fists":
			draw_circle(Vector2(20, 21), 11, Color("d5a981"))
			draw_line(Vector2(12, 16), Vector2(28, 16), Color("946b50"), 2)
		"bat":
			draw_line(Vector2(9, 32), Vector2(29, 8), Color("a6784d"), 9)
			draw_line(Vector2(8, 33), Vector2(13, 27), Color("5d4637"), 5)
		"knife":
			draw_line(Vector2(10, 31), Vector2(19, 22), Color("71503d"), 6)
			draw_colored_polygon(PackedVector2Array([Vector2(17, 20), Vector2(32, 6), Vector2(28, 21), Vector2(21, 25)]), Color("d0dddd"))
