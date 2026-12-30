extends Control
## Pantalla de investigación: arma el caso y conecta mapa, visor, timeline,
## libreta, oficina y menú de opciones.
##
## Al entrar: pantalla negra con la radio policial; al terminar, los paneles
## llegan uno a uno (oficina y mapa, luego header, visor y timeline) y empieza
## la música en aleatorio. Al resolver el caso sigue la escena final.

const DEFAULT_CASE := "res://data/cases/caso_01.json"
## Audio de la locutora si el caso no indica otro en "radio" ("" = sin radio).
const DEFAULT_RADIO := "res://assets/audio/sfx/radiopol.wav"
const SFX_SENSOR := preload("res://assets/audio/sfx/clic_sensor.wav")
const SFX_PENCIL := preload("res://assets/audio/sfx/pencil_writing.wav")
const SFX_UNMARK := preload("res://assets/audio/sfx/hover_blip.wav")
const SFX_SOLVED := preload("res://assets/audio/sfx/caso_concluido.wav")

@onready var _header: Control = $Header
@onready var _map: Control = $Map
@onready var _viewer: Control = $Viewer
@onready var _timeline: Control = $Timeline
@onready var _office: Control = $Office
@onready var _popup: Control = $Popup
@onready var _notebook: CanvasLayer = $Notebook
@onready var _settings: CanvasLayer = $OptionsMenu
@onready var _fade: ColorRect = $FadeLayer/Fade
@onready var _radio_label: Label = $FadeLayer/Radio
@onready var _wave: RadioWave = $FadeLayer/RadioWave
@onready var _stamp: Label = $FadeLayer/Stamp
@onready var _band: ColorRect = $FadeLayer/Band

var _case: CaseData
var _clues: Array = []            # pistas marcadas, en orden cronológico
var _marked: Dictionary = {}      # "sensor:índice" -> true
var _found: Dictionary = {}       # id de evento marcado -> true
var _seen: Dictionary = {}        # sensores ya abiertos
var _viewing := ""
var _done := false
var _leaving := false
var _ready_to_play := false
var _radio: AudioStreamPlayer


func _ready() -> void:
	var path: String = Flow.case_path if Flow.case_path != "" else DEFAULT_CASE
	_case = CaseData.load_file(path)
	_header.setup(_case.info.get("numero", 1), _case.info.get("titulo", ""),
			_case.info.get("estado_mia", ""))
	_header.settings_requested.connect(_settings.open)
	_map.setup(_case)
	_map.sensor_selected.connect(_on_sensor_selected)
	_viewer.setup(_case, func(s: String, i: int) -> bool: return _marked.has("%s:%d" % [s, i]))
	_viewer.mark_requested.connect(_on_mark)
	_viewer.unmark_requested.connect(_on_unmark)
	_viewer.notebook_requested.connect(_open_notebook)
	_viewer.set_clue_count(0)
	_office.set_place(_case.info.get("oficina", ""))
	_timeline.clue_clicked.connect(_popup.open)
	_popup.remove_requested.connect(_on_unmark_key)
	_notebook.setup(_case)
	_notebook.set_clues(_clues, _found)
	_notebook.conclude_requested.connect(_on_conclude)
	_notebook.closed.connect(func(): _viewer.set_process_unhandled_input(true))
	_settings.exit_confirmed.connect(_save_and_exit)

	_stamp.visible = false
	_band.visible = false
	_fade.visible = true
	_fade.color.a = 1.0
	_set_panels_hidden()
	if Flow.resume.is_empty() and _case.info.get("radio", DEFAULT_RADIO) == "":
		_radio_label.visible = false
	elif Flow.resume.is_empty():
		_radio_label.visible = true
		await _play_radio()
	else:
		_radio_label.visible = false
		_restore(Flow.resume)
		await get_tree().create_timer(0.3).timeout
	await _build_in()


# --- Entrada al nivel -------------------------------------------------------------

## La radio policial suena en negro, con su onda en el centro. Clic, Enter o Esc la saltan.
func _play_radio() -> void:
	_radio = AudioStreamPlayer.new()
	_radio.stream = load(_case.info.get("radio", DEFAULT_RADIO))
	_radio.bus = RadioWave.BUS   # pasa por SFX; la onda lee su espectro
	add_child(_radio)
	var blink := create_tween().set_loops()
	blink.tween_property(_radio_label, "modulate:a", 0.25, 0.6)
	blink.tween_property(_radio_label, "modulate:a", 1.0, 0.6)
	await get_tree().create_timer(0.6).timeout
	_wave.start()
	_radio.play()
	await _radio.finished
	blink.kill()
	var tw := create_tween().set_parallel()
	tw.tween_property(_wave, "modulate:a", 0.0, 0.3)
	tw.tween_property(_radio_label, "modulate:a", 0.0, 0.3)
	await tw.finished
	_radio_label.visible = false
	_wave.stop()
	_radio.queue_free()
	_radio = null


func _skip_radio() -> void:
	if _radio and _radio.playing:
		_radio.stop()
		_radio.finished.emit()


## Cada panel arranca fuera de pantalla (desplazado hacia su lado).
var _panel_home := {}
const ENTRY := {
	"Office": Vector2(200, 0), "Map": Vector2(0, -140),
	"Header": Vector2(0, -44), "Viewer": Vector2(460, 0), "Timeline": Vector2(0, 70),
}


func _set_panels_hidden() -> void:
	for n: String in ENTRY:
		var c := get_node(n) as Control
		_panel_home[n] = c.position
		c.position += ENTRY[n]
		c.modulate.a = 0.0


func _build_in() -> void:
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 0.0, 0.6)
	tw.tween_callback(_fade.hide)
	await tw.finished
	var delay := 0.0
	for n: String in ["Office", "Map", "Header", "Viewer", "Timeline"]:
		var c := get_node(n) as Control
		var t := create_tween().set_parallel()
		t.tween_property(c, "position", _panel_home[n], 0.5).set_delay(delay) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(c, "modulate:a", 1.0, 0.25).set_delay(delay)
		delay += 0.22
	await get_tree().create_timer(delay + 0.4).timeout
	Music.play_office(2.0, _case.info.get("musica", "oficina"))
	_ready_to_play = true


# --- Sensores y pistas ------------------------------------------------------------

func _on_sensor_selected(id: String, silent := false) -> void:
	if id == _viewing:
		return
	if not silent:
		UI.play(self, SFX_SENSOR, -2.0)
	if _viewing != "":
		_map.set_state(_viewing, _map.State.SEEN)
	_viewing = id
	_seen[id] = true
	_map.set_state(id, _map.State.VIEWING)
	_viewer.show_sensor(id)


func _on_mark(sensor_id: String, index: int, silent := false) -> void:
	var clue := _case.make_clue(sensor_id, index)
	if _marked.has(clue.key):
		return
	_marked[clue.key] = true
	if clue.id != "":
		_found[clue.id] = true
	var at := _clues.size()
	for i in _clues.size():
		if clue.orden < _clues[i].orden:
			at = i
			break
	_clues.insert(at, clue)
	_timeline.add_clue(clue)
	_notebook.set_clues(_clues, _found)
	_viewer.set_clue_count(_clues.size())
	if not silent:
		UI.play(self, SFX_PENCIL, 0.0)
		_viewer.bump_notebook()


func _on_unmark(sensor_id: String, index: int) -> void:
	_on_unmark_key("%s:%d" % [sensor_id, index])


func _on_unmark_key(key: String) -> void:
	if not _marked.has(key):
		return
	_marked.erase(key)
	for i in _clues.size():
		if _clues[i].key == key:
			if _clues[i].id != "":
				_found.erase(_clues[i].id)
			_clues.remove_at(i)
			break
	_timeline.remove_clue(key)
	_notebook.set_clues(_clues, _found)
	_viewer.set_clue_count(_clues.size())
	_viewer.refresh()
	UI.play(self, SFX_UNMARK, 0.0)


func _open_notebook() -> void:
	_popup.close()
	_viewer.set_process_unhandled_input(false)
	_notebook.open()


# --- Guardar y salir --------------------------------------------------------------

func _state() -> Dictionary:
	return {
		"stage": "case",
		"progress": Progress.to_dict(),
		"case": _case_path(),
		"outro": Flow.case_outro,
		"marked": _marked.keys(),
		"answers": _notebook.get_answers(),
		"seen": _seen.keys(),
		"viewing": _viewing,
	}


func _case_path() -> String:
	return Flow.case_path if Flow.case_path != "" else DEFAULT_CASE


func _restore(data: Dictionary) -> void:
	for key: String in data.get("marked", []):
		var p := key.split(":")
		# un registro que ya no existe en el caso se ignora
		if p.size() == 2 and int(p[1]) < _case.sensor(p[0]).get("eventos", []).size():
			_on_mark(p[0], int(p[1]), true)
	_notebook.set_answers(data.get("answers", []))
	for id: String in data.get("seen", []):
		_seen[id] = true
		_map.set_state(id, _map.State.SEEN)
	var v: String = data.get("viewing", "")
	if v != "":
		_on_sensor_selected(v, true)


func _save_and_exit() -> void:
	if _leaving:
		return
	_leaving = true
	SaveSystem.save(_state())
	_settings.close()
	Music.stop(1.0)
	_fade.visible = true
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.8).from(0.0)
	await tw.finished
	get_tree().change_scene_to_file(Flow.MAIN_MENU)


# --- Concluir ---------------------------------------------------------------------

func _on_conclude() -> void:
	if _done or not _notebook.all_answered():
		return
	_done = true
	await _notebook.close()
	Music.stop(1.0)
	UI.play(self, SFX_SOLVED, 0.0)
	_band.visible = true
	_band.modulate.a = 0.0
	create_tween().tween_property(_band, "modulate:a", 1.0, 0.15)
	_stamp.visible = true
	_stamp.pivot_offset = _stamp.size / 2
	_stamp.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_stamp, "modulate:a", 1.0, 0.1)
	tw.parallel().tween_property(_stamp, "scale", Vector2.ONE, 0.25).from(Vector2(2.2, 2.2)) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.8)
	tw.tween_callback(func(): _fade.visible = true)
	tw.tween_property(_fade, "color:a", 1.0, 1.2).from(0.0)
	await tw.finished
	Flow.finish_case(_case.info)


func _input(event: InputEvent) -> void:
	if _radio and _radio.playing and (event.is_action_pressed("ui_accept")
			or event.is_action_pressed("ui_cancel")
			or (event is InputEventMouseButton and event.pressed)):
		_skip_radio()
		get_viewport().set_input_as_handled()
