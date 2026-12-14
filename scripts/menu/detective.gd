extends Sprite2D
## Detective del menú: respira (2 cuadros) y la tablet le ilumina la cara.

## Duración de cada cuadro de respiración.
@export var frame_times := PackedFloat32Array([1.3, 0.9])

@onready var _glow: Sprite2D = $TabletGlow

var _t := 0.0


func _ready() -> void:
	hframes = 2
	_glow.hframes = 2
	_pulse_glow()


func _process(delta: float) -> void:
	_t += delta
	if _t >= frame_times[frame]:
		_t = 0.0
		frame = (frame + 1) % 2
		_glow.frame = frame


func _pulse_glow() -> void:
	# brillo suave que sube y baja, y de vez en cuando una "notificación"
	var tw := create_tween().set_loops()
	tw.tween_property(_glow, "modulate:a", 0.55, 1.1).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_glow, "modulate:a", 1.0, 1.1).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(_maybe_notify)


func _maybe_notify() -> void:
	if randf() < 0.3:
		var tw := create_tween()
		tw.tween_property(_glow, "self_modulate", Color(1.3, 1.3, 1.3), 0.05)
		tw.tween_property(_glow, "self_modulate", Color.WHITE, 0.25)
