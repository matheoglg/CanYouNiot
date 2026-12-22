extends Node
## Opciones del jugador (autoload "Settings"): volúmenes y modo de pantalla.
## Se guardan en user://settings.cfg, aparte de la partida.
## Música en 0 y música silenciada son lo mismo: el botón del header y el
## slider siempre muestran el mismo estado.

signal changed

const PATH := "user://settings.cfg"
const BASE := Vector2i(640, 360)
## El ambiente (lluvia, sirena) va con SFX; conserva su mezcla de base.
const AMBIENT_DB := -6.0

var general := 1.0
var music := 1.0
var sfx := 1.0
var fullscreen := true
var _music_before_mute := 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		general = clampf(cfg.get_value("audio", "general", 1.0), 0.0, 1.0)
		music = clampf(cfg.get_value("audio", "music", 1.0), 0.0, 1.0)
		sfx = clampf(cfg.get_value("audio", "sfx", 1.0), 0.0, 1.0)
		_music_before_mute = cfg.get_value("audio", "music_before_mute", 1.0)
		fullscreen = cfg.get_value("video", "fullscreen", true)
	_apply_audio()
	if not fullscreen:
		_apply_window()


func volume(key: String) -> float:
	return get(key)


## key: "general", "music" o "sfx". value: de 0 a 1.
func set_volume(key: String, value: float) -> void:
	value = clampf(value, 0.0, 1.0)
	set(key, value)
	if key == "music" and value > 0.0:
		_music_before_mute = value
	_apply_audio()
	changed.emit()


func is_music_muted() -> bool:
	return music <= 0.0


func toggle_music() -> void:
	set_volume("music", _music_before_mute if is_music_muted() else 0.0)
	save()


func set_fullscreen(on: bool) -> void:
	if on == fullscreen:
		return
	fullscreen = on
	_apply_window()
	save()
	changed.emit()


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "general", general)
	cfg.set_value("audio", "music", music)
	cfg.set_value("audio", "sfx", sfx)
	cfg.set_value("audio", "music_before_mute", _music_before_mute)
	cfg.set_value("video", "fullscreen", fullscreen)
	cfg.save(PATH)


func _apply_audio() -> void:
	_set_bus(&"Master", general, 0.0)
	_set_bus(&"Music", music, 0.0)
	_set_bus(&"SFX", sfx, 0.0)
	_set_bus(&"Ambient", sfx, AMBIENT_DB)


func _set_bus(bus: StringName, value: float, base_db: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i < 0:
		return
	AudioServer.set_bus_mute(i, value <= 0.0)
	AudioServer.set_bus_volume_db(i, base_db + linear_to_db(maxf(value, 0.001)))


## En ventana se usa el múltiplo exacto de 640x360 más grande que quepa
## (1280x720 en una pantalla de 1080p), para que el píxel siga nítido.
func _apply_window() -> void:
	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
	var area := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
	var room := area.size - Vector2i(0, 36)  # barra de título
	var k := maxi(1, mini(room.x / BASE.x, room.y / BASE.y))
	if k == 1 and area.size.x >= BASE.x * 2 and area.size.y >= 700:
		k = 2  # portátiles de 1366x768: 1280x720 entra casi justo
	var win := BASE * k
	DisplayServer.window_set_min_size(BASE)
	DisplayServer.window_set_size(win)
	DisplayServer.window_set_position(area.position + (area.size - win) / 2 + Vector2i(0, 14))


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k and k.pressed and not k.echo and k.keycode == KEY_F11:
		set_fullscreen(not fullscreen)
