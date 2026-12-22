class_name SystemButtons
extends Control
## Rueda de opciones y botón de silenciar música. Los usan la investigación
## y la tienda; el icono de música sigue al volumen de Settings.

signal settings_requested

const SFX_BLIP := preload("res://assets/audio/sfx/hover_blip.wav")

var _gear := TextureButton.new()
var _sound := TextureButton.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gear.texture_normal = UI.tex("gear")
	_gear.texture_hover = UI.tex("gear_hover")
	_gear.pivot_offset = Vector2(8, 8)
	_gear.pressed.connect(_on_gear)
	_sound.position = Vector2(29, 0)
	_sound.pressed.connect(_on_sound)
	for b: TextureButton in [_gear, _sound]:
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		add_child(b)
	Settings.changed.connect(_update_icon)
	_update_icon()


func _on_gear() -> void:
	UI.play(self, SFX_BLIP)
	settings_requested.emit()
	var tw := create_tween()
	tw.tween_property(_gear, "rotation", _gear.rotation + PI / 4, 0.25) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_sound() -> void:
	UI.play(self, SFX_BLIP)
	Settings.toggle_music()


func _update_icon() -> void:
	var muted := Settings.is_music_muted()
	_sound.texture_normal = UI.tex("sound_off" if muted else "sound_on")
	_sound.modulate = Color(1, 1, 1, 0.85) if muted else Color.WHITE
