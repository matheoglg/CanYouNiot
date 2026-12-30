extends Node2D
## Reproduce un guion de escena de historia (ver DialogueScript):
## tarjetas de fecha, narración centrada, ilustraciones animadas con fundidos,
## diálogos con retrato, música y ambiente.
##
## Controles: clic / Espacio / Enter avanza (si el texto se está escribiendo,
## lo completa). Mantener Ctrl avanza rápido. Rueda arriba o H abre el historial.
## La rueda de opciones (o Esc) permite salir: "Continuar" retoma la escena en
## la misma línea.

signal _advanced

const SCENES_DIR := "res://assets/sprites/scenes/%s.png"
const PORTRAITS_DIR := "res://assets/sprites/portraits/%s_%s.png"
const MUSIC_DIR := "res://assets/audio/music/%s.ogg"
const AMBIENT_DIR := "res://assets/audio/ambient/%s.ogg"
## Cuadros de las ilustraciones: en tira o en cuadrícula.
const FRAME := Vector2i(640, 360)
## Cuadros de las ilustraciones en alta.
const HD_FRAME := Vector2i(1024, 576)
const SMALL_FRAME := Vector2i(448, 252)
const MID_FRAME := Vector2i(480, 270)
const HD_SHADER := preload("res://scripts/cutscene/hd_scene.gdshader")
const SILENT_DB := -50.0

## Guion por defecto (si se abre esta escena directamente desde el editor).
@export_file("*.txt") var default_script := "res://data/scenes/pre_nivel_1.txt"
## Segundos por cuadro de las ilustraciones animadas (si el guion no dice otro).
@export var frame_time := 0.14

const SFX_PAYMENT := preload("res://assets/audio/sfx/respuesta_correcta.wav")

@onready var _bg: Sprite2D = $Background
@onready var _bg_blend: Sprite2D = $Background/Blend
@onready var _box: Control = $DialogueBox
@onready var _narration: Label = $Narration
@onready var _card_date: Label = $Card/Date
@onready var _card_time: Label = $Card/Time
@onready var _card: Control = $Card
@onready var _screen_arrow: TextureRect = $ScreenArrow
@onready var _history: CanvasLayer = $History
@onready var _history_text: RichTextLabel = $History/Text
@onready var _controls_hint: Label = $ControlsHint
@onready var _ambient: AudioStreamPlayer = $Ambient
@onready var _clic: AudioStreamPlayer = $ClicSfx
@onready var _fade: ColorRect = $FadeLayer/Fade

## Instrucciones que esperan al jugador: por una de ellas se retoma la escena.
const STOPS := ["tarjeta", "narracion", "nota", "pago", "linea"]

var _signature: Label = null
var _line := 0                 # instrucción actual del guion
var _leaving := false
var _buttons: Control
var _options := OptionsMenu.new()
var _characters := {}          # nombre visible → id de retrato
var _last_expr := {}           # id → última expresión usada
var _waiting := false
var _reveal: Tween             # fundido de narración/tarjeta en curso
var _ambient_tween: Tween
var _frame_t := 0.0
var _bg_frame_time := 0.14
var _bg_smooth := false        # fundido entre cuadros (para movimientos lentos)
var _skip_t := 0.0
var _arrow_tween: Tween
var _arrow_y := 0.0


func _ready() -> void:
	# las escenas se dibujan a la resolución de la ventana (no a 640x360) para
	# que las ilustraciones en alta no pierdan detalle
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_bg.visible = false
	_narration.modulate.a = 0.0
	_card.modulate.a = 0.0
	_screen_arrow.visible = false
	_arrow_y = _screen_arrow.position.y
	_history.visible = false
	_fade.color.a = 0.0
	var tw := create_tween()
	tw.tween_interval(5.0)
	tw.tween_property(_controls_hint, "modulate:a", 0.0, 1.5)
	_build_buttons()
	var path := Flow.cutscene_script if not Flow.cutscene_script.is_empty() else default_script
	_run(DialogueScript.load_file(path))


func _exit_tree() -> void:
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT


# --- Bucle principal ------------------------------------------------------------

func _run(cmds: Array[Dictionary]) -> void:
	var from := clampi(Flow.cutscene_line, 0, cmds.size())
	await _catch_up(cmds, from)
	for i in range(from, cmds.size()):
		if not is_inside_tree() or _leaving:
			return
		var cmd := cmds[i]
		if cmd.type in STOPS:
			_line = i
		match cmd.type:
			"personaje":
				var parts: PackedStringArray = cmd.arg.split("=")
				_characters[parts[0].strip_edges()] = parts[1].strip_edges()
			"tarjeta":
				await _show_card(cmd.arg)
			"narracion":
				await _show_narration(cmd.arg)
			"nota":
				await _show_note(cmd.arg)
			"pago":
				await _show_payment()
			"fondo":
				await _show_background(cmd.args[0], _num(cmd.args, 1, 2.0),
						_num(cmd.args, 2, frame_time), cmd.args.has("suave"))
			"negro":
				await _to_black(_num(cmd.args, 0, 1.5))
			"musica":
				Music.play(MUSIC_DIR % cmd.args[0], _num(cmd.args, 1, 0.0), _num(cmd.args, 2, 0.0))
			"musica_fin":
				Music.stop(_num(cmd.args, 0, 1.0))
			"ambiente":
				_play_ambient(cmd.args[0], _num(cmd.args, 1, 0.0), _num(cmd.args, 2, 0.0))
			"ambiente_fin":
				_stop_ambient(_num(cmd.args, 0, 1.0))
			"esperar":
				await _wait(_num(cmd.args, 0, 1.0))
			"linea":
				await _show_line(cmd)
			_:
				push_warning("Comando desconocido en la línea %d: @%s" % [cmd.line, cmd.type])
	await _finish()


## Al retomar una escena: deja puestos los personajes, la ilustración, la
## música y el ambiente que había en esa línea, sin repetir lo anterior.
func _catch_up(cmds: Array[Dictionary], to: int) -> void:
	var bg := {}
	var music := {}
	var ambient := {}
	for i in to:
		var cmd := cmds[i]
		match cmd.type:
			"personaje":
				var parts: PackedStringArray = cmd.arg.split("=")
				_characters[parts[0].strip_edges()] = parts[1].strip_edges()
			"fondo":
				bg = cmd
			"negro", "tarjeta", "narracion", "nota", "pago":
				bg = {}
			"musica":
				music = cmd
			"musica_fin":
				music = {}
			"ambiente":
				ambient = cmd
			"ambiente_fin":
				ambient = {}
			"linea":
				_add_history("[color=#cd95de]%s:[/color] %s" % [cmd.name, _escape(cmd.text)])
				if not cmd.expr.is_empty():
					_last_expr[_characters.get(cmd.name, cmd.name.to_lower())] = cmd.expr
	if not music.is_empty():
		Music.play(MUSIC_DIR % music.args[0], 1.5, _num(music.args, 2, 0.0))
	if not ambient.is_empty():
		_play_ambient(ambient.args[0], 1.5, _num(ambient.args, 2, 0.0))
	if not bg.is_empty():
		await _show_background(bg.args[0], 1.0, _num(bg.args, 2, frame_time), bg.args.has("suave"))


# --- Opciones y salida ------------------------------------------------------------

func _build_buttons() -> void:
	_buttons = UI.panel(Vector2(63, 24))
	_buttons.position = Vector2(6, 6)
	_buttons.modulate.a = 0.85
	_buttons.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_buttons)
	move_child(_buttons, _controls_hint.get_index())
	var b := SystemButtons.new()
	b.position = Vector2(8, 4)
	b.settings_requested.connect(_open_options)
	_buttons.add_child(b)
	add_child(_options)
	_options.exit_confirmed.connect(_save_and_exit)
	_options.closed.connect(func(): _box.process_mode = Node.PROCESS_MODE_INHERIT)


func _open_options() -> void:
	if not _leaving:
		_box.process_mode = Node.PROCESS_MODE_DISABLED   # el diálogo espera
		_options.open()


func _save_and_exit() -> void:
	if _leaving:
		return
	_leaving = true
	Flow.save_scene(_line)
	_options.close()
	Music.stop(0.9)
	_stop_ambient(0.9)
	_box.stop_typing_sound()
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.9)
	await tw.finished
	get_tree().change_scene_to_file(Flow.MAIN_MENU)


func _finish() -> void:
	_leaving = true   # ya no se puede salir a mitad del cambio de escena
	_buttons.visible = false
	await _box.disappear(0.3)
	Music.stop(1.5)
	_stop_ambient(1.5)
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 1.2)
	await tw.finished
	await _wait(0.4)
	Flow.end_cutscene()


# --- Comandos -------------------------------------------------------------------

func _show_card(arg: String) -> void:
	await _box.disappear()
	await _to_black(0.8)
	var parts := arg.split("|")
	_card_date.text = parts[0].strip_edges()
	_card_time.text = parts[1].strip_edges() if parts.size() > 1 else ""
	var card_text := _card_date.text
	if not _card_time.text.is_empty():
		card_text += " · " + _card_time.text
	_add_history("[color=#cd95de]- %s -[/color]" % card_text)
	await _reveal_and_wait(_card)


## "Caso N Completado" en grande y debajo lo que se cobró (de Progress).
func _show_payment() -> void:
	await _box.disappear()
	await _to_black(0.8)
	var c := _card.duplicate() as Control
	_card.add_sibling(c)
	var title := c.get_node("Date") as Label
	var pay := c.get_node("Time") as Label
	title.text = "Caso %d Completado" % Progress.last_case
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_color", UI.CREAM)
	title.position.y -= 14
	pay.text = "Pago: + $%d" % Progress.last_payment
	pay.add_theme_font_size_override("font_size", 32)
	pay.add_theme_color_override("font_color", UI.GREEN)
	pay.position.y += 2
	_add_history("[color=#cd95de]- %s · %s -[/color]" % [title.text, pay.text])
	UI.play(self, SFX_PAYMENT, -4.0)
	await _reveal_and_wait(c)
	c.queue_free()


func _show_narration(text: String) -> void:
	await _box.disappear()
	await _to_black(0.8)
	_narration.text = text
	_add_history("[color=#a8a0b8]%s[/color]" % _escape(text))
	await _reveal_and_wait(_narration)


## Texto centrado con una firma abajo a la derecha ("@nota Texto | -M").
func _show_note(arg: String) -> void:
	var parts := arg.split("|")
	var sign := parts[1].strip_edges() if parts.size() > 1 else ""
	if _signature == null:
		_signature = _narration.duplicate() as Label
		_signature.name = "Signature"
		_signature.autowrap_mode = TextServer.AUTOWRAP_OFF
		_signature.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_signature.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		_signature.position = Vector2(400, 290)
		_signature.size = Vector2(200, 40)
		_signature.add_theme_font_size_override("font_size", 32)
		_signature.add_theme_color_override("font_color", Color("#cd95de"))
		_narration.get_parent().add_child(_signature)
	_signature.text = sign
	_signature.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_interval(_d(0.9))
	tw.tween_property(_signature, "modulate:a", 1.0, _d(0.6))
	await _show_narration(parts[0].strip_edges())
	var out := create_tween()
	out.tween_property(_signature, "modulate:a", 0.0, _d(0.3))
	await out.finished


## Aparece un texto en pantalla negra, espera el clic y se desvanece.
func _reveal_and_wait(node: CanvasItem) -> void:
	_reveal = create_tween()
	_reveal.tween_property(node, "modulate:a", 1.0, _d(1.2)).from(0.0)
	await _reveal.finished
	_set_screen_arrow(true)
	await _wait_click()
	_set_screen_arrow(false)
	var out := create_tween()
	out.tween_property(node, "modulate:a", 0.0, _d(0.5))
	await out.finished


## time_per_frame: segundos por cuadro. smooth: cada cuadro aparece con un
## fundido sobre el anterior, para animaciones lentas como el vaho del bus.
func _show_background(name: String, fade: float, time_per_frame: float, smooth: bool) -> void:
	var tex := load(SCENES_DIR % name) as Texture2D
	if tex == null:
		push_error("Ilustración no encontrada: %s" % name)
		return
	_bg.texture = tex
	var cell := FRAME
	for size: Vector2i in [HD_FRAME, MID_FRAME, SMALL_FRAME]:
		if tex.get_height() % size.y == 0 and tex.get_width() % size.x == 0:
			cell = size
	_bg.frame = 0
	_bg.hframes = maxi(1, tex.get_width() / cell.x)
	_bg.vframes = maxi(1, tex.get_height() / cell.y)
	_bg.scale = Vector2.ONE * (float(FRAME.x) / cell.x)
	_bg.material = null
	if cell != FRAME:   # escala no entera: el shader mantiene los pixeles parejos
		var mat := ShaderMaterial.new()
		mat.shader = HD_SHADER
		mat.set_shader_parameter("art", tex)
		mat.set_shader_parameter("frames", Vector2(_bg.hframes, _bg.vframes))
		_bg.material = mat
	var count := _bg.hframes * _bg.vframes
	_bg_blend.texture = tex
	_bg_blend.frame = 0
	_bg_blend.hframes = _bg.hframes
	_bg_blend.vframes = _bg.vframes
	_bg_blend.material = _bg.material
	_bg_blend.frame = 1 % count
	_bg_blend.self_modulate.a = 0.0
	_bg_blend.visible = smooth and count > 1
	_bg_frame_time = maxf(time_per_frame, 0.01)
	_bg_smooth = smooth
	_frame_t = 0.0
	_bg.visible = true
	if fade <= 0.0:   # cambio directo, sin pasar por negro
		_bg.modulate = Color.WHITE
		return
	_bg.modulate = Color.BLACK
	var tw := create_tween()
	tw.tween_property(_bg, "modulate", Color.WHITE, _d(fade)) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished


func _to_black(time: float) -> void:
	if not _bg.visible:
		return
	var tw := create_tween()
	tw.tween_property(_bg, "modulate", Color.BLACK, _d(time))
	await tw.finished
	_bg.visible = false


func _show_line(cmd: Dictionary) -> void:
	var id: String = _characters.get(cmd.name, cmd.name.to_lower())
	var expr: String = cmd.expr if not cmd.expr.is_empty() else _last_expr.get(id, "neutral")
	_last_expr[id] = expr
	var portrait := _portrait(id, expr)
	_add_history("[color=#cd95de]%s:[/color] %s" % [cmd.name, _escape(cmd.text)])
	_box.appear()
	var pages: PackedStringArray = _box.paginate(cmd.text)
	var coded: PackedStringArray = _box.markup(pages)
	for i in pages.size():
		_box.show_page(cmd.name, portrait, coded[i], pages[i])
		await _wait_click()


func _portrait(id: String, expr: String) -> Texture2D:
	for candidate in [PORTRAITS_DIR % [id, expr], PORTRAITS_DIR % [id, "neutral"]]:
		if ResourceLoader.exists(candidate):
			return load(candidate)
	return null


func _play_ambient(name: String, fade: float, db: float) -> void:
	var stream := load(AMBIENT_DIR % name) as AudioStream
	if stream == null:
		return
	if stream is AudioStreamOggVorbis:
		stream.loop = true
	_ambient.stream = stream
	_ambient.volume_db = SILENT_DB if fade > 0.0 else db
	_ambient.play()
	_tween_ambient(db, fade)


func _stop_ambient(fade: float) -> void:
	if _ambient.playing:
		_tween_ambient(SILENT_DB, fade, true)


func _tween_ambient(db: float, time: float, stop_after := false) -> void:
	if _ambient_tween and _ambient_tween.is_valid():
		_ambient_tween.kill()
	_ambient_tween = create_tween()
	_ambient_tween.tween_property(_ambient, "volume_db", db, maxf(time, 0.01))
	if stop_after:
		_ambient_tween.tween_callback(_ambient.stop)


# --- Entrada --------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if _history.visible:
		_history_input(event)


func _unhandled_input(event: InputEvent) -> void:
	if _history.visible or _options.is_open() or _leaving:
		return
	if event.is_action_pressed("ui_cancel"):
		_open_options()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				_advance(true)
			MOUSE_BUTTON_WHEEL_UP:
				_open_history()
	elif event.is_action_pressed("ui_accept"):
		_advance(true)
	elif event is InputEventKey and event.pressed and event.keycode == KEY_H:
		_open_history()


func _process(delta: float) -> void:
	# ilustración animada
	var count := _bg.hframes * _bg.vframes
	if _bg.visible and count > 1:
		_frame_t += delta
		if _frame_t >= _bg_frame_time:
			_frame_t -= _bg_frame_time
			_bg.frame = (_bg.frame + 1) % count
			_bg_blend.frame = (_bg.frame + 1) % count
		if _bg_smooth:
			_bg_blend.self_modulate.a = _frame_t / _bg_frame_time
	# Ctrl mantenido: avanza rápido
	if _skipping():
		_skip_t += delta
		if _skip_t >= 0.06:
			_skip_t = 0.0
			_advance(false)


## sound: el clic suena solo cuando se avanza (no al completar el texto).
func _advance(sound: bool) -> void:
	if _box.typing:
		_box.complete()
		return
	if _reveal and _reveal.is_running():
		_reveal.custom_step(10.0)
		return
	if _waiting:
		_waiting = false
		if sound:
			_clic.play()
		_advanced.emit()


func _wait_click() -> void:
	_waiting = true
	await _advanced


func _wait(sec: float) -> void:
	await get_tree().create_timer(_d(sec)).timeout


func _skipping() -> bool:
	return Input.is_key_pressed(KEY_CTRL) and not _history.visible and not _options.is_open() \
			and (not _leaving or not _buttons.visible)


## Duración de una transición (mucho más corta mientras se mantiene Ctrl).
func _d(sec: float) -> float:
	return sec * 0.1 if _skipping() else sec


func _set_screen_arrow(on: bool) -> void:
	_screen_arrow.visible = on
	if _arrow_tween and _arrow_tween.is_valid():
		_arrow_tween.kill()
	_screen_arrow.position.y = _arrow_y
	if on:
		_arrow_tween = create_tween().set_loops()
		_arrow_tween.tween_property(_screen_arrow, "position:y", _arrow_y + 2.0, 0.35) \
				.set_trans(Tween.TRANS_SINE)
		_arrow_tween.tween_property(_screen_arrow, "position:y", _arrow_y, 0.35) \
				.set_trans(Tween.TRANS_SINE)


# --- Historial ------------------------------------------------------------------

func _add_history(bbcode: String) -> void:
	_history_text.append_text(bbcode + "\n\n")


func _open_history() -> void:
	_history.visible = true
	_box.stop_typing_sound()
	_history_text.scroll_to_line(maxi(0, _history_text.get_line_count() - 1))


func _close_history() -> void:
	_history.visible = false
	if _box.typing:
		_box.complete()


## Rueda: desplaza el historial (al llegar abajo y seguir bajando, se cierra).
## Clic, Esc, Enter o H: cierra.
func _history_input(event: InputEvent) -> void:
	var bar := _history_text.get_v_scroll_bar()
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_DOWN:
				if bar.value >= bar.max_value - bar.page - 1.0:
					_close_history()
					get_viewport().set_input_as_handled()
			MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT:
				_close_history()
				get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept") \
			or (event is InputEventKey and event.pressed and event.keycode == KEY_H):
		_close_history()
		get_viewport().set_input_as_handled()


# --- Utilidades -----------------------------------------------------------------

static func _num(args: PackedStringArray, i: int, default: float) -> float:
	return args[i].to_float() if args.size() > i else default


static func _escape(text: String) -> String:
	return text.replace("[", "[lb]")
