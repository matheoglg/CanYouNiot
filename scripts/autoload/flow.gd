extends Node
## Navegación entre escenas (autoload "Flow").
## Arranca escenas de historia y casos, y vuelve a donde corresponda.

const CUTSCENE := "res://scenes/cutscene/cutscene.tscn"
const MAIN_MENU := "res://scenes/main_menu/main_menu.tscn"
const INVESTIGATION := "res://scenes/gameplay/investigation.tscn"

## Guion que va a reproducir la próxima escena de historia.
var cutscene_script := ""
## Escena a la que se vuelve cuando termina el guion.
var after_cutscene := MAIN_MENU
## Caso que carga la pantalla de investigación y a dónde ir al resolverlo.
var case_path := ""
var after_case := MAIN_MENU


func play_cutscene(script_path: String, then_scene := MAIN_MENU) -> void:
	cutscene_script = script_path
	after_cutscene = then_scene
	get_tree().change_scene_to_file(CUTSCENE)


## Escena de historia y, al terminarla, el caso indicado.
func play_level(script_path: String, case_file: String, then_scene := MAIN_MENU) -> void:
	case_path = case_file
	after_case = then_scene
	play_cutscene(script_path, INVESTIGATION)
