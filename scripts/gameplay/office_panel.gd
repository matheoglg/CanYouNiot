extends Control
## Mía trabajando en la oficina del club. Teclea en bucle; al hacer clic en
## la taza toma un sorbo (no se acumulan clics), los tuppers con LED y el
## letrero NIoT se prenden y apagan. Cada cierto rato dice algo.

const LAYOUT := "res://assets/sprites/office/layout.json"
const TYPE_TIME := 0.12
## Tiempo de cada cuadro del sorbo (el 4.º es cuando bebe).
const SIP_TIMES := [0.12, 0.12, 0.14, 0.55, 0.14, 0.12, 0.12, 0.14]
## Rectángulo de la taza dentro del panel (zona clicable).
const CUP_RECT := Rect2(50, 170, 20, 26)

@export var phrases: PackedStringArray = [
	"Otra vez dormiré mal...",
	"Si no tomara tanto café tal vez tendría más dinero... y menos azúcar.",
	"Ojalá el presi no me cobre la electricidad extra.",
	"Mínimo no me muero de calor.",
	"¿Qué haría Doménica en mi lugar?",
	"No he estudiado para estructura de datos...",
	"¿Y si mejor me voy al campo a sembrar arroz?",
	"¿Por qué tenemos tantos tuppers?",
	"Si llueve agarro la bandera de sábana y me duermo.",
	"Esa Raspberry Pi debe valer mucho, ¿y si...? No, mejor no.",
	"Todo porque dañé un ESP32 y un Arduino UNO.",
]

@onready var _mia: Sprite2D = $Mia
@onready var _tupper: Sprite2D = $Tupper
@onready var _sign: Sprite2D = $Sign
@onready var _bubble: Node2D = $SpeechBubble

var _typing: Array = [0, 1, 2, 3]
var _coffee: Array = []
var _sipping := false
var _type_i := 0
var _type_t := 0.0
var _sign_on := true
var _sign_t := 0.0


func _ready() -> void:
	clip_contents = true
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT))
	_place(_mia, layout.mia, 12)
	_typing = layout.mia.typing
	_coffee = layout.mia.coffee
	_place(_tupper, layout.tupper, 2)
	_place(_sign, layout.letrero, 6)
	_sign.frame = 1
	_add_hotspot(Rect2(_sign.position, Vector2(layout.letrero.frame[0], layout.letrero.frame[1])),
			_toggle_sign)
	_add_hotspot(Rect2(_tupper.position, Vector2(layout.tupper.frame[0], layout.tupper.frame[1])),
			_toggle_tupper)
	_add_hotspot(CUP_RECT, _sip)
	_bubble.phrases = phrases
	move_child(_bubble, -1)


func _place(s: Sprite2D, info: Dictionary, frames: int) -> void:
	s.centered = false
	s.position = Vector2(info.pos[0], info.pos[1])
	s.hframes = frames


func _add_hotspot(rect: Rect2, action: Callable) -> void:
	var c := Control.new()
	c.position = rect.position
	c.size = rect.size
	c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	c.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			action.call()
			accept_event())
	add_child(c)


func _process(delta: float) -> void:
	if not _sipping:
		_type_t += delta
		if _type_t >= TYPE_TIME:
			_type_t -= TYPE_TIME
			_type_i = (_type_i + 1) % _typing.size()
			_mia.frame = _typing[_type_i]
	_update_sign(delta)


## Encendido, el letrero falla de vez en cuando como el del título.
func _update_sign(delta: float) -> void:
	if not _sign_on:
		return
	_sign_t -= delta
	if _sign_t > 0.0:
		return
	if _sign.frame != 1:
		_sign.frame = 1
		_sign_t = randf_range(1.5, 4.5)
	else:
		_sign.frame = [2, 3, 4, 5, 5, 0].pick_random()
		_sign_t = randf_range(0.04, 0.12)


func _toggle_sign() -> void:
	_sign_on = not _sign_on
	_sign.frame = 1 if _sign_on else 0
	_sign_t = randf_range(0.6, 2.0)


func _toggle_tupper() -> void:
	_tupper.frame = 1 - _tupper.frame


func _sip() -> void:
	if _sipping:
		return
	_sipping = true
	for i in _coffee.size():
		_mia.frame = _coffee[i]
		await get_tree().create_timer(SIP_TIMES[mini(i, SIP_TIMES.size() - 1)]).timeout
		if not is_inside_tree():
			return
	_type_i = 0
	_type_t = 0.0
	_mia.frame = _typing[0]
	_sipping = false
