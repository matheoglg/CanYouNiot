extends Node
## Música de fondo (autoload "Music"). Vive fuera de las escenas para que
## la canción siga sonando al pasar de una escena a otra sin cortarse.
## Soporta entrar y salir con fundido, un volumen propio por canción y
## listas de canciones en orden aleatorio (la investigación).

const MENU_THEME := "res://assets/audio/music/menu_theme.ogg"
## Canciones de la oficina (investigación y tienda).
const OFFICE_PLAYLIST := [
	"res://assets/audio/music/cool_vibes.ogg",
	"res://assets/audio/music/niles_blues.ogg",
	"res://assets/audio/music/octoblues.ogg",
	"res://assets/audio/music/opportunity_walks.ogg",
	"res://assets/audio/music/accordion_and_guitar_whispers.ogg",
	"res://assets/audio/music/jazz_late_night_club.ogg",
]
## Especial de salsa de la radio (caso 3).
const SALSA_PLAYLIST := [
	"res://assets/audio/music/old_school_salsa.ogg",
	"res://assets/audio/music/salsa_romantica_01.ogg",
	"res://assets/audio/music/salsa_romantica_02.ogg",
	"res://assets/audio/music/salsa_intro_04.ogg",
	"res://assets/audio/music/salsa_estilo_new_york_04.ogg",
	"res://assets/audio/music/no_frills_salsa.ogg",
]
## Listas que un caso puede pedir con "musica" en su JSON.
const PLAYLISTS := {"oficina": OFFICE_PLAYLIST, "salsa": SALSA_PLAYLIST}
## Ajuste en dB de las canciones que vienen más fuertes que el resto de la lista.
const PLAYLIST_TRIM := {
	"res://assets/audio/music/accordion_and_guitar_whispers.ogg": -6.5,
	"res://assets/audio/music/jazz_late_night_club.ogg": -12.5,
	"res://assets/audio/music/old_school_salsa.ogg": -7.0,
	"res://assets/audio/music/salsa_romantica_01.ogg": -6.5,
	"res://assets/audio/music/salsa_romantica_02.ogg": -6.0,
	"res://assets/audio/music/salsa_intro_04.ogg": -6.5,
	"res://assets/audio/music/salsa_estilo_new_york_04.ogg": -7.0,
	"res://assets/audio/music/no_frills_salsa.ogg": -1.5,
}
const OFFICE_DB := -2.0
const SILENT_DB := -60.0

var _player := AudioStreamPlayer.new()
var _tween: Tween
var _target_db := 0.0
var _playlist_db := 0.0
var _playlist: Array = []
var _queue: Array = []
var _last := ""


func _ready() -> void:
	_player.bus = &"Music"
	add_child(_player)
	_player.finished.connect(_on_finished)


## Reproduce varias canciones en orden aleatorio, una tras otra, sin fin.
## Al acabarse la lista se baraja de nuevo (sin repetir la última).
func play_playlist(paths: Array, fade_in := 0.0, volume_db := 0.0) -> void:
	_kill_tween()
	_playlist = paths.duplicate()
	_queue = []
	_playlist_db = volume_db
	_play_next(fade_in)


func _on_finished() -> void:
	if not _playlist.is_empty():
		_play_next(0.0)


func _play_next(fade_in: float) -> void:
	if _queue.is_empty():
		_queue = _playlist.duplicate()
		_queue.shuffle()
		if _queue.size() > 1 and _queue[0] == _last:
			_queue.push_back(_queue.pop_front())
	var path: String = _queue.pop_front()
	_last = path
	_target_db = _playlist_db + float(PLAYLIST_TRIM.get(path, 0.0))
	var stream := load(path) as AudioStreamOggVorbis
	if stream == null:
		push_warning("Música no encontrada: %s" % path)
		return
	stream.loop = false
	_player.stream = stream
	_player.volume_db = SILENT_DB if fade_in > 0.0 else _target_db
	_player.play()
	if fade_in > 0.0:
		_tween = create_tween()
		_tween.tween_property(_player, "volume_db", _target_db, fade_in) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func play_office(fade_in := 2.0, list := "oficina") -> void:
	play_playlist(PLAYLISTS.get(list, OFFICE_PLAYLIST), fade_in, OFFICE_DB)


## Reproduce la música del menú. Si ya está sonando, no la reinicia.
func play_menu() -> void:
	play(MENU_THEME)


## Reproduce una canción en loop.
## fade_in: segundos que tarda en llegar a su volumen.
## volume_db: volumen propio de la canción (para emparejar pistas más fuertes).
func play(path: String, fade_in := 0.0, volume_db := 0.0) -> void:
	_playlist = []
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
	_playlist = []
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
