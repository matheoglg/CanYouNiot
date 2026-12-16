extends Node
## Música de fondo (autoload "Music"). Vive fuera de las escenas para que
## la canción siga sonando al pasar de una escena a otra sin cortarse.
## Soporta entrar y salir con fundido, y un volumen propio por canción.

const MENU_THEME := "res://assets/audio/music/menu_theme.ogg"
const SILENT_DB := -60.0

var _player := AudioStreamPlayer.new()
var _tween: Tween
var _target_db := 0.0


func _ready() -> void:
	_player.bus = &"Music"
	add_child(_player)


## Reproduce la música del menú. Si ya está sonando, no la reinicia.
func play_menu() -> void:
	play(MENU_THEME)


## Reproduce una canción en loop.
## fade_in: segundos que tarda en llegar a su volumen.
## volume_db: volumen propio de la canción (para emparejar pistas más fuertes).
func play(path: String, fade_in := 0.0, volume_db := 0.0) -> void:
	if _player.playing and _player.stream and _player.stream.resource_path == path:
		return
	if not ResourceLoader.exists(path):
		push_warning("Música no encontrada: %s" % path)
		return
	var stream := load(path) as AudioStreamOggVorbis
	if stream:
		stream.loop = true
	_kill_tween()
	_target_db = volume_db
	_player.stream = stream
	_player.volume_db = SILENT_DB if fade_in > 0.0 else volume_db
	_player.play()
	if fade_in > 0.0:
		_tween = create_tween()
		_tween.tween_property(_player, "volume_db", volume_db, fade_in) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## Detiene la música, con fundido de salida opcional.
func stop(fade_out := 0.0) -> void:
	_kill_tween()
	if fade_out <= 0.0 or not _player.playing:
		_player.stop()
		return
	_tween = create_tween()
	_tween.tween_property(_player, "volume_db", SILENT_DB, fade_out) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween.tween_callback(_player.stop)


func is_playing() -> bool:
	return _player.playing


func _kill_tween() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
