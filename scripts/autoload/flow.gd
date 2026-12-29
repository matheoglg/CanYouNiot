extends Node
## Navegación entre escenas (autoload "Flow").
## Arranca escenas de historia y casos, y vuelve a donde corresponda.

const CUTSCENE := "res://scenes/cutscene/cutscene.tscn"
const MAIN_MENU := "res://scenes/main_menu/main_menu.tscn"
const SHOP := "res://scenes/shop/shop.tscn"
## Cada nivel: historia previa, caso y escena final. Agregar uno aquí basta
## para que siga después de la tienda del anterior.
const LEVELS := [
	{
		"pre": "res://data/scenes/pre_nivel_1.txt",
		"case": "res://data/cases/caso_01.json",
		"outro": "res://data/scenes/post_nivel_1.txt",
	},
	{
		"pre": "res://data/scenes/pre_nivel_2.txt",
		"case": "res://data/cases/caso_02.json",
		"outro": "res://data/scenes/post_nivel_2.txt",
	},
	{
		"pre": "res://data/scenes/pre_nivel_3.txt",
		"case": "res://data/cases/caso_03.json",
		"outro": "res://data/scenes/post_nivel_3.txt",
	},
]
## Agradecimiento de la demo: sale en la tienda del último nivel.
const DEMO_END := "res://data/scenes/fin_demo.txt"
const INVESTIGATION := "res://scenes/gameplay/investigation.tscn"

## Guion que va a reproducir la próxima escena de historia.
var cutscene_script := ""
## Escena a la que se vuelve cuando termina el guion.
var after_cutscene := MAIN_MENU
## Guion que sigue justo después del actual (vacío = ir a after_cutscene).
var next_script := ""
## Instrucción del guion por la que se retoma una escena guardada.
var cutscene_line := 0
## Caso que carga la pantalla de investigación y a dónde ir al resolverlo.
var case_path := ""
## Guion que se reproduce al resolver el caso (vacío = volver al menú).
var case_outro := ""
## Estado guardado de una investigación a medias (lo llena "Continuar").
var resume: Dictionary = {}


func play_cutscene(script_path: String, then_scene := MAIN_MENU, then_script := "") -> void:
	cutscene_script = script_path
	after_cutscene = then_scene
	next_script = then_script
	cutscene_line = 0
	get_tree().change_scene_to_file(CUTSCENE)


## La llama el reproductor al terminar un guion.
func end_cutscene() -> void:
	if next_script != "":
		play_cutscene(next_script, after_cutscene)
	else:
		get_tree().change_scene_to_file(after_cutscene)


## Partida nueva.
func new_game() -> void:
	Progress.reset()
	play_level(0)


## Historia previa y caso del nivel (0 = el primero).
func play_level(index: int) -> void:
	var level: Dictionary = LEVELS[index]
	case_path = level.case
	case_outro = level.outro
	resume = {}
	play_cutscene(level.pre, INVESTIGATION)


## "Continuar": vuelve a la escena, la investigación o la tienda, tal como quedó.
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
	if data.get("stage", "case") == "scene":
		resume = {}
		play_cutscene(data.get("script", ""), data.get("after", MAIN_MENU), data.get("next", ""))
		cutscene_line = int(data.get("line", 0))
		return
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


## Guarda una escena de historia a medias (line: instrucción del guion).
func save_scene(line: int) -> void:
	SaveSystem.save({
		"stage": "scene",
		"progress": Progress.to_dict(),
		"script": cutscene_script,
		"line": line,
		"after": after_cutscene,
		"next": next_script,
		"case": case_path,
		"outro": case_outro,
	})


## Flecha de la tienda: sigue el nivel después del último resuelto. Si ya no
## hay más, agradecimiento de la demo y menú.
func leave_shop() -> void:
	save_shop()
	if Progress.last_case < LEVELS.size():
		play_level(Progress.last_case)
	else:
		play_cutscene(DEMO_END, MAIN_MENU)
