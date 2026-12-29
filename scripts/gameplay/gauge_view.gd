class_name GaugeView
extends Control
## Vista "medidor" del visor: la lectura elegida en números de 7 segmentos,
## una gota (o un termómetro, si la "unidad" es °C) que se llena según el valor, cuánto cambió desde la lectura
## anterior y la curva completa. Los puntos de la curva se pueden clickear.
## Cada evento del sensor lleva "valor" (0 a 99).

signal picked(index: int)

const DIGITS := preload("res://assets/sprites/gameplay/digits.png")
const DROP_EMPTY := preload("res://assets/sprites/gameplay/drop_empty.png")
const DROP_FULL := preload("res://assets/sprites/gameplay/drop_full.png")
const THERMO_EMPTY := preload("res://assets/sprites/gameplay/thermo_empty.png")
const THERMO_FULL := preload("res://assets/sprites/gameplay/thermo_full.png")
## Grados que marca el termómetro vacío y lleno.
const THERMO_RANGE := Vector2(0, 30)
const DIGIT := Vector2(27, 46)
const DROP_POS := Vector2(76, 14)
const DIGITS_POS := Vector2(126, 16)
const CURVE := Rect2(16, 82, 285, 42)

var _events: Array = []
var _is_marked: Callable
var _index := 0
var _unit := "%"
var _hover := -1
var _shown := 0.0
var _tween: Tween


func _init() -> void:
	mouse_exited.connect(func():
		_hover = -1
		queue_redraw())


func setup(events: Array, is_marked: Callable, unit := "%") -> void:
	_unit = unit
	_events = events
	_is_marked = is_marked
	_index = 0
	_shown = events[0].valor


func show_reading(i: int) -> void:
	_index = i
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(func(v: float):
		_shown = v
		queue_redraw(), _shown, float(_events[i].valor), 0.18)
	queue_redraw()


## Lugar de cada lectura en la curva: x según la hora, y según el valor.
func _point(i: int) -> Vector2:
	var t0 := _minutes(0)
	var t1 := _minutes(_events.size() - 1)
	var lo := 100.0
	var hi := 0.0
	for e: Dictionary in _events:
		lo = minf(lo, e.valor)
		hi = maxf(hi, e.valor)
	if is_equal_approx(lo, hi):   # línea recta: va al centro
		lo -= 1.0
		hi += 1.0
	return Vector2(
			CURVE.position.x + CURVE.size.x * (_minutes(i) - t0) / maxf(1.0, t1 - t0),
			CURVE.end.y - CURVE.size.y * (_events[i].valor - lo) / maxf(1.0, hi - lo)).round()


## Minutos corridos, contando el día (la noche cruza la medianoche).
func _minutes(i: int) -> float:
	var p: PackedStringArray = _events[i].hora.split(":")
	var d: PackedStringArray = _events[i].fecha.split("/")
	return (d[1].to_float() * 31.0 + d[0].to_float()) * 1440.0 + p[0].to_float() * 60.0 + p[1].to_float()


func _gui_input(event: InputEvent) -> void:
	if _events.is_empty():
		return
	if event is InputEventMouse:
		var near := -1
		if event.position.y > CURVE.position.y - 10:
			for i in _events.size():
				var d := absf(_point(i).x - event.position.x)
				if d < 14 and (near < 0 or d < absf(_point(near).x - event.position.x)):
					near = i
		if near != _hover:
			_hover = near
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if near >= 0 \
					else Control.CURSOR_ARROW
			queue_redraw()
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				if _hover >= 0 and _hover != _index:
					picked.emit(_hover)
			MOUSE_BUTTON_WHEEL_UP:
				if _index > 0:
					picked.emit(_index - 1)
			MOUSE_BUTTON_WHEEL_DOWN:
				if _index < _events.size() - 1:
					picked.emit(_index + 1)


func _draw() -> void:
	if _events.is_empty():
		return
	# gota: la llena se recorta desde abajo según el valor
	var degrees := _unit == "°C"
	var full: Texture2D = THERMO_FULL if degrees else DROP_FULL
	var level := inverse_lerp(THERMO_RANGE.x, THERMO_RANGE.y, _shown) if degrees else _shown / 100.0
	draw_texture(THERMO_EMPTY if degrees else DROP_EMPTY, DROP_POS)
	var size_px := full.get_size()
	var cut := roundf(size_px.y * (1.0 - clampf(level, 0.0, 1.0)))
	draw_texture_rect_region(full, Rect2(DROP_POS + Vector2(0, cut), size_px - Vector2(0, cut)),
			Rect2(0, cut, size_px.x, size_px.y - cut))
	var v := clampi(roundi(_shown), 0, 99)
	for k in 2:
		var digit := v / 10 if k == 0 else v % 10
		draw_texture_rect_region(DIGITS, Rect2(DIGITS_POS + Vector2(k * 32, 0), DIGIT),
				Rect2(digit * DIGIT.x, 0, DIGIT.x, DIGIT.y))
	draw_string(UI.FONT, DIGITS_POS + Vector2(68, 22), _unit, HORIZONTAL_ALIGNMENT_LEFT, -1, 32,
			UI.CYAN_LIGHT)
	# cambio desde la lectura anterior
	if _index > 0:
		var diff: int = int(_events[_index].valor) - int(_events[_index - 1].valor)
		var text := "SIN CAMBIO" if diff == 0 else "%+d desde %s" % [diff, _events[_index - 1].hora]
		draw_string(UI.FONT, DIGITS_POS + Vector2(68, 42), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16,
				UI.DIM if diff == 0 else UI.LILAC)

	# curva: recta por píxel, sin suavizado
	for i in range(1, _events.size()):
		var a := _point(i - 1)
		var b := _point(i)
		for x in range(int(a.x), int(b.x) + 1):
			var y := roundf(lerpf(a.y, b.y, (x - a.x) / maxf(1.0, b.x - a.x)))
			draw_rect(Rect2(x, y, 1, 1), UI.CYAN)
			draw_rect(Rect2(x, y + 1, 1, 1), UI.LILAC_DARK)
	for i in _events.size():
		var p := _point(i)
		var c := UI.LILAC if _is_marked.call(i) else UI.CYAN_LIGHT
		var r := 3 if i == _index or i == _hover else 2
		draw_rect(Rect2(p - Vector2(r, r), Vector2(r * 2 + 1, r * 2 + 1)), Color8(11, 12, 24))
		draw_rect(Rect2(p - Vector2(r - 1, r - 1), Vector2(r * 2 - 1, r * 2 - 1)), c)
	# marcador de la lectura elegida y su hora
	var px := _point(_index).x
	for k in 4:
		draw_rect(Rect2(px - k, CURVE.end.y + 8 + k, k * 2 + 1, 1), UI.LILAC)
	var hour: String = _events[_index].hora
	var w := UI.FONT.get_string_size(hour, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	draw_string(UI.FONT, Vector2(clampf(roundf(px - w / 2), 2, size.x - w - 2), CURVE.end.y + 23),
			hour, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UI.CREAM)
