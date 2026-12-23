class_name RadioWave
extends Control
## Onda rosa de la radio policial. Lee el volumen real de la locutora (el
## analizador del bus "Radio") y lo dibuja en barras que se van corriendo hacia
## la izquierda, así que sirve para cualquier audio sin preparar nada.

const BUS := &"Radio"
const BAR_W := 2
const STEP := 3
const RATE := 1.0 / 32.0          # segundos por barra nueva
const PINK := Color8(255, 92, 190)
const PINK_LIGHT := Color8(255, 186, 232)
const PURPLE := Color8(150, 62, 190)
## Rango de la voz y volumen (dB) que se toma como silencio y como máximo.
const VOICE := Vector2(120, 3800)
const DB_RANGE := Vector2(-52, -14)

var _bars: PackedFloat32Array = []
var _level := 0.0
var _t := 0.0
var _time := 0.0
var _spectrum: AudioEffectSpectrumAnalyzerInstance


func start() -> void:
	var bus := AudioServer.get_bus_index(BUS)
	_spectrum = AudioServer.get_bus_effect_instance(bus, 0) if bus >= 0 else null
	_bars.resize(int(size.x) / STEP)
	_bars.fill(0.0)
	_level = 0.0
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.4)


func stop() -> void:
	visible = false


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	var target := 0.0
	if _spectrum:
		var mag := _spectrum.get_magnitude_for_frequency_range(VOICE.x, VOICE.y,
				AudioEffectSpectrumAnalyzerInstance.MAGNITUDE_MAX).length()
		target = clampf(inverse_lerp(DB_RANGE.x, DB_RANGE.y, linear_to_db(maxf(mag, 0.00001))), 0.0, 1.0)
	# sube de golpe y baja más suave, como una aguja
	_level = target if target > _level else lerpf(_level, target, minf(1.0, delta * 14.0))
	_t += delta
	while _t >= RATE:
		_t -= RATE
		_bars.remove_at(0)
		_bars.append(_level * _level * randf_range(0.82, 1.0))
	queue_redraw()


func _draw() -> void:
	var mid := roundf(size.y / 2)
	var n := _bars.size()
	for i in n:
		var x := i * STEP
		# apenas respira cuando no habla nadie
		var idle := 1.0 + 0.8 * maxf(0.0, sin(i * 0.35 + _time * 3.0))
		var h := roundf(maxf(idle, _bars[i] * (size.y / 2 - 4)))
		var fade := minf(1.0, (i + 2) / 22.0)      # el pasado se desvanece
		draw_rect(Rect2(x - 1, mid - h - 1, BAR_W + 2, h * 2 + 2), Color(PINK, 0.16 * fade))
		draw_rect(Rect2(x, mid - h, BAR_W, h * 2), Color(PURPLE, fade))
		var core := roundf(h * 0.72)
		draw_rect(Rect2(x, mid - core, BAR_W, core * 2), Color(PINK, fade))
		var hot := roundf(h * 0.28)
		if hot >= 1.0:
			draw_rect(Rect2(x, mid - hot, BAR_W, hot * 2), Color(PINK_LIGHT, fade))
