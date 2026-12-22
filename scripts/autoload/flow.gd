extends Node
## Navegación entre escenas (autoload "Flow").
## Arranca escenas de historia y casos, y vuelve a donde corresponda.

const CUTSCENE := "res://scenes/cutscene/cutscene.tscn"
const MAIN_MENU := "res://scenes/main_menu/main_menu.tscn"
const SHOP := "res://scenes/shop/shop.tscn"
## Agradecimiento de la demo: sale al avanzar desde la tienda, antes del menú.
const DEMO_END := "res://data/scenes/fin_demo.txt"
const INVESTIGATION := "res://scenes/gameplay/investigation.tscn"

## Guion que va a reproducir la próxima escena de historia.
var cutscene_script := ""
## Escena a la que se vuelve cuando termina el guion.
var after_cutscene := MAIN_MENU
## Caso que carga la pantalla de investigación y a dónde ir al resolverlo.
var case_path := ""
## Guion que se reproduce al resolver el caso (vacío = volver al menú).
var case_outro := ""
## Estado guardado de una investigación a medias (lo llena "Continuar").
var resume: Dictionary = {}


func play_cutscene(script_path: String, then_scene := MAIN_MENU) -> void:
	cutscene_script = script_path
	after_cutscene = then_scene
	get_tree().change_scene_to_file(CUTSCENE)


## Escena de historia y, al terminarla, el caso indicado. outro_script se
## reproduce cuando el caso se resuelve; luego se vuelve al menú.
func play_level(script_path: String, case_file: String, outro_script := "") -> void:
	case_path = case_file
	case_outro = outro_script
	resume = {}
	Progress.reset()
	play_cutscene(script_path, INVESTIGATION)


## "Continuar": vuelve a la investigación o a la tienda, tal como quedó.
func continue_game() -> void:
	var data := SaveSystem.load_save()
	if data.is_empty():
		get_tree().change_scene_to_file(MAIN_MENU)
		return
	Progress.from_dict(data.get("progress", {}))
	if data.get("stage", "case") == "shop":
		get_tree().change_scene_to_file(SHOP)
		return
	case_path = data.get("case", "")
	case_outro = data.get("outro", "")
	resume = data
	get_tree().change_scene_to_file(INVESTIGATION)


## Caso resuelto: se cobra el pago, sigue la escena final (que muestra
## "Caso N Completado") y de ahí se pasa a la tienda.
func finish_case(info: Dictionary) -> void:
	resume = {}
	Progress.complete_case(info)
	save_shop()
	if case_outro != "":
		play_cutscene(case_outro, SHOP)
	else:
		get_tree().change_scene_to_file(SHOP)


func save_shop() -> void:
	SaveSystem.save({"stage": "shop", "progress": Progress.to_dict()})


## Flecha de la tienda. Todavía no hay caso 2: agradecimiento y menú.
func leave_shop() -> void:
	save_shop()
	play_cutscene(DEMO_END, MAIN_MENU)
