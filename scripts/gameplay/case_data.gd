class_name CaseData
extends RefCounted
## Datos de un caso (data/cases/*.json): sensores con sus registros, mapa
## de la casa y preguntas que se responden con pistas.

var info: Dictionary = {}
var sensors: Array = []
var questions: Array = []


static func load_file(path: String) -> CaseData:
	var c := CaseData.new()
	var text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Caso inválido: %s" % path)
		return c
	c.info = parsed
	c.sensors = parsed.get("sensores", [])
	c.questions = parsed.get("preguntas", [])
	return c


func sensor(id: String) -> Dictionary:
	for s: Dictionary in sensors:
		if s.id == id:
			return s
	return {}


## Una pista es un registro marcado: guarda de dónde viene y cómo ordenarla.
func make_clue(sensor_id: String, index: int) -> Dictionary:
	var s := sensor(sensor_id)
	var e: Dictionary = s.eventos[index]
	return {
		"key": "%s:%d" % [sensor_id, index],
		"sensor": sensor_id,
		"index": index,
		"id": e.get("id", ""),
		"nombre": s.nombre,
		"tipo": s.tipo,
		"icono": s.icono,
		"fecha": e.fecha,
		"hora": e.hora,
		"texto": e.texto,
		"corto": UI.short_time(e.fecha, e.hora, info.get("dias", [])),
		"detalle": e.get("detalle", ""),
		"orden": UI.sort_key(e.fecha, e.hora) + "|%s:%02d" % [sensor_id, index],
	}


## Opciones de una pregunta que ya se pueden elegir: solo aparecen cuando
## alguna de sus pistas está marcada (found: id de evento -> true).
static func unlocked_options(question: Dictionary, found: Dictionary) -> Array:
	var out := []
	var opts: Array = question.get("opciones", [])
	for i in opts.size():
		for id: String in opts[i].get("pistas", []):
			if found.has(id):
				out.append(i)
				break
	return out


static func correct_option(question: Dictionary) -> int:
	var opts: Array = question.get("opciones", [])
	for i in opts.size():
		if opts[i].get("correcta", false):
			return i
	return -1
