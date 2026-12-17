extends Control
## Descripción breve de una pista del timeline, con la opción de quitarla.
## Se cierra con clic afuera o con Esc.

signal remove_requested(key: String)

const WIDTH := 260

var _clue: Dictionary = {}
var _panel: NinePatchRect
var _head: Label
var _text: Label
var _detail: Label
var _remove: Button


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel = UI.panel(Vector2(WIDTH, 60))
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_panel)
	_head = UI.label("", UI.CYAN, Vector2(6, 3))
	_panel.add_child(_head)
	_text = UI.label("", UI.CREAM, Vector2(6, 16))
	_panel.add_child(_text)
	_detail = UI.label("", UI.LILAC, Vector2(6, 29))
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel.add_child(_detail)
	_remove = UI.patch_button("QUITAR", "button", Vector2(52, 16))
	_remove.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_remove.pressed.connect(func():
		remove_requested.emit(_clue.key)
		close())
	_panel.add_child(_remove)
	_remove.reset_size()


## rect: lugar de la tarjeta (coordenadas de pantalla); sale encima.
func open(clue: Dictionary, rect: Rect2) -> void:
	_clue = clue
	_head.text = "%s %s · %s %s" % [clue.fecha, clue.hora, clue.tipo, clue.nombre]
	_text.text = clue.texto
	_detail.text = clue.get("detalle", "")
	_detail.size = Vector2(WIDTH - 12, 13)
	var lines := _line_count(_detail.text, WIDTH - 12) if _detail.text != "" else 0
	var h := 32 + lines * 13 + 22
	_panel.size = Vector2(WIDTH, h)
	_remove.position = Vector2(WIDTH - 58, h - 20)
	var x := clampf(roundf(rect.get_center().x - WIDTH / 2.0), 6, 640 - WIDTH - 6)
	_panel.position = Vector2(x, rect.position.y - h - 4) - global_position
	visible = true
	_panel.modulate.a = 0.0
	create_tween().tween_property(_panel, "modulate:a", 1.0, 0.1)


func close() -> void:
	visible = false


func is_open() -> bool:
	return visible


func _line_count(text: String, width: float) -> int:
	var para := TextParagraph.new()
	para.add_string(text, UI.FONT, 16)
	para.width = width
	para.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND \
			| TextServer.BREAK_ADAPTIVE
	return para.get_line_count()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed \
			and not _panel.get_global_rect().has_point(event.position):
		# un clic afuera cierra; si cae en otra tarjeta, esa la vuelve a abrir
		close()
