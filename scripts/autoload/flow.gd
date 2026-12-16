extends Node
## Navegación entre escenas (autoload "Flow").
## Por ahora solo arranca escenas de historia y vuelve a donde corresponda.

const CUTSCENE := "res://scenes/cutscene/cutscene.tscn"
const MAIN_MENU := "res://scenes/main_menu/main_menu.tscn"

## Guion que va a reproducir la próxima escena de historia.
var cutscene_script := ""
## Escena a la que se vuelve cuando termina el guion.
var after_cutscene := MAIN_MENU


func play_cutscene(script_path: String, then_scene := MAIN_MENU) -> void:
	cutscene_script = script_path
	after_cutscene = then_scene
	get_tree().change_scene_to_file(CUTSCENE)
