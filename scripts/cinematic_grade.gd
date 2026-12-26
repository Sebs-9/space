extends CanvasLayer

const GradeShader = preload("res://shaders/cinematic_grade.gdshader")
var material := ShaderMaterial.new()

func _ready() -> void:
	var copy := BackBufferCopy.new()
	copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(copy)

	var surface := ColorRect.new()
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	material.shader = GradeShader
	surface.material = material
	add_child(surface)
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
