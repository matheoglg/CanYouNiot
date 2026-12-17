extends CanvasLayer
## Menú de la rueda de configuración: "Opciones" (todavía vacío) y "Salir al
## menú principal", que pide confirmación. Al confirmar se guarda la partida.

signal exit_confirmed
signal closed

const SFX_BLIP := preload("res://assets/audio/sfx/hover_blip.wav")
const MENU_POS := Vector2(6, 38)
const ITEMS := ["OPCIONES", "SALIR AL MENÚ PRINCIPAL"]

var _blocker: ColorRect
var _menu: NinePatchRect
var _items: Array[Label] = []
var _confirm: Control
var _toast: Label


func _ready() -> void:
	layer = 15
	visible = false
	_blocker = ColorRect.new()
	_blocker.color = Color(0, 0, 0, 0)
	_blocker.size = Vector2(640, 360)
	_blocker.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and not _confirm.visible:
			close())
	add_child(_blocker)

	_menu = UI.panel(Vector2(150, 34))
	_menu.position = MENU_POS
	add_child(_menu)
	for i in ITEMS.size():
		var l := UI.label(ITEMS[i], UI.CREAM, Vector2(6, 3 + i * 14))
		l.size = Vector2(138, 13)
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		l.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		l.mouse_entered.connect(func(): l.add_theme_color_override("font_color", UI.LILAC))
		l.mouse_exited.connect(func(): l.add_theme_color_override("font_color", UI.CREAM))
		l.gui_input.connect(_on_item.bind(i))
		_menu.add_child(l)
		_items.append(l)
	_toast = UI.label("Próximamente", UI.DIM, Vector2(84, 3))
	_toast.visible = false
	_menu.add_child(_toast)

	_build_confirm()


func _build_confirm() -> void:
	_confirm = Control.new()
	_confirm.size = Vector2(640, 360)
	_confirm.visible = false
	add_child(_confirm)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.05, 0.6)
	dim.size = Vector2(640, 360)
	_confirm.add_child(dim)
	var box := UI.panel(Vector2(220, 72))
	box.position = Vector2(210, 144)
	_confirm.add_child(box)
	var q := UI.label("¿Salir al menú principal?", UI.CREAM, Vector2(0, 8))
	q.size = Vector2(220, 13)
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(q)
	var sub := UI.label("Tu investigación se guardará.", UI.DIM, Vector2(0, 22))
	sub.size = Vector2(220, 13)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)
	var yes := UI.patch_button("SÍ", "button", Vector2(50, 16))
	yes.position = Vector2(48, 46)
	yes.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	yes.pressed.connect(func():
		_blip()
		exit_confirmed.emit())
	box.add_child(yes)
	yes.reset_size()
	var no := UI.patch_button("NO", "button", Vector2(50, 16))
	no.position = Vector2(122, 46)
	no.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	no.pressed.connect(func():
		_blip()
		_confirm.visible = false
		close())
	box.add_child(no)
	no.reset_size()


func open() -> void:
	visible = true
	_confirm.visible = false
	_toast.visible = false
	_menu.modulate.a = 0.0
	_menu.position = MENU_POS - Vector2(0, 4)
	var tw := create_tween().set_parallel()
	tw.tween_property(_menu, "modulate:a", 1.0, 0.1)
	tw.tween_property(_menu, "position", MENU_POS, 0.12).set_trans(Tween.TRANS_SINE)


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func is_open() -> bool:
	return visible


func _on_item(e: InputEvent, i: int) -> void:
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		return
	_blip()
	if i == 0:
		# todavía no hay opciones
		_toast.visible = true
		var tw := create_tween()
		tw.tween_interval(0.9)
		tw.tween_callback(func(): _toast.visible = false)
	else:
		_confirm.visible = true


func _blip() -> void:
	UI.play(self, SFX_BLIP, 0.0)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		if _confirm.visible:
			_confirm.visible = false
		close()
		get_viewport().set_input_as_handled()
