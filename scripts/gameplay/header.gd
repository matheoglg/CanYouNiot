extends Control
## Barra superior: rueda de opciones, silenciar música (SystemButtons), número y nombre del caso, y el estado bancario de Mía.

signal settings_requested

var _title: Label
var _status: RichTextLabel


func _ready() -> void:
	var buttons := SystemButtons.new()
	buttons.position = Vector2(9, 8)
	buttons.settings_requested.connect(func(): settings_requested.emit())
	add_child(buttons)

	_title = UI.label("", UI.CREAM, Vector2(72, 9))
	add_child(_title)
	_status = UI.rich("", Vector2(226, 9), Vector2(204, 14))
	add_child(_status)


func setup(case_number: int, title: String, bank_status: String) -> void:
	_title.text = "CASO #%d: %s" % [case_number, title]
	_status.text = "[right]MÍA · ESTADO: [color=#%s]%s[/color][/right]" \
			% [UI.RED.to_html(false), bank_status]

