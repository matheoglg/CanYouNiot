class_name RadioWave
extends Control
## Onda rosa de la radio policial. Las barras están fijas en su sitio: se
## levantan cuando la locutora habla y quedan planas cuando calla. Lee el
## espectro real del bus "Radio" (graves al centro, agudos hacia los lados),
## así que sirve para cualquier audio sin preparar nada.

const BUS := &"Radio"
const BAR_W := 2
const STEP := 3
const PINK := Color8(255, 92, 190)
const PINK_LIGHT := Color8(255, 186, 232)
const PURPLE := Color8(150, 62, 190)
## Rango de la voz y volumen (dB) que se toma como silencio y como máximo.
const VOICE := Vector2(120, 3800)
const DB_RANGE := Vector2(-44, -14)
## Lo mismo para cada franja de frecuencias, que suena más bajo que el total.
const BAND_DB := Vector2(-64, -20)
## Qué tan rápido suben y bajan las barras.
const RISE := 34.0
const FALL := 11.0

var _bars: PackedFloat32Array = []   # mitad derecha; la izquierda es su espejo
var _time := 0.0
var _spectrum: AudioEffectSpectrumAnalyzerInstance


func start() -> void:
	var bus := AudioServer.get_bus_index(BUS)
	_spectrum = AudioServer.get_bus_effect_instance(bus, 0) if bus >= 0 else null
	_bars.resize(int(size.x / 2) / STEP)
	_bars.fill(0.0)
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.4)


func stop() -> void:
	visible = false


## Volumen (0 a 1) entre dos frecuencias.
func _loudness(from: float, to: float, db: Vector2) -> float:
	if _spectrum == null:
		return 0.0
	var mag := _spectrum.get_magnitude_for_frequency_range(from, to,
			AudioEffectSpectrumAnalyzerInstance.MAGNITUDE_MAX).length()
	return clampf(inverse_lerp(db.x, db.y, linear_to_db(maxf(mag, 0.00001))), 0.0, 1.0)


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	var level := _loudness(VOICE.x, VOICE.y, DB_RANGE)
	var n := _bars.size()
	for i in n:
		var d := float(i) / n
		var from := VOICE.x * pow(VOICE.y / VOICE.x, d)
		var to := VOICE.x * pow(VOICE.y / VOICE.x, float(i + 1) / n)
		var band := _loudness(from, to, BAND_DB)
		# más alta al centro y con dientes que bailan, para que no sea un bloque
		var shape := pow(cos(d * PI / 2), 0.7)
		var teeth := 0.72 + 0.28 * sin(i * 2.4 + _time * 13.0) * cos(i * 0.9 - _time * 7.0)
		var target := level * shape * teeth * (0.3 + 0.7 * band)
		var speed := RISE if target > _bars[i] else FALL
		_bars[i] = lerpf(_bars[i], target, minf(1.0, delta * speed))
	queue_redraw()


func _draw() -> void:
	var mid := roundf(size.y / 2)
	var center := roundf(size.x / 2)
	for i in _bars.size():
		var h := roundf(maxf(1.0, _bars[i] * (size.y / 2 - 4)))
		_bar(center + i * STEP, mid, h)
		if i > 0:
			_bar(center - i * STEP, mid, h)


func _bar(x: float, mid: float, h: float) -> void:
	draw_rect(Rect2(x - 1, mid - h - 1, BAR_W + 2, h * 2 + 2), Color(PINK, 0.16))
	draw_rect(Rect2(x, mid - h, BAR_W, h * 2), PURPLE if h > 1.0 else PINK)
	var core := roundf(h * 0.72)
	draw_rect(Rect2(x, mid - core, BAR_W, core * 2), PINK)
	var hot := roundf(h * 0.28)
	if hot >= 1.0:
		draw_rect(Rect2(x, mid - hot, BAR_W, hot * 2), PINK_LIGHT)
