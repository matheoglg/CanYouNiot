extends Node2D
## Globo de diálogo de la detective. El origen del nodo es la punta de la
## colita: el globo crece y se encoge hacia ese punto (hacia la detective).
## Ciclo: aparece → escribe letra por letra → se queda → se encoge → pausa.

@export var phrases: PackedStringArray = [
	"Aún no es quincena...",
	"Otra vez olvidé mi paraguas en la oficina...",
	"Si preguntan en el club, diles que es trabajo de campo.",
	"¿Puedes darle a jugar? Necesito pagar mi departamento.",
	"No debí salir con delineado.",
]
## Espera antes del primer globo.
@export var first_delay := 3.0
## Segundos por letra al escribir.
@export var char_time := 0.03
## Segundos que se queda el texto completo.
@export var hold_time := 7.0
## Pausa entre globos (mínimo, máximo).
@export var pause_range := Vector2(9.0, 10.0)
@export var max_text_width := 150
@export var padding := Vector2i(5, 3)
## Qué parte de la caja queda a la izquierda de la colita: 1 = toda (menú),
## 0.5 = centrada sobre ella (oficina, para no salirse del panel).
@export_range(0.0, 1.0) var box_anchor := 1.0

## Con auto apagado no dice frases solo: habla cuando se llama a say().
@export var auto := true
## Límites horizontales de la caja respecto a la colita (0,0 = sin límite).
@export var x_limits := Vector2.ZERO

@onready var _box: NinePatchRect = $Box
@onready var _label: Label = $Box/Text
@onready var _tail: Sprite2D = $Tail

var _bag: Array[String] = []
var _last := ""
var _say_id := 0


func _ready() -> void:
	visible = false
	_label.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_loop()


func _loop() -> void:
	if not await _wait(first_delay):
		return
	while is_inside_tree() and auto:
		_show(_next_phrase())
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector2.ONE, 0.12).from(Vector2(0.2, 0.2)) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await tw.finished
		# escribir letra por letra
		var total := _label.get_total_character_count()
		for i in range(1, total + 1):
			_label.visible_characters = i
			if not await _wait(char_time):
				return
		if not await _wait(hold_time):
			return
		# se encoge hacia la detective
		tw = create_tween()
		tw.tween_property(self, "scale", Vector2(0.1, 0.1), 0.18) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		await tw.finished
		visible = false
		if not await _wait(randf_range(pause_range.x, pause_range.y)):
			return


## Dice un texto y lo deja hasta el próximo say() o hush().
func say(text: String) -> void:
	_say_id += 1
	var id := _say_id
	_show(text)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2.ONE, 0.12).from(Vector2(0.2, 0.2)) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in range(1, _label.get_total_character_count() + 1):
		_label.visible_characters = i
		if not await _wait(char_time) or id != _say_id:
			return


## Se encoge hacia quien habla y desaparece.
func hush() -> void:
	_say_id += 1
	var id := _say_id
	if not visible:
		return
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(0.1, 0.1), 0.12)
	await tw.finished
	if id == _say_id:
		visible = false


## Saca frases al azar sin repetir hasta usarlas todas (ni dos seguidas).
func _next_phrase() -> String:
	if _bag.is_empty():
		_bag.assign(phrases)
		_bag.shuffle()
		if _bag.size() > 1 and _bag[-1] == _last:
			_bag.reverse()
	_last = _bag.pop_back()
	return _last


func _show(text: String) -> void:
	var font := _label.get_theme_font("font")
	var font_size := _label.get_theme_font_size("font_size")
	# ancho real de la línea más larga (para que la caja se ajuste al texto)
	var text_w := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT,
			max_text_width, font_size).x
	_label.text = text
	_label.visible_characters = 0
	_label.position = padding
	_label.size = Vector2(max_text_width, 0)
	var lines := _label.get_line_count()
	var text_h := lines * _label.get_line_height() \
			+ (lines - 1) * _label.get_theme_constant("line_spacing")
	_label.size.y = text_h
	var box_size := Vector2i(ceili(text_w), text_h) + padding * 2
	_box.size = box_size
	# la caja queda arriba de la colita (a la izquierda o centrada)
	_box.position = Vector2(roundf(-1 - box_size.x * box_anchor), -5 - box_size.y)
	if x_limits != Vector2.ZERO:
		_box.position.x = clampf(_box.position.x, x_limits.x, x_limits.y - box_size.x)
	_tail.position = Vector2(-9, -6)
	scale = Vector2(0.2, 0.2)
	visible = true


func _wait(sec: float) -> bool:
	await get_tree().create_timer(sec).timeout
	return is_inside_tree()
