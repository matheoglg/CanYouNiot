extends CanvasLayer
## Libreta grande. Izquierda: pistas marcadas (con páginas). Derecha: las
## preguntas del caso, una a la vez. Sus opciones solo aparecen al marcar las
## pistas que las respaldan; la correcta se pone verde (las demás grises) y
## pasa a la siguiente, una incorrecta se pone roja. "Concluir caso" se
## activa cuando todas están respondidas.

signal conclude_requested
signal closed
signal progress_changed

const BOOK_CENTER := Vector2(320, 180)
## Esquina del cuadro respecto al centro de la libreta abierta.
const FRAME_ORIGIN := Vector2(-208, -238)
const OPEN_FRAMES := [0, 1, 2, 3]
const SPREAD := 4
const FLIP_FRAMES := [5, 6, 7]
const FRAME_TIME := 0.07

## Renglones de la libreta (en pantalla): el primero y el paso entre ellos.
const FIRST_LINE := 67.0
const LINE := 13.33
const LEFT_X := 166
const LEFT_W := 124
const RIGHT_X := 344
const RIGHT_W := 134
const PAGE_LINES := 14
const RIGHT_LINES := 15
## Tiempo que la pregunta recién respondida se queda con sus opciones.
const SHOW_ANSWER := 1.3

const SFX_PAGE := preload("res://assets/audio/sfx/book_paging.wav")
const SFX_RIGHT := preload("res://assets/audio/sfx/respuesta_correcta.wav")
const SFX_WRONG := preload("res://assets/audio/sfx/wrong_answer.wav")

var _case: CaseData
var _clues: Array = []
var _found: Dictionary = {}
## Por pregunta: {"done": bool, "wrong": [índices de opciones fallidas]}
var _answers: Array = []
var _just_answered := -1
var _page := 0
var _layout: Array = []
var _busy := false
var _is_open := false

var _dim: ColorRect
var _holder: Node2D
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

	_holder = Node2D.new()
	_holder.position = BOOK_CENTER
	add_child(_holder)
	_book = Sprite2D.new()
	_book.texture = UI.tex("notebook_big")
	_book.hframes = 8
	_book.centered = false
	_book.position = FRAME_ORIGIN
	_holder.add_child(_book)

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

	_content.add_child(_ink("PISTAS", UI.INK_RED, Vector2(LEFT_X, _line_y(-1))))
	_content.add_child(_ink("PREGUNTAS", UI.INK_RED, Vector2(RIGHT_X, _line_y(-1))))

	_prev = UI.arrow("left")
	_prev.position = Vector2(LEFT_X, 266)
	_prev.pressed.connect(_flip.bind(-1))
	_content.add_child(_prev)
	_next = UI.arrow("right")
	_next.position = Vector2(LEFT_X + LEFT_W - 9, 266)
	_next.pressed.connect(_flip.bind(1))
	_content.add_child(_next)
	_page_label = _ink("", UI.INK, Vector2(LEFT_X, 268))
	_page_label.size = Vector2(LEFT_W, 9)
	_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(_page_label)

	_conclude = UI.patch_button("CONCLUIR CASO", "conclude", Vector2(90, 16))
	_conclude.position = Vector2(RIGHT_X + RIGHT_W - 86, 264)
	_conclude.pressed.connect(func(): conclude_requested.emit())
	_content.add_child(_conclude)
	_conclude.reset_size()

	_close = TextureButton.new()
	_close.texture_normal = UI.tex("close")
	_close.texture_hover = UI.tex("close_hover")
	_close.position = Vector2(516, 41)
	_close.focus_mode = Control.FOCUS_NONE
	_close.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_close.pressed.connect(close)
	_content.add_child(_close)
	_content.visible = false


func setup(case_data: CaseData) -> void:
	_case = case_data
	_answers = []
	for q in _case.questions:
		_answers.append({"done": false, "wrong": []})


func set_clues(clues: Array, found: Dictionary) -> void:
	_clues = clues
	_found = found
	_paginate()
	if _is_open and not _busy:
		_page = clampi(_page, 0, _pages() - 1)
		_fill()


## Estado de las preguntas, para guardar y continuar la partida.
func get_answers() -> Array:
	return _answers.duplicate(true)


func set_answers(answers: Array) -> void:
	for i in mini(answers.size(), _answers.size()):
		_answers[i] = {"done": bool(answers[i].get("done", false)),
				"wrong": Array(answers[i].get("wrong", []))}


func is_open() -> bool:
	return _is_open


func all_answered() -> bool:
	for a: Dictionary in _answers:
		if not a.done:
			return false
	return not _answers.is_empty()


func open() -> void:
	if _is_open or _busy:
		return
	_busy = true
	_is_open = true
	visible = true
	UI.play(self, SFX_PAGE, -4.0)
	_page = maxi(0, _pages() - 1)   # abre en la página de la última pista
	_fill()
	_content.visible = false
	_book.frame = OPEN_FRAMES[0]
	_holder.scale = Vector2(0.8, 0.8)
	_book.modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(_dim, "color:a", 0.7, 0.25)
	tw.tween_property(_book, "modulate:a", 1.0, 0.12)
	tw.tween_property(_holder, "scale", Vector2(0.85, 0.85), 0.12)
	await tw.finished
	var grow := create_tween()
	grow.tween_property(_holder, "scale", Vector2.ONE, FRAME_TIME * 4) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	for f in OPEN_FRAMES:
		_book.frame = f
		await get_tree().create_timer(FRAME_TIME).timeout
	_book.frame = SPREAD
	_holder.scale = Vector2.ONE
	_content.visible = true
	_busy = false


func close() -> void:
	if not _is_open or _busy:
		return
	_busy = true
	_content.visible = false
	var shrink := create_tween()
	shrink.tween_property(_holder, "scale", Vector2(0.85, 0.85), FRAME_TIME * 4) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	for i in range(OPEN_FRAMES.size() - 1, -1, -1):
		_book.frame = OPEN_FRAMES[i]
		await get_tree().create_timer(FRAME_TIME).timeout
	var tw := create_tween().set_parallel()
	tw.tween_property(_dim, "color:a", 0.0, 0.2)
	tw.tween_property(_book, "modulate:a", 0.0, 0.15)
	tw.tween_property(_holder, "scale", Vector2(0.75, 0.75), 0.15)
	await tw.finished
	visible = false
	_is_open = false
	_busy = false
	_just_answered = -1
	closed.emit()


func _line_y(i: float) -> int:
	return roundi(FIRST_LINE + i * LINE)


func _pages() -> int:
	return maxi(1, _layout.size())


## Reparte las pistas en páginas según cuántos renglones ocupa cada una.
func _paginate() -> void:
	_layout = []
	var page: Array = []
	var used := 0
	for i in _clues.size():
		var n := 1 + _text_lines(_clues[i].texto, LEFT_W - 6)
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
	UI.play(self, SFX_PAGE, -6.0)
	_left.visible = false
	var frames: Array = FLIP_FRAMES.duplicate()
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
	_fill_left()
	_fill_right()


func _fill_left() -> void:
	for c in _left.get_children():
		c.queue_free()
	if _clues.is_empty():
		_left.add_child(_ink("Todavía no marcas ninguna pista.", UI.INK_FADED,
				Vector2(LEFT_X, _line_y(0)), LEFT_W))
	var line := 0
	var indices: Array = _layout[_page] if _page < _layout.size() else []
	for i: int in indices:
		var c: Dictionary = _clues[i]
		_left.add_child(_ink("%s %s · %s" % [c.fecha, c.hora, c.nombre], UI.INK_BLUE,
				Vector2(LEFT_X, _line_y(line))))
		line += 1
		var body := _ink(c.texto, UI.INK, Vector2(LEFT_X + 6, _line_y(line)), LEFT_W - 6)
		_left.add_child(body)
		line += _text_lines(c.texto, LEFT_W - 6)
	_page_label.text = "%d/%d" % [_page + 1, _pages()]
	_prev.visible = _page > 0
	_next.visible = _page < _pages() - 1


func _fill_right() -> void:
	for c in _right.get_children():
		c.queue_free()
	var line := 0
	for qi in range(_first_question(), _last_question() + 1):
		var q: Dictionary = _case.questions[qi]
		var a: Dictionary = _answers[qi]
		var qtext := "%d. %s" % [qi + 1, q.texto]
		_right.add_child(_ink(qtext, UI.INK, Vector2(RIGHT_X, _line_y(line)), RIGHT_W))
		line += _text_lines(qtext, RIGHT_W)
		var opts: Array = q.get("opciones", [])
		var right := CaseData.correct_option(q)
		if a.done and qi != _just_answered:
			# respondida: solo queda la correcta, en verde
			var t: String = "> " + opts[right].texto
			_right.add_child(_ink(t, UI.INK_GREEN, Vector2(RIGHT_X + 4, _line_y(line)),
					RIGHT_W - 4))
			line += _text_lines(t, RIGHT_W - 4)
			continue
		var shown: Array = range(opts.size()) if a.done else \
				CaseData.unlocked_options(q, _found)
		if shown.is_empty():
			var hint := "(Marca pistas que respondan esto)"
			_right.add_child(_ink(hint, UI.INK_FADED, Vector2(RIGHT_X + 4, _line_y(line)),
					RIGHT_W - 4))
			line += _text_lines(hint, RIGHT_W - 4)
		for oi: int in shown:
			var t: String = "- " + opts[oi].texto
			var color := UI.INK
			if a.done:
				color = UI.INK_GREEN if oi == right else UI.INK_GRAY
			elif a.wrong.has(oi):
				color = UI.INK_RED
			var l := _ink(t, color, Vector2(RIGHT_X + 4, _line_y(line)), RIGHT_W - 4)
			if not a.done and not a.wrong.has(oi):
				_make_option(l, qi, oi)
			_right.add_child(l)
			line += _text_lines(t, RIGHT_W - 4)
		line += 0
	_conclude.disabled = not all_answered()
	_conclude.mouse_default_cursor_shape = Control.CURSOR_ARROW if _conclude.disabled \
			else Control.CURSOR_POINTING_HAND


## La pregunta actual es la última que se ve; la siguiente espera a que se
## recoja la que se acaba de responder.
func _last_question() -> int:
	return _just_answered if _just_answered >= 0 \
			else mini(_current_question(), _case.questions.size() - 1)


## Si todo no cabe en la página, se ocultan las respondidas más antiguas.
func _first_question() -> int:
	var last := _last_question()
	var total := 0
	for qi in range(last, -1, -1):
		var q: Dictionary = _case.questions[qi]
		var opts: Array = q.get("opciones", [])
		total += _text_lines("%d. %s" % [qi + 1, q.texto], RIGHT_W)
		if _answers[qi].done and qi != _just_answered:
			total += _text_lines("> " + opts[CaseData.correct_option(q)].texto, RIGHT_W - 4)
		else:
			for o: Dictionary in opts:
				total += _text_lines("- " + o.texto, RIGHT_W - 4)
		if total > RIGHT_LINES:
			return mini(qi + 1, last)
	return 0


func _current_question() -> int:
	for i in _answers.size():
		if not _answers[i].done:
			return i
	return _answers.size()


func _make_option(l: Label, qi: int, oi: int) -> void:
	l.mouse_filter = Control.MOUSE_FILTER_STOP
	l.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	l.mouse_entered.connect(func(): l.add_theme_color_override("font_color", UI.INK_BLUE))
	l.mouse_exited.connect(func(): l.add_theme_color_override("font_color", UI.INK))
	l.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_choose(qi, oi))


func _choose(qi: int, oi: int) -> void:
	if _busy or _answers[qi].done:
		return
	var q: Dictionary = _case.questions[qi]
	if oi == CaseData.correct_option(q):
		_answers[qi].done = true
		_just_answered = qi
		UI.play(self, SFX_RIGHT, -3.0)
		_fill_right()
		progress_changed.emit()
		# la respuesta se queda un momento con las demás en gris y luego
		# aparece la siguiente pregunta
		await get_tree().create_timer(SHOW_ANSWER).timeout
		if _just_answered == qi:
			_just_answered = -1
			if _is_open:
				_fill_right()
	else:
		if not _answers[qi].wrong.has(oi):
			_answers[qi].wrong.append(oi)
		UI.play(self, SFX_WRONG, -6.0)
		_fill_right()
		progress_changed.emit()


func _ink(text: String, color: Color, pos: Vector2, wrap := 0) -> Label:
	var l := UI.small_label(text, color, pos)
	l.add_theme_constant_override("line_spacing", roundi(LINE) - 9)
	if wrap > 0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.set_meta("wrap", wrap)
		# el ancho se fija al entrar al árbol (antes el tema lo agranda)
		l.ready.connect(func(): l.size = Vector2(wrap, 0), CONNECT_ONE_SHOT)
	return l


func _text_lines(text: String, width: float) -> int:
	var para := TextParagraph.new()
	para.add_string(text, UI.SMALL, UI.SMALL_SIZE)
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
