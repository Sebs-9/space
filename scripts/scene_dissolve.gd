extends CanvasLayer

# The outgoing camera and its subjects are reused by the next scene.
# Keep only the final composited frame for the duration of the dissolve.
var _frame := TextureRect.new()
var _fade: Tween

func _ready() -> void:
	layer = 4
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(_frame)
	_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_frame.hide()

func begin(seconds: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var image := get_viewport().get_texture().get_image()
	if image == null or image.is_empty():
		return
	clear()
	_frame.texture = ImageTexture.create_from_image(image)
	_frame.modulate.a = 1.0
	_frame.show()
	_fade = create_tween()
	_fade.tween_property(_frame, "modulate:a", 0.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_fade.tween_callback(_release)

func clear() -> void:
	if _fade:
		_fade.kill()
	_release()

func _release() -> void:
	_frame.hide()
	_frame.texture = null
