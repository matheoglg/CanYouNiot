extends Node2D
## Dibuja las ventanas de una capa de edificios y las prende/apaga al azar.
## Las posiciones vienen de data/menu/windows.json (tools/art/gen_background.py).

@export_enum("back", "front") var layer := "front"
@export var lit_color := Color("d8b078")
@export var off_color := Color("161029")
## Segundos entre cambios (mínimo, máximo).
@export var toggle_interval := Vector2(0.3, 1.4)
@export_file("*.json") var data_path := "res://data/menu/windows.json"

var _windows: Array[Rect2] = []
var _lit: Array[bool] = []
var _timer := 0.0


func _ready() -> void:
	var file := FileAccess.open(data_path, FileAccess.READ)
	if file == null:
		push_error("No se pudo abrir %s" % data_path)
		return
	var data: Array = JSON.parse_string(file.get_as_text())
	for w: Dictionary in data:
		if w["layer"] != layer:
			continue
		_windows.append(Rect2(w["x"], w["y"], w["w"], w["h"]))
		_lit.append(bool(w["lit"]))
	_timer = randf_range(toggle_interval.x, toggle_interval.y)


func _process(delta: float) -> void:
	if _windows.is_empty():
		return
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = randf_range(toggle_interval.x, toggle_interval.y)
	for i in randi_range(1, 2):
		var idx := randi() % _windows.size()
		_lit[idx] = not _lit[idx]
	queue_redraw()


func _draw() -> void:
	for i in _windows.size():
		draw_rect(_windows[i], lit_color if _lit[i] else off_color)
