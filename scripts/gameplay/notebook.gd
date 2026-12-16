extends CanvasLayer
## Libreta grande: pistas a la izquierda (con páginas), preguntas a la
## derecha que se responden solas con las pistas, y "Concluir caso" que se
## activa cuando todas tienen respuesta.

signal conclude_requested
signal closed

const BOOK_CENTER := Vector2(320, 180)
## Desplazamiento del sprite para que la libreta abierta quede centrada.
const BOOK_OFFSET := Vector2(-2, -66)
const OPEN_FRAMES := [0, 1, 2, 3]
const SPREAD := 4
const FLIP_FRAMES := [5, 6, 7]
const FRAME_TIME := 0.07
## Renglones disponibles para pistas en la página izquierda.
const PAGE_LINES := 14
const CLUE_WRAP := 172
const LINE := 17

const LEFT_X := 118
const RIGHT_X := 346
const TOP_Y := 30

var _case: CaseData
var _clues: Array = []
var _found: Dictionary = {}
var _page := 0
var _layout: Array = []      # páginas: listas de índices de pistas
var _busy := false
var _is_open := false

var _dim: ColorRect
var _book: Sprite2D
var _content: Control
var _left: Control
var _right: Control
var _page_label: Label
var _prev: TextureButton
var _next: TextureButton
var _conclude: Button
var _close: TextureButton


func _ready() -> void:
	layer = 10
	visible = false
	_dim = ColorRect.new()
	_dim.color = Color(0.02, 0.02, 0.05, 0.0)
	_dim.size = Vector2(640, 360)
	_dim.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			close())
	add_child(_dim)

	_book = Sprite2D.new()
	_book.texture = UI.tex("notebook_big")
	_book.hframes = 8
	_book.position = BOOK_CENTER
	_book.offset = BOOK_OFFSET
	add_child(_book)

	_content = Control.new()
	_content.size = Vector2(640, 360)
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_content)
	_left = Control.new()
	_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(_left)
	_right = Control.new()
	_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(_right)

	_content.add_child(_ink("PISTAS", UI.INK_RED, Vector2(LEFT_X, TOP_Y)))
	_content.add_child(_ink("PREGUNTAS", UI.INK_RED, Vector2(RIGHT_X, TOP_Y)))

	_prev = UI.arrow("left")
	_prev.position = Vector2(LEFT_X, 310)
	_prev.pressed.connect(_flip.bind(-1))
	_content.add_child(_prev)
	_next = UI.arrow("right")
	_next.position = Vector2(282, 310)
	_next.pressed.connect(_flip.bind(1))
	_content.add_child(_next)
	_page_label = _ink("", UI.INK, Vector2(LEFT_X, 308))
	_page_label.size = Vector2(173, 13)
	_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(_page_label)

	_conclude = UI.patch_button("CONCLUIR CASO", "conclude", Vector2(96, 16))
	_conclude.position = Vector2(458, 306)
	_conclude.pressed.connect(func(): conclude_requested.emit())
	_content.add_child(_conclude)
	_conclude.reset_size()

	_close = TextureButton.new()
	_close.texture_normal = UI.tex("close")
	_close.texture_hover = UI.tex("close_hover")
	_close.position = Vector2(572, 6)
	_close.focus_mode = Control.FOCUS_NONE
	_close.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_close.pressed.connect(close)
	_content.add_child(_close)
	_content.visible = false


func setup(case_data: CaseData) -> void:
	_case = case_data


func set_clues(clues: Array, found: Dictionary) -> void:
	_clues = clues
	_found = found
	_paginate()
	if _is_open:
		_page = clampi(_page, 0, _pages() - 1)
		_fill()


func is_open() -> bool:
	return _is_open


func all_answered() -> bool:
	for q: Dictionary in _case.questions:
		if not CaseData.is_answered(q, _found):
			return false
	return not _case.questions.is_empty()


func open() -> void:
	if _is_open or _busy:
		return
	_busy = true
	_is_open = true
	visible = true
	_page = maxi(0, _pages() - 1)   # abre en la página de la última pista
	_fill()
	_content.visible = false
	_book.frame = OPEN_FRAMES[0]
	_book.scale = Vector2(0.62, 0.62)
	_book.modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(_dim, "color:a", 0.7, 0.25)
	tw.tween_property(_book, "modulate:a", 1.0, 0.12)
	tw.tween_property(_book, "scale", Vector2(0.7, 0.7), 0.12)
	await tw.finished
	var grow := create_tween()
	grow.tween_property(_book, "scale", Vector2.ONE, FRAME_TIME * 4) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	for f in OPEN_FRAMES:
		_book.frame = f
		await get_tree().create_timer(FRAME_TIME).timeout
	_book.frame = SPREAD
	_book.scale = Vector2.ONE
	_content.visible = true
	_busy = false


func close() -> void:
	if not _is_open or _busy:
		return
	_busy = true
	_content.visible = false
	var shrink := create_tween()
	shrink.tween_property(_book, "scale", Vector2(0.7, 0.7), FRAME_TIME * 4) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	for i in range(OPEN_FRAMES.size() - 1, -1, -1):
		_book.frame = OPEN_FRAMES[i]
		await get_tree().create_timer(FRAME_TIME).timeout
	var tw := create_tween().set_parallel()
	tw.tween_property(_dim, "color:a", 0.0, 0.2)
	tw.tween_property(_book, "modulate:a", 0.0, 0.15)
	tw.tween_property(_book, "scale", Vector2(0.6, 0.6), 0.15)
	await tw.finished
	visible = false
	_is_open = false
	_busy = false
	closed.emit()


func _pages() -> int:
	return maxi(1, _layout.size())


## Reparte las pistas en páginas según cuántos renglones ocupa cada una.
func _paginate() -> void:
	_layout = []
	var page: Array = []
	var used := 0
	for i in _clues.size():
		var n := 1 + _text_lines(_clues[i].texto, CLUE_WRAP - 6)
		if used + n > PAGE_LINES and not page.is_empty():
			_layout.append(page)
			page = []
			used = 0
		page.append(i)
		used += n
	if not page.is_empty():
		_layout.append(page)


func _flip(dir: int) -> void:
	var p := clampi(_page + dir, 0, _pages() - 1)
	if p == _page or _busy:
		return
	_busy = true
	_left.visible = false
	var frames: Array = FLIP_FRAMES if dir > 0 else FLIP_FRAMES.duplicate()
	if dir < 0:
		frames.reverse()
	for f in frames:
		_book.frame = f
		await get_tree().create_timer(FRAME_TIME).timeout
	_book.frame = SPREAD
	_page = p
	_fill()
	_left.visible = true
	_busy = false


func _fill() -> void:
	for c in _left.get_children():
		c.queue_free()
	for c in _right.get_children():
		c.queue_free()
	# izquierda: pistas de esta página (hora y sensor, y debajo el registro)
	if _clues.is_empty():
		var empty := _ink("Todavía no marcas ninguna pista.", UI.INK_FADED,
				Vector2(LEFT_X, TOP_Y + LINE * 2))
		_left.add_child(empty)
	var ly := TOP_Y + LINE * 2
	var indices: Array = _layout[_page] if _page < _layout.size() else []
	for i: int in indices:
		var c: Dictionary = _clues[i]
		_left.add_child(_ink("%s %s · %s" % [c.fecha, c.hora, c.nombre], UI.INK_BLUE,
				Vector2(LEFT_X, ly)))
		ly += LINE
		var body := _ink(c.texto, UI.INK, Vector2(LEFT_X + 6, ly), CLUE_WRAP - 6)
		_left.add_child(body)
		ly += LINE * _lines(body)
	_page_label.text = "%d/%d" % [_page + 1, _pages()]
	_prev.visible = _page > 0
	_next.visible = _page < _pages() - 1

	# derecha: preguntas con su respuesta (o ??? mientras falten pistas)
	var y := TOP_Y + LINE * 2
	var n := 1
	for q: Dictionary in _case.questions:
		var ql := _ink("%d. %s" % [n, q.texto], UI.INK, Vector2(RIGHT_X, y), 208)
		_right.add_child(ql)
		y += LINE * _lines(ql)
		var answered := CaseData.is_answered(q, _found)
		var al := _ink(q.respuesta if answered else "???",
				UI.INK_BLUE if answered else UI.INK_FADED, Vector2(RIGHT_X + 6, y), 202)
		_right.add_child(al)
		y += LINE * _lines(al)
		n += 1
	_conclude.disabled = not all_answered()
	_conclude.mouse_default_cursor_shape = Control.CURSOR_ARROW if _conclude.disabled \
			else Control.CURSOR_POINTING_HAND


func _ink(text: String, color: Color, pos: Vector2, wrap := 0) -> Label:
	var l := UI.label(text, color, pos)
	l.add_theme_constant_override("line_spacing", LINE - 13)
	if wrap > 0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.set_meta("wrap", wrap)
		# el ancho se fija al entrar al árbol (antes el tema lo agranda)
		l.ready.connect(func(): l.size = Vector2(wrap, 0), CONNECT_ONE_SHOT)
	return l


## Líneas que ocupa un texto con autowrap (antes de que el Label se dibuje).
func _lines(l: Label) -> int:
	if not l.has_meta("wrap"):
		return 1
	return _text_lines(l.text, l.get_meta("wrap"))


func _text_lines(text: String, width: float) -> int:
	var para := TextParagraph.new()
	para.add_string(text, UI.FONT, 16)
	para.width = width
	para.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND \
			| TextServer.BREAK_ADAPTIVE
	return para.get_line_count()


func _unhandled_input(event: InputEvent) -> void:
	if not _is_open:
		return
	if event.is_action_pressed("ui_cancel"):
		close()
	elif event.is_action_pressed("ui_left"):
		_flip(-1)
	elif event.is_action_pressed("ui_right"):
		_flip(1)
	else:
		return
	get_viewport().set_input_as_handled()
