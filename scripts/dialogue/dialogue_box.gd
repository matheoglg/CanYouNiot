extends Control
## Caja de diálogo estilo novela visual: retrato, pestaña con el nombre,
## texto que se escribe letra por letra con sonido y flecha de "siguiente".

signal typing_finished

@export var chars_per_second := 48.0
## Pausa extra después de . ! ? … y después de , ; :
@export var sentence_pause := 0.14
@export var comma_pause := 0.05
@export var max_lines := 3

const SPEECH_COLOR := Color("fcf0d9")
const THOUGHT_COLOR := Color("cd95de")
const ACTION_COLOR := Color("56a9c4")
const TAB_SIDES := 30  # ancho de los márgenes del 9-patch de la pestaña (8 + 20) + aire

@onready var _text: RichTextLabel = $Text
@onready var _name_tab: NinePatchRect = $NameTab
@onready var _name: Label = $NameTab/Name
@onready var _portrait: TextureRect = $Portrait
@onready var _arrow: TextureRect = $Arrow
@onready var _typing_sfx: AudioStreamPlayer = $TypingSfx

var typing := false
var _plain := ""
var _shown := 0
var _total := 0
var _t := 0.0
var _delay := 0.0
var _arrow_y := 0.0
var _arrow_tween: Tween
var _fade_tween: Tween


func _ready() -> void:
	_arrow_y = _arrow.position.y
	_arrow.visible = false
	modulate.a = 0.0
	visible = false


## Muestra la caja (con un fundido corto) si estaba oculta.
func appear(time := 0.2) -> void:
	if visible and modulate.a >= 1.0:
		return
	visible = true
	_fade(1.0, time)


func disappear(time := 0.2) -> void:
	if not visible:
		return
	stop_typing_sound()
	_fade(0.0, time)
	await _fade_tween.finished
	visible = false


## Escribe una página de texto. bbcode ya trae los colores de pensamiento y acción.
func show_page(speaker: String, portrait: Texture2D, bbcode: String, plain: String) -> void:
	_name.text = speaker
	var font := _name.get_theme_font("font")
	var w := font.get_string_size(speaker, HORIZONTAL_ALIGNMENT_LEFT, -1,
			_name.get_theme_font_size("font_size")).x
	_name_tab.size.x = ceilf(w) + TAB_SIDES
	_name_tab.visible = not speaker.is_empty()
	_portrait.texture = portrait
	_text.text = bbcode
	_plain = plain
	_total = _text.get_total_character_count()
	_shown = 0
	_text.visible_characters = 0
	_t = 0.0
	_delay = 1.0 / chars_per_second
	typing = true
	_set_arrow(false)
	if not _typing_sfx.playing:
		_typing_sfx.play()


## Termina de escribir de golpe (primer clic mientras escribe).
func complete() -> void:
	if not typing:
		return
	_shown = _total
	_text.visible_characters = -1
	_finish()


func stop_typing_sound() -> void:
	_typing_sfx.stop()


func _process(delta: float) -> void:
	if not typing:
		return
	_t += delta
	while _t >= _delay and _shown < _total:
		_t -= _delay
		_shown += 1
		_text.visible_characters = _shown
		_delay = _delay_after(_shown - 1)
	if _shown >= _total:
		_finish()


func _delay_after(i: int) -> float:
	var base := 1.0 / chars_per_second
	if i < 0 or i >= _plain.length():
		return base
	var c := _plain[i]
	var next := _plain[i + 1] if i + 1 < _plain.length() else " "
	if next != " ":
		return base
	if c in ".!?…":
		return base + sentence_pause
	if c in ",;:":
		return base + comma_pause
	return base


func _finish() -> void:
	typing = false
	_typing_sfx.stop()
	_set_arrow(true)
	typing_finished.emit()


func _set_arrow(on: bool) -> void:
	_arrow.visible = on
	if _arrow_tween and _arrow_tween.is_valid():
		_arrow_tween.kill()
	_arrow.position.y = _arrow_y
	if on:
		# la flecha sube y baja mientras espera el clic
		_arrow_tween = create_tween().set_loops()
		_arrow_tween.tween_property(_arrow, "position:y", _arrow_y + 2.0, 0.35) \
				.set_trans(Tween.TRANS_SINE)
		_arrow_tween.tween_property(_arrow, "position:y", _arrow_y, 0.35) \
				.set_trans(Tween.TRANS_SINE)


func _fade(to: float, time: float) -> void:
	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(self, "modulate:a", to, time)


# --- Texto: páginas y colores -------------------------------------------------

## Divide un texto largo en páginas que quepan en la caja (cortando por oraciones).
func paginate(text: String) -> PackedStringArray:
	var pages := PackedStringArray()
	var cur := ""
	for sentence in _sentences(text):
		var candidate := sentence if cur.is_empty() else cur + " " + sentence
		if _fits(candidate):
			cur = candidate
			continue
		if not cur.is_empty():
			pages.append(cur)
			cur = ""
		if _fits(sentence):
			cur = sentence
			continue
		for word in sentence.split(" ", false):  # oración demasiado larga: por palabras
			var c2 := word if cur.is_empty() else cur + " " + word
			if _fits(c2) or cur.is_empty():
				cur = c2
			else:
				pages.append(cur)
				cur = word
	if not cur.is_empty():
		pages.append(cur)
	return pages


## Convierte páginas de texto plano a BBCode con colores. Los paréntesis
## (pensamientos) y asteriscos (acciones) pueden abrirse en una página y
## cerrarse en la siguiente.
func markup(pages: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	var thought := false
	var action := false
	for page in pages:
		var s := ""
		if thought:
			s += "[color=#%s]" % THOUGHT_COLOR.to_html(false)
		if action:
			s += "[color=#%s]" % ACTION_COLOR.to_html(false)
		for c in page:
			if c == "(" and not thought:
				thought = true
				s += "[color=#%s](" % THOUGHT_COLOR.to_html(false)
			elif c == ")" and thought:
				thought = false
				s += ")[/color]"
			elif c == "*":
				action = not action
				s += ("[color=#%s]*" % ACTION_COLOR.to_html(false)) if action else "*[/color]"
			elif c == "[":
				s += "[lb]"
			else:
				s += c
		if action:
			s += "[/color]"
		if thought:
			s += "[/color]"
		out.append(s)
	return out


func _fits(text: String) -> bool:
	var font := _text.get_theme_font("normal_font")
	var fs := _text.get_theme_font_size("normal_font_size")
	var sep := _text.get_theme_constant("line_separation")
	var size := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT,
			_text.size.x, fs)
	var line_h := font.get_height(fs)
	var lines := roundi(size.y / line_h)
	return lines <= max_lines and lines * (line_h + sep) - sep <= _text.size.y + 1


static func _sentences(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	var cur := ""
	var i := 0
	while i < text.length():
		var c := text[i]
		cur += c
		if c in ".!?…":
			# junta los cierres que siguen: ?) ”
			while i + 1 < text.length() and text[i + 1] in ".!?…)”\"*":
				i += 1
				cur += text[i]
			if i + 1 >= text.length() or text[i + 1] == " ":
				out.append(cur.strip_edges())
				cur = ""
		i += 1
	if not cur.strip_edges().is_empty():
		out.append(cur.strip_edges())
	return out
