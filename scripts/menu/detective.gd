extends Sprite2D
## Detective del menú: ciclo de respiración y, cada ~8 s, un suspiro.
## Cuadros del sprite sheet: 0-2 respiración, 3 cierra los ojos, 4 suspiro.
## La luz de la tablet es una capa aparte (TabletLight) que sigue el cuadro.

## Pares [cuadro, segundos]. El ciclo se repite indefinidamente.
const CYCLE := [
	[0, 0.45], [1, 0.45], [0, 0.45], [2, 0.45],
	[0, 0.45], [1, 0.45], [0, 0.45], [2, 0.45],
	[0, 0.45], [1, 0.45], [0, 0.45], [2, 0.45],
	[0, 0.45], [1, 0.45], [0, 0.45], [2, 0.45],
	[0, 0.45], [1, 0.45],
	[3, 0.6], [4, 2.6],
]

@onready var _light: Sprite2D = $TabletLight

var _step := 0
var _t := 0.0


func _ready() -> void:
	hframes = 5
	_light.hframes = 5
	_set_frame(CYCLE[0][0])
	_pulse_light()


func _process(delta: float) -> void:
	_t += delta
	if _t < CYCLE[_step][1]:
		return
	_t -= CYCLE[_step][1]
	_step = (_step + 1) % CYCLE.size()
	_set_frame(CYCLE[_step][0])


func _set_frame(f: int) -> void:
	frame = f
	_light.frame = f


## La luz de la pantalla sube y baja un poco, como una pantalla real.
func _pulse_light() -> void:
	var tw := create_tween().set_loops()
	tw.tween_property(_light, "modulate:a", 0.75, 1.4).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_light, "modulate:a", 1.0, 1.4).set_trans(Tween.TRANS_SINE)
