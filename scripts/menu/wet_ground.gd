extends Node2D
## Marcas de humedad que deja la lluvia en el suelo. Cada marca se va
## secando: se encoge de charquito a gota y desaparece.

## Probabilidad de que una gota deje marca al tocar el suelo.
@export_range(0.0, 1.0) var mark_chance := 0.18
## Vida de cada marca en segundos (mínimo, máximo).
@export var life_range := Vector2(3.0, 6.5)
@export var max_marks := 140
@export var rain_path: NodePath
@export var lamp_path: NodePath

@export var color_wet := Color("6b3883")
@export var color_shine := Color("cd95de")
@export var color_wet_lit := Color("d79852")
@export var color_shine_lit := Color("fbe9bb")


class Mark:
	var pos: Vector2
	var life: float
	var max_life: float


var _marks: Array[Mark] = []
var _lamp: Node


func _ready() -> void:
	_lamp = get_node_or_null(lamp_path)
	var rain := get_node_or_null(rain_path)
	if rain:
		rain.landed.connect(_on_landed)


func _on_landed(pos: Vector2) -> void:
	if randf() > mark_chance or _marks.size() >= max_marks:
		return
	var m := Mark.new()
	m.pos = pos
	m.max_life = randf_range(life_range.x, life_range.y)
	m.life = m.max_life
	_marks.append(m)


func _process(delta: float) -> void:
	for i in range(_marks.size() - 1, -1, -1):
		_marks[i].life -= delta
		if _marks[i].life <= 0.0:
			_marks.remove_at(i)
	queue_redraw()


func _draw() -> void:
	for m in _marks:
		var lit: bool = _lamp != null and _lamp.level == 2 and _lamp.is_point_lit(m.pos)
		var body := color_wet_lit if lit else color_wet
		var shine := color_shine_lit if lit else color_shine
		var k := m.life / m.max_life
		if k > 0.6:  # charquito recién formado
			draw_rect(Rect2(m.pos + Vector2(-2, 0), Vector2(5, 1)), body)
			draw_rect(Rect2(m.pos + Vector2(-1, -1), Vector2(3, 1)), body)
			if lit or int(m.pos.x) % 2 == 0:  # solo algunas reflejan el neón
				draw_rect(Rect2(m.pos + Vector2(0, -1), Vector2.ONE), shine)
		elif k > 0.3:  # se va secando
			draw_rect(Rect2(m.pos + Vector2(-1, 0), Vector2(3, 1)), body)
		else:  # última gota
			draw_rect(Rect2(m.pos, Vector2.ONE), body)
