extends Sprite2D
## Sombrero que reemplaza al cursor del mouse (solo en el menú).
## Al hacer clic se inclina hacia abajo un instante, como un golpecito,
## y suena el clic (TapSfx).
## Si se navega con teclado/control, se coloca a la izquierda de la opción.

## Separación desde el borde izquierdo de la opción cuando se usa teclado.
@export var keyboard_offset := Vector2(-24, 1)

var _target: Control
var _keyboard := false
var _tapping := false

@onready var _sfx: AudioStreamPlayer = $TapSfx


func _ready() -> void:
	hframes = 2
	z_index = 100
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_keyboard = false
	elif event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		_keyboard = false
		tap()


func _process(_delta: float) -> void:
	if _keyboard and is_instance_valid(_target):
		global_position = _target.global_position \
				+ Vector2(0, _target.size.y * 0.5) + keyboard_offset
	else:
		global_position = get_global_mouse_position()


## Llamado por el menú cuando la selección cambia con teclado.
func point_at(control: Control) -> void:
	_target = control
	_keyboard = true


func tap() -> void:
	if _tapping:
		return
	_tapping = true
	frame = 1
	offset.y = 2
	if _sfx.stream:
		_sfx.play()
	await get_tree().create_timer(0.12).timeout
	frame = 0
	offset.y = 0
	_tapping = false
