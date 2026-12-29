class_name UI
## Colores y ayudas compartidas por la pantalla de investigación.

const FONT := preload("res://assets/fonts/m5x7.ttf")
## Letra chica (Tiny5) para la libreta y los contadores; nítida a tamaño 8.
const SMALL := preload("res://assets/fonts/tiny5.ttf")
const SMALL_SIZE := 8
const SPRITES := "res://assets/sprites/gameplay/"

const CREAM := Color8(252, 240, 217)
const CYAN := Color8(86, 169, 196)
const CYAN_LIGHT := Color8(150, 215, 232)
const CYAN_DARK := Color8(56, 125, 150)
const LILAC := Color8(205, 149, 222)
const LILAC_DARK := Color8(139, 92, 160)
const DIM := Color8(96, 104, 150)
const RED := Color8(226, 88, 98)
const INK := Color8(48, 40, 78)
const INK_BLUE := Color8(44, 86, 158)
const INK_RED := Color8(168, 62, 74)
const INK_FADED := Color8(158, 146, 130)
const INK_GREEN := Color8(46, 128, 70)
const INK_GRAY := Color8(150, 144, 136)
const ORANGE := Color8(240, 168, 88)
const GREEN := Color8(110, 200, 120)


static func label(text: String, color := CREAM, pos := Vector2.ZERO) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func small_label(text: String, color := CREAM, pos := Vector2.ZERO) -> Label:
	var l := label(text, color, pos)
	l.add_theme_font_override("font", SMALL)
	l.add_theme_font_size_override("font_size", SMALL_SIZE)
	return l


## Sonido de una sola vez colgado de `owner`; se borra al terminar.
static func play(owner: Node, stream: AudioStream, db := 0.0, bus := &"SFX") -> void:
	if stream == null or not owner.is_inside_tree():
		return
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = db
	p.bus = bus
	owner.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


## Panel 9-patch de menús y avisos.
static func panel(size: Vector2) -> NinePatchRect:
	var n := NinePatchRect.new()
	n.texture = tex("menu_panel")
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		n.set_patch_margin(side, 4)
	n.size = size
	return n


static func rich(bbcode: String, pos: Vector2, size: Vector2) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.text = bbcode
	r.position = pos
	r.size = size
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_OFF
	r.add_theme_font_override("normal_font", FONT)
	r.add_theme_font_size_override("normal_font_size", 16)
	r.add_theme_color_override("default_color", CREAM)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func tex(name: String) -> Texture2D:
	return load(SPRITES + name + ".png")


## Botón con textura 9-patch (el "Marcar como pista" y el "Concluir caso").
static func patch_button(text: String, prefix: String, size: Vector2) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", FONT)
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_color_override("font_color", CREAM)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", LILAC)
	b.add_theme_color_override("font_disabled_color", Color8(140, 140, 150))
	skin_button(b, prefix)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	# el tamaño va al final: antes de los overrides el tema por defecto lo agranda
	b.custom_minimum_size = size
	b.size = size
	return b


## Cambia la textura de un patch_button (p. ej. de encendido a apagado).
static func skin_button(b: Button, prefix: String) -> void:
	for state in ["normal", "hover", "pressed", "disabled"]:
		var file := prefix if state == "normal" else "%s_%s" % [prefix, state]
		if not ResourceLoader.exists(SPRITES + file + ".png"):
			file = prefix
		var sb := StyleBoxTexture.new()
		sb.texture = tex(file)
		sb.set_texture_margin_all(6)
		sb.content_margin_top = 0
		sb.content_margin_bottom = 2
		b.add_theme_stylebox_override(state, sb)


## Flecha con estados normal / hover / pulsada / desactivada.
static func arrow(side: String) -> TextureButton:
	var b := TextureButton.new()
	b.texture_normal = tex("arrow_" + side)
	b.texture_hover = tex("arrow_%s_hover" % side)
	b.texture_pressed = tex("arrow_%s_pressed" % side)
	b.texture_disabled = tex("arrow_%s_disabled" % side)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return b


## Lo que se ve de un registro en listas y tarjetas: la hora; el año si es de
## otro año; o el día si queda fuera de los del caso ("dias" en su JSON).
static func short_time(fecha: String, hora: String, days: Array) -> String:
	var p := fecha.split("/")
	if p.size() > 2:
		return p[2]
	return hora if days.is_empty() or days.has(fecha) else fecha


## La misma flecha con una zona de clic más grande que el dibujo.
static func big_arrow(side: String) -> TextureButton:
	var b := arrow(side)
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_KEEP_CENTERED
	b.custom_minimum_size = Vector2(23, 21)
	b.size = b.custom_minimum_size
	return b


## "05/04" + "23:20" -> "2026-04-05 23:20", para ordenar cronológicamente.
## Una fecha de otro año se escribe completa: "14/02/2022".
static func sort_key(fecha: String, hora: String) -> String:
	var p := fecha.split("/")
	if p.size() < 2:
		return fecha + hora
	return "%s-%s-%s %s" % [p[2] if p.size() > 2 else "2026", p[1], p[0], hora]
