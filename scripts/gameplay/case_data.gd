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
		"nombre": s.nombre,
		"tipo": s.tipo,
		"icono": s.icono,
		"fecha": e.fecha,
		"hora": e.hora,
		"texto": e.texto,
		"pista": e.get("pista", ""),
		"orden": UI.sort_key(e.fecha, e.hora) + "|%s:%02d" % [sensor_id, index],
	}


## Una pregunta queda respondida cuando cada requisito tiene al menos una
## de sus pistas marcadas ("a|b" = cualquiera de las dos sirve).
static func is_answered(question: Dictionary, found: Dictionary) -> bool:
	for req: String in question.pistas:
		var ok := false
		for alt in req.split("|"):
			if found.has(alt):
				ok = true
				break
		if not ok:
			return false
	return true
