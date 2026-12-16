extends Control
## Línea de tiempo de las pistas marcadas, ordenadas por hora. Se ven tres:
## la del centro más grande; las flechas desplazan el carrusel.

signal clue_focused(clue: Dictionary)

const CARD := Vector2(60, 36)
const SPACING := 112.0
const LINE_Y := 33
const SIDE_SCALE := 0.8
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
	clip_contents = true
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
	# la nueva aparece desde su lugar, pequeña, y el carrusel se centra en ella
	card.position = _slot_pos(at - _current)
	card.scale = Vector2(0.2, 0.2)
	card.modulate.a = 0.0
	_current = at
	_layout(true)
	_update_controls()


func _make_card(clue: Dictionary) -> Control:
	var card := Control.new()
	card.size = CARD
	card.pivot_offset = CARD / 2
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.tooltip_text = ""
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
	var t := UI.label(clue.hora, UI.CREAM, Vector2(0, 20))
	t.size = Vector2(CARD.x, 13)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(t)
	card.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			var i := _cards.find(card)
			if i >= 0 and i != _current:
				_current = i
				_layout(true)
				_update_controls())
	return card


func _slot_pos(offset: int) -> Vector2:
	var cx := _track.size.x / 2 + offset * SPACING
	return Vector2(roundf(cx - CARD.x / 2), LINE_Y - 18)


func _layout(animate: bool) -> void:
	for i in _cards.size():
		var card := _cards[i]
		var off := i - _current
		var target := _slot_pos(clampi(off, -2, 2))
		var sc := Vector2.ONE if off == 0 else Vector2(SIDE_SCALE, SIDE_SCALE)
		var alpha := 1.0 if off == 0 else (0.75 if absi(off) == 1 else 0.0)
		(card.get_node("Bg") as NinePatchRect).texture = UI.tex(
				"clue_card_center" if off == 0 else "clue_card")
		card.z_index = 1 if off == 0 else 0
		card.mouse_filter = Control.MOUSE_FILTER_STOP if absi(off) <= 1 \
				else Control.MOUSE_FILTER_IGNORE
		if animate:
			var tw := card.create_tween().set_parallel()
			tw.tween_property(card, "position", target, ANIM) \
					.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(card, "scale", sc, ANIM).set_trans(Tween.TRANS_BACK) \
					.set_ease(Tween.EASE_OUT)
			tw.tween_property(card, "modulate:a", alpha, ANIM)
		else:
			card.position = target
			card.scale = sc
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
