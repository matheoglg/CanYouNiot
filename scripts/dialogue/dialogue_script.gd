class_name DialogueScript
extends RefCounted
## Lee un guion de escena (.txt) y lo convierte en una lista de comandos.
##
## Formato (una instrucción por línea, # para comentarios):
##   @personaje Mía = mia            nombre que aparece → id del retrato
##   @tarjeta 6 de abril | 3:00 PM   fecha grande y hora en pantalla negra
##   @narracion Texto...             texto centrado en pantalla negra
##   @pago                           "Caso N Completado" y el pago, en grande
##   @nota Texto... | -M             texto centrado con firma abajo a la derecha
##   @fondo bus 3                    ilustración (assets/sprites/scenes/bus.png), fundido en 3 s
##   @fondo bus 3 0.9 suave          ...con 0.9 s por cuadro y fundido entre cuadros
##   @negro 2                        la ilustración se apaga a negro en 2 s
##   @musica night_in_venice 6 -9    canción, fundido de entrada (s), volumen (dB)
##   @musica_fin 3                   la música sale con fundido
##   @ambiente rain_loop 4 -22       sonido de ambiente en loop
##   @ambiente_fin 2
##   @esperar 1.5                    pausa sin interacción
##   Mía (alegre): Texto del diálogo   (expresión opcional; texto entre paréntesis = pensamiento,
##                                      entre *asteriscos* = acción)


static func load_file(path: String) -> Array[Dictionary]:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("No se pudo abrir el guion %s" % path)
		return []
	return parse(file.get_as_text(), path)


static func parse(source: String, origin := "guion") -> Array[Dictionary]:
	var cmds: Array[Dictionary] = []
	var line_re := RegEx.create_from_string(
			"^(?<name>[^:@#(][^:(]*?)\\s*(?:\\((?<expr>[^)]*)\\))?\\s*:\\s*(?<text>.+)$")
	var number := 0
	for raw in source.split("\n"):
		number += 1
		# m5x7 no tiene "…": se escribe como tres puntos
		var line := raw.strip_edges().replace("…", "...")
		if line.is_empty() or line.begins_with("#"):
			continue
		if line.begins_with("@"):
			var space := line.find(" ")
			var cmd := line.substr(1, space - 1 if space > 0 else -1).strip_edges()
			var arg := line.substr(space + 1).strip_edges() if space > 0 else ""
			cmds.append({"type": cmd, "arg": _plain(arg), "args": arg.split(" ", false), "line": number})
			continue
		var m := line_re.search(line)
		if m == null:
			push_warning("%s:%d: línea no reconocida: %s" % [origin, number, line])
			continue
		cmds.append({
			"type": "linea",
			"name": m.get_string("name").strip_edges(),
			"expr": m.get_string("expr").strip_edges().to_lower(),
			"text": _plain(_strip_quotes(m.get_string("text").strip_edges())),
			"line": number,
		})
	return cmds


static func _strip_quotes(text: String) -> String:
	for pair in [["“", "”"], ["\"", "\""]]:
		if text.begins_with(pair[0]) and text.ends_with(pair[1]) and text.length() > 1:
			return text.substr(1, text.length() - 2).strip_edges()
	return text


## m5x7 no tiene comillas curvas ni rayas largas: se cambian por las rectas.
static func _plain(text: String) -> String:
	for pair in [["“", "\""], ["”", "\""], ["‘", "'"], ["’", "'"], ["—", "-"], ["–", "-"]]:
		text = text.replace(pair[0], pair[1])
	return text
