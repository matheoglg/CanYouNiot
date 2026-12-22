class_name VolumeSlider
extends Control
## Barra de volumen de pixel art, de 0 a 1 en pasos de 5 %.

signal value_changed(value: float)
signal released

const STEP := 0.05
const KNOB := 13
const TRACK_TEX := preload("res://assets/sprites/gameplay/slider_track.png")
const FILL_TEX := preload("res://assets/sprites/gameplay/slider_fill.png")
const KNOB_TEX := preload("res://assets/sprites/gameplay/slider_knob.png")
const KNOB_HOVER_TEX := preload("res://assets/sprites/gameplay/slider_knob_hover.png")

var value := 1.0
var _drag := false
var _hover := false


func _init() -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(_set_hover.bind(true))
	mouse_exited.connect(_set_hover.bind(false))


func set_value(v: float) -> void:
	value = clampf(snappedf(v, STEP), 0.0, 1.0)
	queue_redraw()


func nudge(steps: int) -> void:
	_change(value + STEP * steps)
	released.emit()


func _change(v: float) -> void:
	var before := value
	set_value(v)
	if not is_equal_approx(before, value):
		value_changed.emit(value)


func _set_hover(on: bool) -> void:
	_hover = on
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_drag = event.pressed
		if _drag:
			_change(_at(event.position.x))
		else:
			released.emit()
		queue_redraw()
		accept_event()
	elif event is InputEventMouseMotion and _drag:
		_change(_at(event.position.x))
		accept_event()


func _at(x: float) -> float:
	return (x - KNOB / 2.0) / (size.x - KNOB)


func _draw() -> void:
	var y := floorf((size.y - 7) / 2)
	draw_texture_rect_region(TRACK_TEX, Rect2(0, y, 3, 7), Rect2(0, 0, 3, 7))
	draw_texture_rect_region(TRACK_TEX, Rect2(3, y, size.x - 6, 7), Rect2(3, 0, 6, 7))
	draw_texture_rect_region(TRACK_TEX, Rect2(size.x - 3, y, 3, 7), Rect2(9, 0, 3, 7))
	var x := roundf(value * (size.x - KNOB))
	if value > 0.0:
		draw_texture_rect(FILL_TEX, Rect2(2, y + 2, x + 4, 3), true)
	draw_texture(KNOB_HOVER_TEX if _drag or _hover else KNOB_TEX, Vector2(x, floorf((size.y - KNOB) / 2)))
