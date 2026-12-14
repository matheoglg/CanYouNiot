extends Sprite2D
## Letrero de neón "NIoT": casi siempre encendido, con fallas cortas al azar.
## Cuadros del sprite sheet: 0 encendido, 1 apagado, 2 con la O fallando.

enum { ON, OFF, FLICKER }

## Segundos de espera entre fallas (mínimo, máximo).
@export var wait_range := Vector2(2.5, 7.0)


func _ready() -> void:
	hframes = 3
	frame = ON
	_loop()


func _loop() -> void:
	while is_inside_tree():
		await get_tree().create_timer(randf_range(wait_range.x, wait_range.y)).timeout
		if not is_inside_tree():
			return
		var pattern: Array = [FLICKER, ON, FLICKER, ON, FLICKER] if randf() < 0.65 \
				else [OFF, ON, OFF, ON, OFF, OFF]
		for f: int in pattern:
			frame = f
			await get_tree().create_timer(randf_range(0.04, 0.14)).timeout
			if not is_inside_tree():
				return
		frame = ON
