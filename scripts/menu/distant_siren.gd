extends AudioStreamPlayer
## Sirena de policía a lo lejos: suena de vez en cuando un tramo del audio,
## entrando y saliendo suave para que no tape la música.

## Espera entre sirenas (mínimo, máximo).
@export var wait_range := Vector2(35.0, 80.0)
## Duración del tramo que suena (mínimo, máximo).
@export var length_range := Vector2(12.0, 20.0)
@export var target_db := -16.0
@export var fade_time := 3.0

const SILENT_DB := -50.0


func _ready() -> void:
	volume_db = SILENT_DB
	_loop()


func _loop() -> void:
	if stream == null:
		return
	while is_inside_tree():
		await get_tree().create_timer(randf_range(wait_range.x, wait_range.y)).timeout
		if not is_inside_tree():
			return
		var length := randf_range(length_range.x, length_range.y)
		var start := randf_range(0.0, maxf(0.0, stream.get_length() - length))
		play(start)
		var tw := create_tween()
		tw.tween_property(self, "volume_db", target_db, fade_time)
		tw.tween_interval(maxf(0.0, length - fade_time * 2.0))
		tw.tween_property(self, "volume_db", SILENT_DB, fade_time)
		tw.tween_callback(stop)
		await tw.finished
