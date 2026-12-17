extends Control
## Barra superior: rueda de configuración (abre su menú), silenciar música,
## número y nombre del caso, y el estado bancario de Mía.

signal settings_requested

const MUSIC_BUS := "Music"
const SFX_BLIP := preload("res://assets/audio/sfx/hover_blip.wav")

var _gear: TextureButton
var _sound: TextureButton
var _title: Label
var _status: RichTextLabel


func _ready() -> void:
	_gear = TextureButton.new()
	_gear.texture_normal = UI.tex("gear")
	_gear.texture_hover = UI.tex("gear_hover")
	_gear.position = Vector2(9, 8)
	_gear.pivot_offset = Vector2(8, 8)
	_gear.focus_mode = Control.FOCUS_NONE
	_gear.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_gear.tooltip_text = ""
	_gear.pressed.connect(_on_gear)
	add_child(_gear)

	_sound = TextureButton.new()
	_sound.position = Vector2(38, 8)
	_sound.focus_mode = Control.FOCUS_NONE
	_sound.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_sound.pressed.connect(_on_sound)
	add_child(_sound)
	_update_sound_icon()

	_title = UI.label("", UI.CREAM, Vector2(72, 9))
	add_child(_title)
	_status = UI.rich("", Vector2(226, 9), Vector2(204, 14))
	add_child(_status)


func setup(case_number: int, title: String, bank_status: String) -> void:
	_title.text = "CASO #%d: %s" % [case_number, title]
	_status.text = "[right]MÍA · ESTADO: [color=#%s]%s[/color][/right]" \
			% [UI.RED.to_html(false), bank_status]


func _on_gear() -> void:
	UI.play(self, SFX_BLIP)
	settings_requested.emit()
	var tw := create_tween()
	tw.tween_property(_gear, "rotation", _gear.rotation + PI / 4, 0.25) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_sound() -> void:
	UI.play(self, SFX_BLIP)
	var bus := AudioServer.get_bus_index(MUSIC_BUS)
	if bus >= 0:
		AudioServer.set_bus_mute(bus, not AudioServer.is_bus_mute(bus))
	_update_sound_icon()


func _update_sound_icon() -> void:
	var bus := AudioServer.get_bus_index(MUSIC_BUS)
	var muted := bus >= 0 and AudioServer.is_bus_mute(bus)
	_sound.texture_normal = UI.tex("sound_off" if muted else "sound_on")
	_sound.modulate = Color(1, 1, 1, 0.85) if muted else Color.WHITE
