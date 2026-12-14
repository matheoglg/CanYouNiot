extends Node2D
## Farola inteligente del menú. Cada cierto tiempo falla: parpadea o se apaga
## un momento. El LED del sensor IoT late en cian y se pone naranja al fallar.

signal level_changed(level: int)

enum { OFF, DIM, ON }

## Datos del cono (deben coincidir con tools/art/gen_lamp.py).
const BULB := Vector2(479, 44)
const GROUND_Y := 338.0
const CONE_HALF_TOP := 7.0
const CONE_HALF_BOTTOM := 94.0

const LED_OK := Color("cbe9f4")
const LED_FAIL := Color("d79852")
const LED_IDLE := Color("211d48")

## Segundos entre fallas (mínimo, máximo).
@export var wait_range := Vector2(4.0, 10.0)
## Probabilidad de que la falla sea un apagón largo en vez de un parpadeo.
@export_range(0.0, 1.0) var blackout_chance := 0.3

var level := ON

@onready var _light_on: Sprite2D = $LightOn
@onready var _light_dim: Sprite2D = $LightDim
@onready var _bulb: Sprite2D = $Bulb
@onready var _led: ColorRect = $SensorLed
@onready var _sfx: AudioStreamPlayer = $FlickerSfx


func _ready() -> void:
	_bulb.hframes = 2
	_set_level(ON)
	_heartbeat()
	_loop()


## Media anchura del cono a una altura dada (para la lluvia iluminada).
func cone_half_width(y: float) -> float:
	var t := (y - BULB.y) / (GROUND_Y - BULB.y)
	return lerpf(CONE_HALF_TOP, CONE_HALF_BOTTOM, t)


func is_point_lit(p: Vector2) -> bool:
	if level == OFF or p.y < BULB.y or p.y > GROUND_Y:
		return false
	return absf(p.x - BULB.x) <= cone_half_width(p.y)


func _set_level(new_level: int) -> void:
	level = new_level
	_light_on.visible = level == ON
	_light_dim.visible = level == DIM
	_bulb.frame = 1 if level == OFF else 0
	level_changed.emit(level)


func _wait(sec: float) -> bool:
	await get_tree().create_timer(sec).timeout
	return is_inside_tree()


func _loop() -> void:
	while is_inside_tree():
		if not await _wait(randf_range(wait_range.x, wait_range.y)):
			return
		_led.color = LED_FAIL
		if _sfx.stream:
			_sfx.play()
		var blackout := randf() < blackout_chance
		for i in randi_range(3, 7):
			_set_level([OFF, DIM, ON, OFF].pick_random())
			if not await _wait(randf_range(0.03, 0.13)):
				return
		if blackout:
			_set_level(OFF)
			if not await _wait(randf_range(0.8, 2.0)):
				return
			for i in 3:
				_set_level(DIM if i % 2 == 0 else OFF)
				if not await _wait(0.07):
					return
		_set_level(ON)
		_led.color = LED_OK


func _heartbeat() -> void:
	while is_inside_tree():
		if _led.color != LED_FAIL:
			_led.color = LED_OK
		if not await _wait(0.12):
			return
		if _led.color != LED_FAIL:
			_led.color = LED_IDLE
		if not await _wait(1.1):
			return
