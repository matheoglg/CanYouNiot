extends Control
## Plano de la casa del caso. Las paredes, puertas y nombres de cuarto salen
## del JSON del caso; cada sensor es un icono con un orbe de estado:
## gris = sin revisar, cian = viéndolo ahora, morado = ya revisado.

signal sensor_selected(id: String)

enum State { UNSEEN, VIEWING, SEEN }

const PLAN_ORIGIN := Vector2(3, 15)
const FLOOR := Color8(16, 20, 38)
const WALL := Color8(74, 88, 134)
const ROOM_NAME := Color8(78, 86, 134)
const ORB := preload("res://assets/sprites/gameplay/orbs.png")

var _map: Dictionary = {}
var _orbs: Dictionary = {}       # id -> TextureRect
var _icons: Dictionary = {}      # id -> TextureButton
var _hover_label: Label
var _hover_box: ColorRect


func setup(case_data: CaseData) -> void:
	_map = case_data.info.get("mapa", {})
	var title := UI.label(case_data.info.get("lugar", ""), UI.LILAC, Vector2.ZERO)
	title.size = Vector2(size.x, 13)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position.y = 1
	add_child(title)

	for s: Dictionary in case_data.sensors:
		var b := TextureButton.new()
		b.texture_normal = UI.tex("icon_" + s.icono)
		b.position = PLAN_ORIGIN + Vector2(s.pos[0], s.pos[1])
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.pressed.connect(func(): sensor_selected.emit(s.id))
		b.mouse_entered.connect(_on_hover.bind(b, "%s %s" % [s.tipo, s.nombre]))
		b.mouse_exited.connect(_on_unhover.bind(b))
		add_child(b)
		_icons[s.id] = b

		var orb := TextureRect.new()
		var atlas := AtlasTexture.new()
		atlas.atlas = ORB
		atlas.region = Rect2(0, 0, 7, 7)
		orb.texture = atlas
		orb.position = b.position + Vector2(13, -2)
		orb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(orb)
		_orbs[s.id] = orb

	# etiqueta con el nombre del sensor al pasar el mouse
	_hover_box = ColorRect.new()
	_hover_box.color = Color8(9, 14, 35)
	_hover_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hover_box.visible = false
	add_child(_hover_box)
	_hover_label = UI.label("", UI.CYAN_LIGHT)
	_hover_box.add_child(_hover_label)
	queue_redraw()


func set_state(id: String, state: State) -> void:
	if _orbs.has(id):
		(_orbs[id].texture as AtlasTexture).region = Rect2(7 * state, 0, 7, 7)


func _on_hover(b: TextureButton, text: String) -> void:
	b.modulate = Color(1.25, 1.25, 1.35)
	_hover_label.text = text
	var w := UI.FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	_hover_box.size = Vector2(w + 4, 11)
	_hover_label.position = Vector2(2, -2)
	var p := b.position + Vector2(9 - _hover_box.size.x / 2, 19)
	p.x = clampf(roundf(p.x), 1, size.x - _hover_box.size.x - 1)
	if p.y + 11 > size.y - 1:
		p.y = b.position.y - 12
	_hover_box.position = p
	_hover_box.visible = true


func _on_unhover(b: TextureButton) -> void:
	b.modulate = Color.WHITE
	_hover_box.visible = false


func _draw() -> void:
	if _map.is_empty():
		return
	var o := PLAN_ORIGIN
	for r: Dictionary in _map.cuartos:
		var rect := Rect2(o + Vector2(r.rect[0], r.rect[1]), Vector2(r.rect[2], r.rect[3]))
		draw_rect(rect, FLOOR)
	for r: Dictionary in _map.cuartos:
		var rect := Rect2(o + Vector2(r.rect[0], r.rect[1]), Vector2(r.rect[2], r.rect[3]))
		_wall_rect(rect)
		draw_string(UI.FONT, rect.position + Vector2(3, 9), r.nombre,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ROOM_NAME)
	# puertas: huecos en la pared con dos marcos
	for d: Array in _map.puertas:
		var p: Vector2 = o + Vector2(d[0], d[1])
		if d[3] == 0:   # hueco horizontal
			draw_rect(Rect2(p + Vector2(1, 0), Vector2(d[2] - 1, 1)), FLOOR)
			draw_rect(Rect2(p + Vector2(0, -1), Vector2(1, 3)), WALL)
			draw_rect(Rect2(p + Vector2(d[2], -1), Vector2(1, 3)), WALL)
		else:           # hueco vertical
			draw_rect(Rect2(p + Vector2(0, 1), Vector2(1, d[3] - 1)), FLOOR)
			draw_rect(Rect2(p + Vector2(-1, 0), Vector2(3, 1)), WALL)
			draw_rect(Rect2(p + Vector2(-1, d[3]), Vector2(3, 1)), WALL)


func _wall_rect(r: Rect2) -> void:
	var x0 := r.position.x
	var y0 := r.position.y
	var x1 := r.end.x
	var y1 := r.end.y
	draw_rect(Rect2(x0, y0, r.size.x + 1, 1), WALL)
	draw_rect(Rect2(x0, y1, r.size.x + 1, 1), WALL)
	draw_rect(Rect2(x0, y0, 1, r.size.y + 1), WALL)
	draw_rect(Rect2(x1, y0, 1, r.size.y + 1), WALL)
