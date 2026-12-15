extends Node
## Música de fondo (autoload "Music"). Vive fuera de las escenas para que
## la canción siga sonando al pasar de la intro al menú sin cortarse.

const MENU_THEME := "res://assets/audio/music/menu_theme.ogg"

var _player := AudioStreamPlayer.new()


func _ready() -> void:
	_player.bus = &"Music"
	add_child(_player)


## Reproduce la música del menú. Si ya está sonando, no la reinicia.
func play_menu() -> void:
	play(MENU_THEME)


func play(path: String) -> void:
	if _player.playing and _player.stream and _player.stream.resource_path == path:
		return
	if not ResourceLoader.exists(path):
		return
	var stream := load(path) as AudioStreamOggVorbis
	if stream:
		stream.loop = true
	_player.stream = stream
	_player.play()


func stop() -> void:
	_player.stop()
