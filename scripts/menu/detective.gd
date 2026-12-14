extends Sprite2D
## Detective del menú: ciclo de respiración y, cada ~8 s, un suspiro.
## Cuadros del sprite sheet (en orden): 0-2 respiración, 3 cierra los ojos,
## 4 suspiro con ojos cerrados, 5 vuelve a abrirlos.

## Pares [cuadro, segundos]. El ciclo se repite indefinidamente.
const CYCLE := [
	[0, 0.45], [1, 0.45], [0, 0.45], [2, 0.45],
	[0, 0.45], [1, 0.45], [0, 0.45], [2, 0.45],
	[0, 0.45], [1, 0.45], [0, 0.45], [2, 0.45],
	[0, 0.45], [1, 0.45], [0, 0.45], [2, 0.45],
	[0, 0.45], [1, 0.45],
	[3, 0.6], [4, 2.6], [5, 0.3],
]

var _step := 0
var _t := 0.0


func _ready() -> void:
	hframes = 6
	frame = CYCLE[0][0]


func _process(delta: float) -> void:
	_t += delta
	if _t < CYCLE[_step][1]:
		return
	_t -= CYCLE[_step][1]
	_step = (_step + 1) % CYCLE.size()
	frame = CYCLE[_step][0]
