extends Node2D
## Lluvia en pixel art. Las gotas dentro del cono de la farola se iluminan.

## Se emite cuando una gota toca el suelo (lo usa WetGround para las marcas).
signal landed(pos: Vector2)

class Drop:
	var pos: Vector2
	var speed: float
	var length: int
	var ground: float
	var near: bool


class Splash:
	var pos: Vector2
	var t: float


@export var drop_count := 220
@export var speed_range := Vector2(230.0, 320.0)
## Inclinación: píxeles en x por cada píxel en y (negativo = hacia la izquierda).
@export var slant := -0.22
@export var length_range := Vector2i(4, 8)
## Altura mínima donde una gota puede tocar el suelo.
@export var ground_top := 176.0
@export var lamp_path: NodePath

@export var color_far := Color("352d48")
@export var color_near := Color("4694ab")
@export var color_lit := Color("fbe9bb")
@export var color_dim := Color("d79852")

var _drops: Array[Drop] = []
var _splashes: Array[Splash] = []
var _lamp: Node


func _ready() -> void:
	_lamp = get_node_or_null(lamp_path)
	for i in drop_count:
		var d := Drop.new()
		_reset(d)
		d.pos.y = randf_range(-20.0, d.ground)
		_drops.append(d)


func _reset(d: Drop) -> void:
	d.ground = randf_range(ground_top, 358.0)
	d.pos = Vector2(randf_range(-10.0, 720.0), randf_range(-40.0, -4.0))
	d.speed = randf_range(speed_range.x, speed_range.y)
	d.length = randi_range(length_range.x, length_range.y)
	# las gotas que caen más abajo se sienten más cerca: más claras
	d.near = d.ground > 300.0 and randf() < 0.6


func _process(delta: float) -> void:
	var dir := Vector2(slant, 1.0)
	for d in _drops:
		d.pos += dir * d.speed * delta
		if d.pos.y >= d.ground:
			landed.emit(Vector2(roundf(d.pos.x), roundf(d.ground)))
			if randf() < 0.5:
				var s := Splash.new()
				s.pos = Vector2(roundf(d.pos.x), roundf(d.ground))
				s.t = 0.12
				_splashes.append(s)
			_reset(d)
	for i in range(_splashes.size() - 1, -1, -1):
		_splashes[i].t -= delta
		if _splashes[i].t <= 0.0:
			_splashes.remove_at(i)
	queue_redraw()


func _color_for(p: Vector2, near: bool) -> Color:
	if _lamp and _lamp.is_point_lit(p):
		return color_lit if _lamp.level == 2 else color_dim
	return color_near if near else color_far


func _draw() -> void:
	var dir := Vector2(slant, 1.0)
	for d in _drops:
		var head := d.pos.round()
		var tail := (d.pos - dir * d.length).round()
		draw_line(tail, head, _color_for(head, d.near), -1.0)
	for s in _splashes:
		var c := _color_for(s.pos, true)
		draw_rect(Rect2(s.pos + Vector2(-2, -1), Vector2.ONE), c)
		draw_rect(Rect2(s.pos + Vector2(1, -1), Vector2.ONE), c)
		if s.t > 0.06:
			draw_rect(Rect2(s.pos + Vector2(0, -2), Vector2.ONE), c)
