extends Node2D
## Menú principal: opciones, estado de "Continuar", aviso de "Próximamente"
## y música (autoload Music). "Jugar" inicia la escena de historia del nivel 1.

const FIRST_SCENE := "res://data/scenes/pre_nivel_1.txt"
const FIRST_CASE := "res://data/cases/caso_01.json"
const HAT_LAYER := 5
const FIRST_OUTRO := "res://data/scenes/post_nivel_1.txt"

@onready var _buttons: VBoxContainer = $Options
@onready var _play: TextureButton = $Options/Play
@onready var _continue: TextureButton = $Options/Continue
@onready var _options: TextureButton = $Options/Settings
@onready var _credits: TextureButton = $Options/Credits
@onready var _quit: TextureButton = $Options/Quit
@onready var _toast: Sprite2D = $Toast
@onready var _hat: Node = get_node_or_null("HatLayer/HatCursor")
@onready var _hat_layer: CanvasLayer = get_node_or_null("HatLayer")
@onready var _hover_sfx: AudioStreamPlayer = $HoverSfx
@onready var _fade: ColorRect = get_node_or_null("FadeLayer/Fade")

var _focus_from_mouse := false
var _toast_tween: Tween
var _leaving := false
var _options_menu := OptionsMenu.new()


func _ready() -> void:
	_continue.disabled = not SaveSystem.has_save()
	if _continue.disabled:
		_continue.focus_mode = Control.FOCUS_NONE  # que el teclado la salte
	_quit.visible = not OS.has_feature("web")  # en web no se puede cerrar

	for b: TextureButton in _buttons.get_children():
		b.mouse_entered.connect(_on_mouse_entered.bind(b))
		b.focus_entered.connect(_on_focus_entered.bind(b))
	_play.pressed.connect(_on_play)
	_continue.pressed.connect(_on_continue)
	_options.pressed.connect(_on_options)
	_credits.pressed.connect(_coming_soon.bind(_credits))
	_quit.pressed.connect(_on_quit)

	_options_menu.show_exit = false  # ya estamos en el menú principal
	add_child(_options_menu)
	_options_menu.closed.connect(_set_hat_layer.bind(HAT_LAYER))

	_toast.visible = false
	Music.play_menu()
	_play.grab_focus()
	_fade_in()


## El menú aparece aclarándose desde negro.
func _fade_in() -> void:
	if _fade == null:
		return
	_fade.visible = true
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 0.0, 1.2).from(1.0).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(_fade.hide)


func _on_mouse_entered(b: TextureButton) -> void:
	if b.disabled or b.has_focus():
		return
	_focus_from_mouse = true
	b.grab_focus()


func _on_focus_entered(b: TextureButton) -> void:
	# el blip suena al navegar con teclado; con el mouse solo al hacer clic
	if not _focus_from_mouse:
		if _hat:
			_hat.point_at(b)
		if is_node_ready():
			_blip()
	_focus_from_mouse = false


func _blip() -> void:
	if _hover_sfx.stream:
		_hover_sfx.play()


func _on_options() -> void:
	if _leaving:
		return
	_blip()
	if _hat:
		_hat.tap()
	_set_hat_layer(_options_menu.layer + 1)
	_options_menu.open()


## El sombrero va por debajo del fundido a negro, salvo con las opciones
## abiertas: ahí pasa al frente para poder ver dónde se apunta.
func _set_hat_layer(layer: int) -> void:
	if _hat_layer:
		_hat_layer.layer = layer


func _coming_soon(b: TextureButton) -> void:
	_blip()
	if _hat:
		_hat.tap()
	_toast.global_position = b.global_position + Vector2(b.size.x + 14, 0)
	_toast.visible = true
	_toast.modulate.a = 1.0
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(0.9)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.4)
	_toast_tween.tween_callback(_toast.hide)


## Fundido a negro y arranca la historia; después viene el caso 1.
func _on_play() -> void:
	if _leaving:
		return
	_leaving = true
	_blip()
	if _hat:
		_hat.tap()
	Music.stop(1.0)
	if _fade:
		_fade.show()
		var tw := create_tween()
		tw.tween_property(_fade, "color:a", 1.0, 1.0).from(0.0)
		await tw.finished
	Flow.play_level(FIRST_SCENE, FIRST_CASE, FIRST_OUTRO)


## Vuelve a la investigación o a la tienda guardada.
func _on_continue() -> void:
	if _leaving or _continue.disabled:
		return
	_leaving = true
	_blip()
	if _hat:
		_hat.tap()
	Music.stop(1.0)
	if _fade:
		_fade.show()
		var tw := create_tween()
		tw.tween_property(_fade, "color:a", 1.0, 1.0).from(0.0)
		await tw.finished
	Flow.continue_game()


func _on_quit() -> void:
	_blip()
	if _hat:
		_hat.tap()
	await get_tree().create_timer(0.15).timeout
	get_tree().quit()
