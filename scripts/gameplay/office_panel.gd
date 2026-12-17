extends Control
## Mía trabajando en la oficina del club. Teclea en bucle; al hacer clic en
## la taza toma un sorbo (no se acumulan clics), los tuppers con LED y el
## letrero NIoT se prenden y apagan. Cada cierto rato dice algo.

const LAYOUT := "res://assets/sprites/office/layout.json"
## Tecleo: cada cuántos segundos cambia el cuadro, y cuánto dura cada racha.
const KEY_TIME := Vector2(0.22, 0.38)
const KEY_SPELL := Vector2(5.0, 9.0)
## Mouse: la mano se queda quieta y hace clic de vez en cuando.
const MOUSE_TIME := Vector2(0.5, 1.4)
const MOUSE_SPELL := Vector2(2.5, 4.5)
const SFX_NEON_OFF := preload("res://assets/audio/sfx/neon_off.wav")
const SFX_NEON_ON := preload("res://assets/audio/sfx/neon_on.wav")
const SFX_NEON_FLICKER := preload("res://assets/audio/sfx/neon_flicker.wav")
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

var _keyboard: Array = [0, 1]
var _mouse: Array = [2, 3]
var _coffee: Array = []
var _sipping := false
var _on_mouse := false
var _spell_t := 0.0
var _frame_t := 0.0
var _sfx: AudioStreamPlayer
var _sign_on := true
var _sign_t := 0.0


func _ready() -> void:
	clip_contents = true
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT))
	_place(_mia, layout.mia, 12)
	_keyboard = layout.mia.keyboard
	_mouse = layout.mia.mouse
	_spell_t = randf_range(KEY_SPELL.x, KEY_SPELL.y)
	_sfx = AudioStreamPlayer.new()
	_sfx.bus = &"SFX"
	_sfx.volume_db = -6.0
	add_child(_sfx)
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
		_update_work(delta)
	_update_sign(delta)


## Rachas de tecleo largas y ratos con la mano en el mouse.
func _update_work(delta: float) -> void:
	_spell_t -= delta
	if _spell_t <= 0.0:
		_on_mouse = not _on_mouse
		var spell := MOUSE_SPELL if _on_mouse else KEY_SPELL
		_spell_t = randf_range(spell.x, spell.y)
		_frame_t = 0.0
		_mia.frame = (_mouse if _on_mouse else _keyboard)[0]
		return
	_frame_t -= delta
	if _frame_t > 0.0:
		return
	if _on_mouse:
		# casi siempre quieta; a ratos el otro cuadro (clic o parpadeo)
		_mia.frame = _mouse[1] if _mia.frame == _mouse[0] and randf() < 0.35 else _mouse[0]
		_frame_t = randf_range(MOUSE_TIME.x, MOUSE_TIME.y) * (0.4 if _mia.frame == _mouse[1] else 1.0)
	else:
		_mia.frame = _keyboard[1] if _mia.frame == _keyboard[0] else _keyboard[0]
		_frame_t = randf_range(KEY_TIME.x, KEY_TIME.y)
		# pausas cortas, como pensando lo que escribe
		if randf() < 0.08:
			_frame_t += randf_range(0.6, 1.4)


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
		_play(SFX_NEON_FLICKER, -10.0)


func _toggle_sign() -> void:
	_sign_on = not _sign_on
	_sign.frame = 1 if _sign_on else 0
	_play(SFX_NEON_ON if _sign_on else SFX_NEON_OFF, -4.0)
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
	_on_mouse = false
	_spell_t = randf_range(KEY_SPELL.x, KEY_SPELL.y)
	_frame_t = 0.0
	_mia.frame = _keyboard[0]
	_sipping = false


func _play(stream: AudioStream, db: float) -> void:
	_sfx.stream = stream
	_sfx.volume_db = db
	_sfx.play()
