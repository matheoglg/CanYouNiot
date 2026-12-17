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
const DOOR := Color8(150, 112, 84)
const DOOR_MAIN := Color8(190, 140, 100)
const DOOR_SWING := Color8(70, 66, 92)
const GLASS := Color8(110, 190, 220)
const FURN := Color8(40, 46, 76)
const FURN_LIGHT := Color8(58, 66, 104)
const FURN_DARK := Color8(28, 32, 56)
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
		draw_rect(_rect(r.rect), FLOOR)
	for m: Dictionary in _map.get("muebles", []):
		_draw_furniture(m)
	for r: Dictionary in _map.cuartos:
		_wall_rect(_rect(r.rect))
	for w: Dictionary in _map.get("ventanas", []):
		_draw_window(w)
	for d: Dictionary in _map.get("puertas", []):
		_draw_door(d)
	for r: Dictionary in _map.cuartos:
		draw_string(UI.FONT, o + Vector2(r.rect[0], r.rect[1]) + Vector2(3, 9), r.nombre,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ROOM_NAME)


func _rect(a: Array) -> Rect2:
	return Rect2(PLAN_ORIGIN + Vector2(a[0], a[1]), Vector2(a[2], a[3]))


## Hueco en la pared con su hoja abierta a 90° (o un arco sin hoja).
## La gatera es una puertita en cian; la principal lleva el marco más grueso.
func _draw_door(d: Dictionary) -> void:
	var p: Vector2 = PLAN_ORIGIN + Vector2(d.x, d.y)
	var n: int = d.largo
	var horizontal: bool = d.eje == "h"
	var along := Vector2(1, 0) if horizontal else Vector2(0, 1)
	var across := Vector2(0, 1) if horizontal else Vector2(1, 0)
	var dir: int = d.get("abre", 1)
	# hueco
	for i in range(1, n):
		draw_rect(Rect2(p + along * i, Vector2.ONE), FLOOR)
	var jamb := DOOR_MAIN if d.get("principal", false) else WALL
	for k in [-1, 0, 1]:
		draw_rect(Rect2(p + across * k, Vector2.ONE), jamb)
		draw_rect(Rect2(p + along * n + across * k, Vector2.ONE), jamb)
	if d.get("arco", false):
		return
	if d.get("gatera", false):
		for i in range(1, n):
			draw_rect(Rect2(p + along * i, Vector2.ONE), UI.CYAN)
		return
	# hoja: línea desde la bisagra hacia el cuarto y un arco punteado
	var leaf := n - 1
	for i in range(1, leaf + 1):
		draw_rect(Rect2(p + across * (i * dir), Vector2.ONE), DOOR)
	for i in range(0, 8):
		var t := (i + 0.5) / 8.0 * PI / 2
		var q := p + (along * cos(t) + across * dir * sin(t)) * leaf
		if i % 2 == 0:
			draw_rect(Rect2(q.round(), Vector2.ONE), DOOR_SWING)


## Ventana: tramo de pared doble con vidrio celeste.
func _draw_window(w: Dictionary) -> void:
	var p: Vector2 = PLAN_ORIGIN + Vector2(w.x, w.y)
	if w.eje == "h":
		draw_rect(Rect2(p + Vector2(0, -1), Vector2(w.largo + 1, 3)), WALL)
		draw_rect(Rect2(p + Vector2(1, 0), Vector2(w.largo - 1, 1)), GLASS)
	else:
		draw_rect(Rect2(p + Vector2(-1, 0), Vector2(3, w.largo + 1)), WALL)
		draw_rect(Rect2(p + Vector2(0, 1), Vector2(1, w.largo - 1)), GLASS)


func _draw_furniture(m: Dictionary) -> void:
	var r := _rect(m.rect)
	match m.tipo:
		"cama":
			draw_rect(r, FURN)
			draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 4)), FURN_LIGHT)
			draw_rect(Rect2(r.position + Vector2(0, 6), Vector2(r.size.x, r.size.y - 6)), FURN_DARK)
		"sofa":
			draw_rect(r, FURN)
			draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(r.size.x - 4, r.size.y - 2)), FURN_DARK)
		"lavadora":
			draw_rect(r, FURN_LIGHT)
			draw_circle(r.get_center(), r.size.x * 0.3, FURN_DARK)
		"inodoro":
			draw_rect(Rect2(r.position, Vector2(r.size.x, 2)), FURN_LIGHT)
			draw_circle(r.get_center() + Vector2(0, 1), r.size.x * 0.45, FURN_LIGHT)
		"ducha":
			draw_rect(r, FURN_DARK)
			for i in range(0, int(r.size.x + r.size.y), 3):
				var a := r.position + Vector2(mini(i, int(r.size.x)), maxi(0, i - int(r.size.x)))
				var b := r.position + Vector2(maxi(0, i - int(r.size.y)), mini(i, int(r.size.y)))
				draw_line(a, b, FURN, 1.0)
		"tv":
			draw_rect(r, Color8(20, 24, 44))
			draw_rect(Rect2(r.position + Vector2(1, r.size.y - 1), Vector2(r.size.x - 2, 1)), GLASS)
		"tapete":
			draw_rect(r, Color8(44, 30, 60))
		_:
			draw_rect(r, FURN)
			draw_rect(Rect2(r.position + Vector2(1, 1), r.size - Vector2(2, 2)), FURN_DARK)


func _wall_rect(r: Rect2) -> void:
	var x0 := r.position.x
	var y0 := r.position.y
	var x1 := r.end.x
	var y1 := r.end.y
	draw_rect(Rect2(x0, y0, r.size.x + 1, 1), WALL)
	draw_rect(Rect2(x0, y1, r.size.x + 1, 1), WALL)
	draw_rect(Rect2(x0, y0, 1, r.size.y + 1), WALL)
	draw_rect(Rect2(x1, y0, 1, r.size.y + 1), WALL)
