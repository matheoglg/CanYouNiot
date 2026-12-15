extends Node2D
## Intro con el logo de NIoT: el logo aparece con un pop y rebota, a los 3 s
## entra la música y a los 5 s pasa al menú (que aparece aclarándose).
## Cualquier tecla o clic se salta la intro.

const MENU_SCENE := "res://scenes/main_menu/main_menu.tscn"

## Segundos desde el inicio (pantalla negra) hasta cada momento.
@export var pop_at := 0.4
@export var music_at := 3.0
@export var fade_out_at := 4.6
@export var menu_at := 5.0
## Escala del logo (el PNG está a tamaño original).
@export var logo_scale := 3.0

@onready var _logo: Sprite2D = $Logo
@onready var _glow: Sprite2D = $Glow
@onready var _pop_sfx: AudioStreamPlayer = $PopSfx

var _leaving := false


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_logo.scale = Vector2.ZERO
	_glow.modulate.a = 0.0
	_run()


func _run() -> void:
	if not await _wait(pop_at):
		return
	_pop()
	if not await _wait(music_at - pop_at):
		return
	Music.play_menu()
	if not await _wait(fade_out_at - music_at):
		return
	_go_to_menu(menu_at - fade_out_at)


func _pop() -> void:
	_pop_sfx.play()
	var s := logo_scale
	var tw := create_tween()
	tw.tween_property(_logo, "scale", Vector2.ONE * s * 1.25, 0.12) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_logo, "scale", Vector2(s * 1.08, s * 0.88), 0.08)  # aplasta
	tw.tween_property(_logo, "scale", Vector2(s * 0.95, s * 1.06), 0.08)  # rebota
	tw.tween_property(_logo, "scale", Vector2.ONE * s, 0.1)
	var glow := create_tween()
	glow.tween_property(_glow, "modulate:a", 1.0, 0.35)


func _unhandled_input(event: InputEvent) -> void:
	var pressed := (event is InputEventKey or event is InputEventMouseButton \
			or event is InputEventJoypadButton) and event.is_pressed()
	if pressed and _logo.scale.x > 0.0:
		Music.play_menu()
		_go_to_menu(0.2)


func _go_to_menu(fade_time: float) -> void:
	if _leaving:
		return
	_leaving = true
	var tw := create_tween().set_parallel()
	tw.tween_property(_logo, "modulate:a", 0.0, fade_time)
	tw.tween_property(_glow, "modulate:a", 0.0, fade_time)
	await tw.finished
	get_tree().change_scene_to_file(MENU_SCENE)


func _wait(sec: float) -> bool:
	await get_tree().create_timer(sec).timeout
	return is_inside_tree() and not _leaving
