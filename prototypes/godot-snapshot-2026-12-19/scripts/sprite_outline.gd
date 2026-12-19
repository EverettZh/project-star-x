extends Node2D

const OUTLINE_SHADER = preload("res://shaders/sprite_outline.gdshader")
var image: Texture2D
var source := Rect2()
var destination := Rect2()
var outline_material: ShaderMaterial

func _init() -> void:
	outline_material = ShaderMaterial.new()
	outline_material.shader = OUTLINE_SHADER
	material = outline_material
	z_index = 1

func configure(texture: Texture2D, src: Rect2, dst: Rect2, color: Color, width: float) -> void:
	image = texture
	source = src
	destination = dst
	outline_material.set_shader_parameter("outline_color", color)
	outline_material.set_shader_parameter("outline_width", width)
	queue_redraw()

func set_frame(src: Rect2, dst: Rect2, offset: Vector2 = Vector2.ZERO, angle: float = 0.0) -> void:
	source = src
	destination = dst
	position = offset
	rotation = angle
	queue_redraw()

func _draw() -> void:
	if image != null:
		draw_texture_rect_region(image, destination, source)
