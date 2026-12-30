extends Control
## Mía trabajando en la oficina del club. Teclea en bucle; al hacer clic en
## la taza toma un sorbo (no se acumulan clics), los tuppers con LED y el
## letrero NIoT se prenden y apagan. Cada cierto rato dice algo.
## Los objetos comprados en la tienda (Progress.owned) se ven en su sitio.
##
## Un caso puede cambiar la oficina por otro lugar con "oficina" en su JSON
## (ver PLACES): cambia el fondo, a Mía y las frases, y no se ven ni el letrero
## ni los tuppers ni los objetos de la tienda.

const LAYOUT := "res://assets/sprites/office/layout.json"
## Otros lugares: carpeta con base.png, mia.png, vapor.png y layout.json.
const PLACES := {
	"contenedor": {
		"dir": "res://assets/sprites/container/",
		"phrases": [
			"Otra vez dormiré mal...",
			"Mínimo no me muero de calor.",
			"No he estudiado para estructura de datos...",
			"¿Y si mejor me voy al campo a sembrar arroz?",
		],
	},
}
const STEAM_TIME := 0.16
const OBJECTS := "res://assets/sprites/office/objects/"
## Tecleo: cada cuántos segundos cambia el cuadro, y cuánto dura cada racha.
const KEY_TIME := Vector2(0.22, 0.38)
const KEY_SPELL := Vector2(5.0, 9.0)
## Mouse: la mano se queda quieta y hace clic de vez en cuando.
const MOUSE_TIME := Vector2(0.5, 1.4)
const MOUSE_SPELL := Vector2(2.5, 4.5)
const SFX_NEON_OFF := preload("res://assets/audio/sfx/neon_off.wav")
const SFX_NEON_ON := preload("res://assets/audio/sfx/neon_on.wav")
const SFX_NEON_FLICKER := preload("res://assets/audio/sfx/neon_flicker.wav")
## Tiempo de cada cuadro del sorbo en los otros lugares (el 4.º es cuando
## bebe). El de la oficina viene en su layout.json.
const SIP_TIMES := [0.12, 0.12, 0.14, 0.55, 0.14, 0.12, 0.12, 0.14]
## Rectángulo de la taza dentro del panel (zona clicable).
const CUP_RECT := Rect2(50, 170, 20, 26)

## Apagado, Mía no dice sus frases al azar (la tienda usa las suyas).
@export var talkative := true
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
var _sip_times: Array = SIP_TIMES
var _sipping := false
var _on_mouse := false
var _spell_t := 0.0
var _frame_t := 0.0
var _sfx: AudioStreamPlayer
var _sign_on := true
var _sign_t := 0.0
var _ready_done := false
var _objects := {}             # id -> Sprite2D
var _hotspots: Array[Control] = []
var _key := 0                  # paso del tecleo
var _steam: Sprite2D
var _steam_t := 0.0
var _at_office := true


func _ready() -> void:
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
	_sip_times = layout.mia.coffee_time
	_place(_tupper, layout.tupper, 2)
	_place(_sign, layout.letrero, 6)
	_sign.frame = 1
	_add_hotspot(Rect2(_sign.position, Vector2(layout.letrero.frame[0], layout.letrero.frame[1])),
			_toggle_sign)
	_add_hotspot(Rect2(_tupper.position, Vector2(layout.tupper.frame[0], layout.tupper.frame[1])),
			_toggle_tupper)
	_add_hotspot(CUP_RECT, _sip)
	_bubble.phrases = phrases
	if not talkative:
		_bubble.auto = false
		_bubble.max_text_width = 160
		_bubble.x_limits = Vector2(2 - _bubble.position.x, 179 - _bubble.position.x)
	_show_owned()
	Progress.changed.connect(_show_owned)
	move_child(_bubble, -1)


## Cambia la oficina por otro lugar de PLACES ("" = la deja como está).
func set_place(place: String) -> void:
	if not PLACES.has(place):
		return
	_at_office = false
	var dir: String = PLACES[place].dir
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "layout.json"))
	($Base as TextureRect).texture = load(dir + "base.png")
	_sign_on = false
	_sign.visible = false
	_tupper.visible = false
	for id: String in _objects:
		_objects[id].visible = false
	for c in _hotspots:
		c.queue_free()
	_hotspots.clear()
	_mia.texture = load(dir + "mia.png")
	_mia.frame = 0
	_place(_mia, layout.mia, int(layout.mia.frames))
	_keyboard = layout.mia.keyboard
	_mouse = layout.mia.mouse
	_coffee = layout.mia.coffee
	_sip_times = SIP_TIMES
	_key = 0
	_steam = Sprite2D.new()
	_steam.texture = load(dir + "vapor.png")
	_place(_steam, layout.vapor, int(layout.vapor.frames))
	add_child(_steam)
	move_child(_steam, _mia.get_index() + 1)
	var cup: Array = layout.taza
	_add_hotspot(Rect2(cup[0], cup[1], cup[2], cup[3]), _sip)
	_bubble.phrases = PackedStringArray(PLACES[place].phrases)
	move_child(_bubble, -1)


func say(text: String) -> void:
	_bubble.say(text)


func hush() -> void:
	_bubble.hush()


## Pone en la oficina lo que ya se compró; lo recién llegado aparece cayendo.
func _show_owned() -> void:
	var places: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OBJECTS + "objects.json"))
	for id: String in Progress.owned:
		if _objects.has(id) or not places.has(id):
			continue
		var s := Sprite2D.new()
		s.texture = load(OBJECTS + id + ".png")
		s.centered = false
		var home := Vector2(places[id][0], places[id][1])
		s.position = home
		s.visible = _at_office
		add_child(s)
		move_child(s, _bubble.get_index())
		_objects[id] = s
		if _ready_done:
			var tw := s.create_tween().set_parallel()
			tw.tween_property(s, "position", home, 0.35).from(home - Vector2(0, 14)) \
					.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			tw.tween_property(s, "modulate:a", 1.0, 0.15).from(0.0)
	_ready_done = true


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
	_hotspots.append(c)


func _process(delta: float) -> void:
	if not _sipping:
		_update_work(delta)
	_update_sign(delta)
	if _steam:
		_steam_t += delta
		if _steam_t >= STEAM_TIME:
			_steam_t = 0.0
			_steam.frame = (_steam.frame + 1) % _steam.hframes


## Rachas de tecleo largas y ratos con la mano en el mouse.
func _update_work(delta: float) -> void:
	_spell_t -= delta
	if _spell_t <= 0.0 and not _mouse.is_empty():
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
		_key = (_key + 1) % _keyboard.size()
		_mia.frame = _keyboard[_key]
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
		if _steam:   # el vapor se queda en la mesa: se oculta mientras no está la taza
			_steam.visible = i < 2 or i == _coffee.size() - 1
		await get_tree().create_timer(_sip_times[mini(i, _sip_times.size() - 1)]).timeout
		if not is_inside_tree():
			return
	_on_mouse = false
	_spell_t = randf_range(KEY_SPELL.x, KEY_SPELL.y)
	_frame_t = 0.0
	_key = 0
	_mia.frame = _keyboard[0]
	if _steam:
		_steam.visible = true
	_sipping = false


func _play(stream: AudioStream, db: float) -> void:
	_sfx.stream = stream
	_sfx.volume_db = db
	_sfx.play()
