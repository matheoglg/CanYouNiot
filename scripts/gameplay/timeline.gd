extends Control
## Línea de tiempo de las pistas marcadas, ordenadas por hora. Se ven tres:
## la del centro con el marco más grande; las flechas desplazan el carrusel.
## Clic en una pista: la centra y pide mostrar su descripción.

signal clue_focused(clue: Dictionary)
signal clue_clicked(clue: Dictionary, rect: Rect2)

const CARD := Vector2(60, 36)
const SPACING := 112.0
const LINE_Y := 33
## Marco de las tarjetas laterales: más chico que el del centro (sin escalar
## el texto, que con escala no entera se ve cortado).
const SIDE_INSET := Vector2(4, 3)
const ANIM := 0.25

var _clues: Array = []
var _cards: Array[Control] = []
var _current := 0
var _empty: Label
var _prev: TextureButton
var _next: TextureButton
var _track: Control
var _line: ColorRect


func _ready() -> void:
	var title := UI.label("TIMELINE", UI.LILAC, Vector2(0, 0))
	title.size = Vector2(size.x, 13)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)

	_line = ColorRect.new()
	var line := _line
	line.color = Color8(46, 52, 88)
	line.position = Vector2(24, LINE_Y)
	line.size = Vector2(size.x - 48, 1)
	add_child(line)

	_track = Control.new()
	_track.position = Vector2(22, 0)
	_track.size = Vector2(size.x - 44, size.y)
	_track.clip_contents = true
	_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_track)

	_empty = UI.label("AÚN NO HAY PISTAS MARCADAS", UI.RED)
	_empty.size = Vector2(size.x, 13)
	_empty.position = Vector2(0, LINE_Y - 7)
	_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_empty)

	_prev = UI.arrow("left")
	_prev.position = Vector2(6, LINE_Y - 5)
	_prev.pressed.connect(_step.bind(-1, _prev))
	add_child(_prev)
	_next = UI.arrow("right")
	_next.position = Vector2(size.x - 15, LINE_Y - 5)
	_next.pressed.connect(_step.bind(1, _next))
	add_child(_next)
	_update_controls()


func add_clue(clue: Dictionary) -> void:
	var at := _clues.size()
	for i in _clues.size():
		if clue.orden < _clues[i].orden:
			at = i
			break
	_clues.insert(at, clue)
	var card := _make_card(clue)
	_track.add_child(card)
	_cards.insert(at, card)
	# la nueva aparece en su lugar y el carrusel se centra en ella
	card.position = _slot_pos(at - _current) + Vector2(0, 8)
	card.modulate.a = 0.0
	_current = at
	_layout(true)
	_update_controls()


func remove_clue(key: String) -> void:
	for i in _clues.size():
		if _clues[i].key == key:
			_clues.remove_at(i)
			var card := _cards[i]
			_cards.remove_at(i)
			var tw := card.create_tween()
			tw.tween_property(card, "modulate:a", 0.0, 0.15)
			tw.tween_callback(card.queue_free)
			if _current >= i and _current > 0:
				_current -= 1
			_current = clampi(_current, 0, maxi(0, _clues.size() - 1))
			_layout(true)
			_update_controls()
			return


func _make_card(clue: Dictionary) -> Control:
	var card := Control.new()
	card.size = CARD
	card.pivot_offset = CARD / 2
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var bg := NinePatchRect.new()
	bg.name = "Bg"
	bg.texture = UI.tex("clue_card")
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		bg.set_patch_margin(side, 4)
	bg.size = CARD
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(bg)
	var icon := TextureRect.new()
	icon.texture = UI.tex("icon_" + clue.icono)
	icon.position = Vector2((CARD.x - 18) / 2, 3)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(icon)
	# una pista de otro año muestra el año en lugar de la hora
	var day: PackedStringArray = clue.fecha.split("/")
	var t := UI.label(day[2] if day.size() > 2 else clue.hora, UI.CREAM, Vector2(0, 20))
	t.size = Vector2(CARD.x, 13)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(t)
	card.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			var i := _cards.find(card)
			if i < 0:
				return
			if i != _current:
				_current = i
				_layout(true)
				_update_controls()
			# la descripción sale sobre el lugar del centro, adonde va la tarjeta
			clue_clicked.emit(_clues[i], Rect2(_track.global_position + _slot_pos(0), CARD)))
	return card


func _slot_pos(offset: int) -> Vector2:
	var cx := _track.size.x / 2 + offset * SPACING
	return Vector2(roundf(cx - CARD.x / 2), LINE_Y - 18)


func _layout(animate: bool) -> void:
	for i in _cards.size():
		var card := _cards[i]
		var off := i - _current
		var target := _slot_pos(clampi(off, -2, 2))
		var inset := Vector2.ZERO if off == 0 else SIDE_INSET
		var alpha := 1.0 if off == 0 else (0.7 if absi(off) == 1 else 0.0)
		var bg := card.get_node("Bg") as NinePatchRect
		bg.texture = UI.tex("clue_card_center" if off == 0 else "clue_card")
		card.z_index = 1 if off == 0 else 0
		card.mouse_filter = Control.MOUSE_FILTER_STOP if absi(off) <= 1 \
				else Control.MOUSE_FILTER_IGNORE
		if animate:
			var tw := card.create_tween().set_parallel()
			tw.tween_property(card, "position", target, ANIM) \
					.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(bg, "position", inset, ANIM).set_trans(Tween.TRANS_BACK) \
					.set_ease(Tween.EASE_OUT)
			tw.tween_property(bg, "size", CARD - inset * 2, ANIM).set_trans(Tween.TRANS_BACK) \
					.set_ease(Tween.EASE_OUT)
			tw.tween_property(card, "modulate:a", alpha, ANIM)
			# al final, a píxel entero
			tw.chain().tween_callback(func():
				card.position = target
				bg.position = inset
				bg.size = CARD - inset * 2)
		else:
			card.position = target
			bg.position = inset
			bg.size = CARD - inset * 2
			card.modulate.a = alpha
	if not _clues.is_empty():
		clue_focused.emit(_clues[_current])


func _step(dir: int, arrow: TextureButton) -> void:
	# la flecha se queda un instante del color "pulsado"
	arrow.modulate = Color(1.4, 1.2, 1.5)
	var tw := create_tween()
	tw.tween_property(arrow, "modulate", Color.WHITE, 0.25)
	var n := clampi(_current + dir, 0, _clues.size() - 1)
	if n != _current:
		_current = n
		_layout(true)
	_update_controls()


func _update_controls() -> void:
	_empty.visible = _clues.is_empty()
	_line.visible = not _clues.is_empty()
	_prev.disabled = _current <= 0
	_next.disabled = _current >= _clues.size() - 1
