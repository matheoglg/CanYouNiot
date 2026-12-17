extends Node
## Cursores del juego (autoload "Cursor"): flecha normal, mano sobre lo que
## se puede clickear y mano con el dedo inclinado mientras se hace clic.
## Se escalan con la ventana para que no se vean ni enormes ni diminutos.

const ARROW := preload("res://assets/sprites/gameplay/cursor_arrow.png")
const HAND := preload("res://assets/sprites/gameplay/cursor_hand.png")
const HAND_PRESS := preload("res://assets/sprites/gameplay/cursor_hand_press.png")
const ARROW_HOT := Vector2(1, 1)
const HAND_HOT := Vector2(2, 0)

var _scale := 0
var _cache := {}
var _pressed := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.size_changed.connect(_apply)
	_apply()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and not _pressed:
			_pressed = true
			_apply_cursor(HAND_PRESS, Input.CURSOR_POINTING_HAND, HAND_HOT)
		elif not event.pressed and _pressed:
			_pressed = false
			_apply_cursor(HAND, Input.CURSOR_POINTING_HAND, HAND_HOT)


## La mitad de la escala del juego (mínimo 1): a 720p el cursor mide 28 px.
func _apply() -> void:
	var win := get_tree().root.size
	var s := maxi(1, roundi(floorf(win.y / 360.0) * 0.5))
	if s == _scale:
		return
	_scale = s
	_cache.clear()
	_apply_cursor(ARROW, Input.CURSOR_ARROW, ARROW_HOT)
	_apply_cursor(HAND_PRESS if _pressed else HAND, Input.CURSOR_POINTING_HAND, HAND_HOT)


func _apply_cursor(tex: Texture2D, shape: Input.CursorShape, hot: Vector2) -> void:
	var key := "%s@%d" % [tex.resource_path, _scale]
	if not _cache.has(key):
		var img := tex.get_image()
		if _scale > 1:
			img.resize(img.get_width() * _scale, img.get_height() * _scale, Image.INTERPOLATE_NEAREST)
		_cache[key] = ImageTexture.create_from_image(img)
	Input.set_custom_mouse_cursor(_cache[key], shape, hot * _scale)
