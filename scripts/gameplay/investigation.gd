extends Control
## Pantalla de investigación: arma el caso y conecta mapa, visor, timeline,
## libreta y oficina. Al concluir el caso vuelve a donde diga Flow.

const DEFAULT_CASE := "res://data/cases/caso_01.json"

@onready var _header: Control = $Header
@onready var _map: Control = $Map
@onready var _viewer: Control = $Viewer
@onready var _timeline: Control = $Timeline
@onready var _notebook: CanvasLayer = $Notebook
@onready var _fade: ColorRect = $FadeLayer/Fade
@onready var _stamp: Label = $FadeLayer/Stamp
@onready var _band: ColorRect = $FadeLayer/Band

var _case: CaseData
var _clues: Array = []            # pistas marcadas, en orden cronológico
var _marked: Dictionary = {}      # "sensor:índice" -> true
var _found: Dictionary = {}       # id de pista del caso -> true
var _viewing := ""
var _done := false


func _ready() -> void:
	var path: String = Flow.case_path if Flow.case_path != "" else DEFAULT_CASE
	_case = CaseData.load_file(path)
	_header.setup(_case.info.get("numero", 1), _case.info.get("titulo", ""),
			_case.info.get("estado_mia", ""))
	_map.setup(_case)
	_map.sensor_selected.connect(_on_sensor_selected)
	_viewer.setup(_case, func(s: String, i: int) -> bool: return _marked.has("%s:%d" % [s, i]))
	_viewer.mark_requested.connect(_on_mark)
	_viewer.notebook_requested.connect(_open_notebook)
	_viewer.set_clue_count(0)
	_notebook.setup(_case)
	_notebook.set_clues(_clues, _found)
	_notebook.conclude_requested.connect(_on_conclude)
	_notebook.closed.connect(func(): _viewer.set_process_unhandled_input(true))

	_stamp.visible = false
	_fade.visible = true
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 0.0, 1.0).from(1.0).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(_fade.hide)


func _on_sensor_selected(id: String) -> void:
	if id == _viewing:
		return
	if _viewing != "":
		_map.set_state(_viewing, _map.State.SEEN)
	_viewing = id
	_map.set_state(id, _map.State.VIEWING)
	_viewer.show_sensor(id)


func _on_mark(sensor_id: String, index: int) -> void:
	var clue := _case.make_clue(sensor_id, index)
	if _marked.has(clue.key):
		return
	_marked[clue.key] = true
	if clue.pista != "":
		_found[clue.pista] = true
	var at := _clues.size()
	for i in _clues.size():
		if clue.orden < _clues[i].orden:
			at = i
			break
	_clues.insert(at, clue)
	_timeline.add_clue(clue)
	_notebook.set_clues(_clues, _found)
	_viewer.set_clue_count(_clues.size())
	_viewer.bump_notebook()


func _open_notebook() -> void:
	_viewer.set_process_unhandled_input(false)
	_notebook.open()


func _on_conclude() -> void:
	if _done or not _notebook.all_answered():
		return
	_done = true
	await _notebook.close()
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
	tw.tween_interval(1.6)
	tw.tween_callback(func(): _fade.visible = true)
	tw.tween_property(_fade, "color:a", 1.0, 1.2).from(0.0)
	await tw.finished
	Music.stop(0.5)
	get_tree().change_scene_to_file(Flow.after_case)
