extends Node
## Guardado de partida (autoload "SaveSystem").
## Por ahora solo responde si existe una partida previa para el menú.

const SAVE_PATH := "user://save.json"


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)
