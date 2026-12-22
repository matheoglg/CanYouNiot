class_name OptionsMenu
extends CanvasLayer
## Menú de opciones: volúmenes, pantalla completa o ventana, volver al menú
## (con confirmación) y cerrar. Lo abren el menú principal y la rueda.
## Se cierra con Esc o con un clic fuera. Teclado: flechas y Enter.

signal exit_confirmed
signal closed

const SFX_BLIP := preload("res://assets/audio/sfx/hover_blip.wav")
const WIDTH := 252
const MARGIN := 22
const BTN_H := 20
const SLIDERS := [["GENERAL", "general"], ["MÚSICA", "music"], ["SFX", "sfx"]]

## En el menú principal no hay a dónde volver: se esconde el botón.
var show_exit := true

var _root: Control
var _panel: NinePatchRect
var _sliders := {}             # clave -> VolumeSlider
var _percents := {}            # clave -> Label
var _full: Button
var _window: Button
var _rows: Array = []          # filas para el teclado: {marks, act, side}
var _row := -1
var _confirm: Control
var _yes: Button
var _no: Button


func _ready() -> void:
	layer = 15
	visible = false
	_root = _dimmer(0.6, close)
	add_child(_root)
	_panel = _frame(Vector2(WIDTH, 226 if show_exit else 198))
	_root.add_child(_panel)

	var title := TextureRect.new()
	title.texture = UI.tex("options_title")
	title.position = Vector2(roundf((WIDTH - title.texture.get_width()) / 2.0), 6)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(title)

	var y := 50
	for s: Array in SLIDERS:
		_add_slider(s[0], s[1], y)
		y += 24
	y += 6
	var half := (WIDTH - MARGIN * 2 - 6) / 2
	_full = _button("FULLSCREEN", Vector2(MARGIN, y), half, func(): Settings.set_fullscreen(true))
	_window = _button("VENTANA", Vector2(MARGIN + half + 6, y), half,
			func(): Settings.set_fullscreen(false))
	_rows.append({"marks": [_full, _window],
			"act": func(): Settings.set_fullscreen(not Settings.fullscreen),
			"side": func(d: int): Settings.set_fullscreen(d < 0)})
	y += 28
	if show_exit:
		_wide_button("VOLVER AL MENÚ", y, _ask_exit)
		y += 28
	_wide_button("CERRAR", y, close)

	_build_confirm()
	Settings.changed.connect(_refresh)
	_refresh()


func open() -> void:
	visible = true
	_confirm.visible = false
	_select(-1)
	_refresh()
	_root.modulate.a = 0.0
	create_tween().tween_property(_root, "modulate:a", 1.0, 0.12)


func close() -> void:
	if not visible:
		return
	visible = false
	Settings.save()
	closed.emit()


func is_open() -> bool:
	return visible


# --- Construcción -----------------------------------------------------------------

## Fondo oscuro que tapa el juego; un clic en él llama a on_click.
func _dimmer(alpha: float, on_click: Callable) -> Control:
	var c := ColorRect.new()
	c.color = Color(0.02, 0.02, 0.05, alpha)
	c.size = Vector2(640, 360)
	c.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			on_click.call())
	return c


func _frame(size: Vector2) -> NinePatchRect:
	var n := NinePatchRect.new()
	n.texture = UI.tex("options_panel")
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		n.set_patch_margin(side, 8)
	n.size = size
	n.position = ((Vector2(640, 360) - size) / 2).round()
	n.mouse_filter = Control.MOUSE_FILTER_STOP
	return n


func _add_slider(text: String, key: String, y: int) -> void:
	var name_label := UI.label(text, UI.CREAM, Vector2(MARGIN, y))
	_panel.add_child(name_label)
	var s := VolumeSlider.new()
	s.position = Vector2(76, y)
	s.size = Vector2(118, 15)
	s.value_changed.connect(func(v: float): Settings.set_volume(key, v))
	s.released.connect(func():
		Settings.save()
		if key != "music":
			_blip())
	_panel.add_child(s)
	_sliders[key] = s
	var pct := UI.label("", UI.CREAM, Vector2(WIDTH - MARGIN - 34, y))
	pct.size = Vector2(34, 13)
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_panel.add_child(pct)
	_percents[key] = pct
	_rows.append({"marks": [name_label], "act": func(): pass, "side": s.nudge})


func _button(text: String, pos: Vector2, width: float, act: Callable, parent: Control = null) -> Button:
	var b := UI.patch_button(text, "button", Vector2(width, BTN_H))
	b.position = pos
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(func():
		_blip()
		act.call())
	(parent if parent else _panel).add_child(b)
	b.reset_size()
	return b


func _wide_button(text: String, y: int, act: Callable) -> void:
	var b := _button(text, Vector2(MARGIN, y), WIDTH - MARGIN * 2, act)
	_rows.append({"marks": [b], "act": func():
		_blip()
		act.call(), "side": func(_d: int): pass})


func _build_confirm() -> void:
	_confirm = _dimmer(0.6, func(): _confirm.visible = false)
	_confirm.visible = false
	add_child(_confirm)
	var box := _frame(Vector2(200, 82))
	_confirm.add_child(box)
	for line: Array in [["¿Estás seguro?", UI.CREAM, 13], ["Tu partida se guardará.", UI.DIM, 28]]:
		var l := UI.label(line[0], line[1], Vector2(0, line[2]))
		l.size = Vector2(200, 13)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(l)
	_yes = _button("SÍ", Vector2(39, 50), 56, func(): exit_confirmed.emit(), box)
	_no = _button("NO", Vector2(105, 50), 56, func(): _confirm.visible = false, box)


# --- Estado -----------------------------------------------------------------------

func _refresh() -> void:
	for key: String in _sliders:
		_sliders[key].set_value(Settings.volume(key))
		_percents[key].text = "%d%%" % roundi(Settings.volume(key) * 100)
	_mark_active(_full, Settings.fullscreen)
	_mark_active(_window, not Settings.fullscreen)


## El modo de pantalla en uso va encendido; el otro, apagado.
func _mark_active(b: Button, on: bool) -> void:
	UI.skin_button(b, "button" if on else "button_disabled")
	b.add_theme_color_override("font_color", UI.CREAM if on else UI.DIM)


func _ask_exit() -> void:
	_confirm.visible = true


func _blip() -> void:
	UI.play(self, SFX_BLIP)


func _select(i: int) -> void:
	_row = i
	for r in _rows.size():
		for m: Control in _rows[r].marks:
			m.modulate = Color(1.3, 1.15, 1.45) if r == i else Color.WHITE


# Se atiende en _input para que el teclado no llegue al menú de atrás.
func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey or event is InputEventJoypadButton):
		return
	if event is InputEventKey and event.keycode == KEY_F11:
		return
	get_viewport().set_input_as_handled()
	if _confirm.visible:
		if event.is_action_pressed("ui_cancel"):
			_confirm.visible = false
		elif event.is_action_pressed("ui_accept"):
			exit_confirmed.emit()
		return
	if event.is_action_pressed("ui_cancel"):
		close()
	elif event.is_action_pressed("ui_down", true):
		_select((_row + 1) % _rows.size())
	elif event.is_action_pressed("ui_up", true):
		_select(posmod(maxi(_row, 0) - 1, _rows.size()))
	elif _row >= 0 and event.is_action_pressed("ui_left", true):
		_rows[_row].side.call(-1)
	elif _row >= 0 and event.is_action_pressed("ui_right", true):
		_rows[_row].side.call(1)
	elif _row >= 0 and event.is_action_pressed("ui_accept"):
		_rows[_row].act.call()
