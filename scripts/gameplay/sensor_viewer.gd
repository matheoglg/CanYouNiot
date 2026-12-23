extends Control
## Pantalla central: registros del sensor elegido en el mapa.
## "Marcar como pista" manda el registro elegido a la libreta y al timeline.
##
## Hay tres vistas, según "vista" en el JSON del sensor:
##   lista (por defecto)  registros en filas; las flechas ▲▼ (o ↑/↓, la rueda
##                        o un clic) eligen cuál, y la página cambia sola
##   red                  igual, con el estado y la IP de cada dispositivo
##   medidor              una lectura a la vez con su curva; flechas ◀▶

signal mark_requested(sensor_id: String, index: int)
signal unmark_requested(sensor_id: String, index: int)
signal notebook_requested

const ROWS := 8
const ROW_H := 18
const SFX_STEP := preload("res://assets/audio/sfx/hover_blip.wav")
const DEVICE_RECT := Rect2(50, 24, 333, 190)

var _case: CaseData
var _sensor: Dictionary = {}
var _page := 0
var _selected := -1
var _is_marked: Callable = func(_s, _i): return false

var _title: RichTextLabel
var _device: NinePatchRect
var _clock: Label
var _page_label: Label
var _rows: Array[Control] = []
var _gauge: GaugeView
var _status_icon: TextureRect
var _placeholder: Label
var _mark: Button
var _arrows := {}               # "up", "down", "left", "right" -> TextureButton
var _notebook: TextureButton
var _badge: NinePatchRect
var _badge_label: Label


func _ready() -> void:
	_title = UI.rich("", Vector2(8, 5), Vector2(380, 14))
	add_child(_title)

	_notebook = TextureButton.new()
	_notebook.texture_normal = UI.tex("notebook_icon")
	_notebook.position = Vector2(403, 4)
	_notebook.focus_mode = Control.FOCUS_NONE
	_notebook.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_notebook.pivot_offset = Vector2(11, 12)
	_notebook.pressed.connect(func(): notebook_requested.emit())
	_notebook.mouse_entered.connect(func(): _notebook.position.y = 3)
	_notebook.mouse_exited.connect(func(): _notebook.position.y = 4)
	add_child(_notebook)
	# contador: pastilla que se estira con el número (letra chica)
	_badge = NinePatchRect.new()
	_badge.texture = UI.tex("badge")
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		_badge.set_patch_margin(side, 6)
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_notebook.add_child(_badge)
	_badge_label = UI.small_label("0", UI.CREAM, Vector2(0, 2))
	_badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_badge.add_child(_badge_label)

	_device = NinePatchRect.new()
	_device.texture = UI.tex("device")
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		_device.set_patch_margin(side, 6)
	_device.position = DEVICE_RECT.position
	_device.size = DEVICE_RECT.size
	add_child(_device)

	_clock = UI.label("", UI.CREAM, Vector2(12, 7))
	_device.add_child(_clock)
	_page_label = UI.label("", UI.DIM, Vector2(0, 7))
	_page_label.size = Vector2(DEVICE_RECT.size.x - 36, 13)
	_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_device.add_child(_page_label)
	_status_icon = TextureRect.new()
	_status_icon.texture = UI.tex("battery")
	_status_icon.position = Vector2(DEVICE_RECT.size.x - 25, 10)
	_device.add_child(_status_icon)
	var divider := ColorRect.new()
	divider.color = UI.CYAN_DARK
	divider.position = Vector2(8, 23)
	divider.size = Vector2(DEVICE_RECT.size.x - 16, 1)
	_device.add_child(divider)

	for i in ROWS:
		_rows.append(_make_row(i))

	_gauge = GaugeView.new()
	_gauge.position = Vector2(8, 26)
	_gauge.size = Vector2(DEVICE_RECT.size.x - 16, 156)
	_gauge.picked.connect(func(i: int):
		UI.play(self, SFX_STEP, -8.0)
		_select(i))
	_device.add_child(_gauge)

	_placeholder = UI.label("SELECCIONA UN SENSOR EN EL MAPA", UI.DIM)
	_placeholder.size = Vector2(DEVICE_RECT.size.x, 13)
	_placeholder.position = Vector2(0, 92)
	_placeholder.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_device.add_child(_placeholder)

	_mark = UI.patch_button("MARCAR COMO PISTA", "button", Vector2(118, 16))
	_mark.position = Vector2(roundf(DEVICE_RECT.get_center().x - 59), 222)
	_mark.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_mark.pressed.connect(_on_mark)
	add_child(_mark)
	_mark.reset_size()
	# un par de flechas por orientación; se muestra el de la vista actual
	for side: String in ["up", "down", "left", "right"]:
		var b := UI.big_arrow(side)
		b.pressed.connect(_step.bind(-1 if side in ["up", "left"] else 1))
		add_child(b)
		_arrows[side] = b
	_arrows.up.position = Vector2(DEVICE_RECT.end.x + 6, DEVICE_RECT.get_center().y - 23)
	_arrows.down.position = Vector2(DEVICE_RECT.end.x + 6, DEVICE_RECT.get_center().y + 3)
	_arrows.left.position = _mark.position + Vector2(-27, -2)
	_arrows.right.position = _mark.position + Vector2(122, -2)
	_refresh()


func setup(case_data: CaseData, is_marked: Callable) -> void:
	_case = case_data
	_is_marked = is_marked


func set_clue_count(n: int) -> void:
	var text := str(n)
	var w := UI.SMALL.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UI.SMALL_SIZE).x
	var bw := maxf(13, ceilf(w) + 7)
	if int(bw) % 2 == 0:
		bw += 1
	_badge.size = Vector2(bw, 13)
	_badge.position = Vector2(24 - bw + 5, -4)
	_badge_label.size = Vector2(bw, 9)
	_badge_label.text = text
	_badge.visible = n > 0


## Para que el visor se repinte cuando se quita una pista desde afuera.
func refresh() -> void:
	_refresh()


## Pequeño salto de la libreta cuando entra una pista nueva.
func bump_notebook() -> void:
	var tw := create_tween()
	tw.tween_property(_notebook, "scale", Vector2(1.3, 1.3), 0.08)
	tw.tween_property(_notebook, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK)


func show_sensor(id: String) -> void:
	_sensor = _case.sensor(id)
	_page = 0
	# el medidor siempre muestra una lectura; las listas esperan a que se elija
	_selected = 0 if _view() == "medidor" else -1
	if _view() == "medidor":
		_gauge.setup(_events(), func(i: int) -> bool: return _is_marked.call(id, i))
	_refresh()


func _view() -> String:
	return _sensor.get("vista", "lista")


func _make_row(i: int) -> Control:
	var row := Control.new()
	row.position = Vector2(8, 28 + i * ROW_H)
	row.size = Vector2(DEVICE_RECT.size.x - 16, ROW_H - 1)
	row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var bg := ColorRect.new()
	bg.name = "Bg"
	bg.size = row.size
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(bg)
	var pin := ColorRect.new()
	pin.name = "Pin"
	pin.color = UI.LILAC
	pin.position = Vector2(2, 7)
	pin.size = Vector2(3, 3)
	pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(pin)
	var t := UI.label("", UI.CYAN, Vector2(8, 1))
	t.name = "Time"
	row.add_child(t)
	var txt := UI.label("", UI.CREAM, Vector2(54, 1))
	txt.name = "Text"
	row.add_child(txt)
	var ip := UI.label("", UI.CYAN, Vector2(row.size.x - 86, 1))
	ip.name = "Ip"
	ip.size = Vector2(80, 13)
	ip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(ip)
	row.gui_input.connect(_on_row_input.bind(i))
	row.mouse_entered.connect(_paint_rows)
	row.mouse_exited.connect(_paint_rows)
	_device.add_child(row)
	return row


func _events() -> Array:
	return _sensor.get("eventos", [])


func _pages() -> int:
	return maxi(1, ceili(_events().size() / float(ROWS)))


func _refresh() -> void:
	var has := not _sensor.is_empty()
	_placeholder.visible = not has
	if has:
		_title.text = "%s - %s [color=#%s]|[/color] %s" % [_sensor.codigo, _sensor.tipo,
				UI.CYAN.to_html(false), _sensor.nombre]
	else:
		_title.text = "[color=#%s]SIN SENSOR[/color]" % UI.DIM.to_html(false)
	var gauge := _view() == "medidor"
	_gauge.visible = has and gauge
	_status_icon.texture = UI.tex("wifi" if _view() == "red" else "battery")
	_page_label.text = ""
	if has:
		_page_label.text = "%d/%d" % [_selected + 1, _events().size()] if gauge \
				else "PÁG %d/%d" % [_page + 1, _pages()]
	var evs := _events()
	for i in ROWS:
		var idx := _page * ROWS + i
		var row := _rows[i]
		row.visible = has and not gauge and idx < evs.size()
		if row.visible:
			# un registro de otro año muestra el año en lugar de la hora
			var day: PackedStringArray = evs[idx].fecha.split("/")
			(row.get_node("Time") as Label).text = "[%s]" % (day[2] if day.size() > 2 else evs[idx].hora)
			(row.get_node("Text") as Label).text = evs[idx].texto
			(row.get_node("Ip") as Label).text = evs[idx].get("ip", "")
	if gauge and has:
		_gauge.show_reading(_selected)
	var sel: Dictionary = evs[_selected] if _selected >= 0 and _selected < evs.size() else {}
	if sel.is_empty():
		_clock.text = evs[0].fecha + " · --:--" if has and not evs.is_empty() else ""
	else:
		_clock.text = "%s · %s" % [sel.fecha, sel.hora]
	for side: String in _arrows:
		var b: TextureButton = _arrows[side]
		b.visible = has and (side in ["left", "right"]) == gauge
		b.disabled = _selected == 0 if side in ["up", "left"] else _selected >= evs.size() - 1
		b.mouse_default_cursor_shape = Control.CURSOR_ARROW if b.disabled \
				else Control.CURSOR_POINTING_HAND
	_paint_rows()
	_update_button()


func _paint_rows() -> void:
	var mouse := get_global_mouse_position()
	for i in ROWS:
		var row := _rows[i]
		var idx := _page * ROWS + i
		var marked: bool = row.visible and _is_marked.call(_sensor.get("id", ""), idx)
		var bg := row.get_node("Bg") as ColorRect
		if idx == _selected:
			bg.color = Color8(52, 40, 86)
		elif row.visible and row.get_global_rect().has_point(mouse):
			bg.color = Color8(24, 30, 54)
		else:
			bg.color = Color(0, 0, 0, 0)
		row.get_node("Pin").visible = marked
		var text_color := UI.CREAM
		var side_color := UI.CYAN
		if row.visible and not _events()[idx].get("conocido", true):
			text_color = UI.ORANGE   # dispositivo desconocido en la red
			side_color = UI.ORANGE
		if marked:
			text_color = UI.LILAC
			side_color = UI.LILAC_DARK
		(row.get_node("Text") as Label).add_theme_color_override("font_color", text_color)
		for n in ["Time", "Ip"]:
			(row.get_node(n) as Label).add_theme_color_override("font_color", side_color)


func _update_button() -> void:
	if _selected < 0 or _sensor.is_empty():
		_mark.text = "MARCAR COMO PISTA"
		_mark.disabled = true
	elif _is_marked.call(_sensor.id, _selected):
		_mark.text = "QUITAR PISTA"
		_mark.disabled = false
	else:
		_mark.text = "MARCAR COMO PISTA"
		_mark.disabled = false
	_mark.mouse_default_cursor_shape = Control.CURSOR_ARROW if _mark.disabled \
			else Control.CURSOR_POINTING_HAND


func _on_row_input(event: InputEvent, i: int) -> void:
	if event is InputEventMouseButton and event.pressed \
			and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_step(-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_select(_page * ROWS + i)
		if event.double_click and not _mark.disabled \
				and not _is_marked.call(_sensor.id, _selected):
			_on_mark()


func _select(idx: int) -> void:
	var n := _events().size()
	if n == 0:
		return
	_selected = clampi(idx, 0, n - 1)
	_page = _selected / ROWS
	_refresh()


## Pasa al registro anterior o siguiente (el primero, si no había ninguno).
func _step(dir: int) -> void:
	if _sensor.is_empty():
		return
	var to := _page * ROWS if _selected < 0 else clampi(_selected + dir, 0, _events().size() - 1)
	if to == _selected:
		return
	UI.play(self, SFX_STEP, -8.0)
	_select(to)


func _turn(dir: int) -> void:
	if _sensor.is_empty():
		return
	var p := clampi(_page + dir, 0, _pages() - 1)
	if p == _page:
		return
	_page = p
	_selected = -1
	_refresh()


func _on_mark() -> void:
	if _mark.disabled:
		return
	if _is_marked.call(_sensor.id, _selected):
		unmark_requested.emit(_sensor.id, _selected)
		_refresh()
		return
	mark_requested.emit(_sensor.id, _selected)
	if _view() == "medidor":
		_refresh()
		return
	var row := _rows[_selected % ROWS]
	var tw := create_tween()
	(row.get_node("Bg") as ColorRect).color = UI.LILAC
	tw.tween_interval(0.08)
	tw.tween_callback(_refresh)


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _sensor.is_empty():
		return
	var gauge := _view() == "medidor"
	if event.is_action_pressed("ui_down", true):
		_step(1)
	elif event.is_action_pressed("ui_up", true):
		_step(-1)
	elif event.is_action_pressed("ui_left", true):
		if gauge:
			_step(-1)
		else:
			_turn(-1)
	elif event.is_action_pressed("ui_right", true):
		if gauge:
			_step(1)
		else:
			_turn(1)
	elif event.is_action_pressed("ui_accept"):
		_on_mark()
	else:
		return
	get_viewport().set_input_as_handled()
