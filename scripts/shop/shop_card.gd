class_name ShopCard
extends Control
## Tarjeta de un objeto de la tienda: marco, dibujo, precio y el sello de
## COMPRADO. Se puede clickear siempre, también después de comprarlo.

signal clicked(card: ShopCard)

const SPRITES := "res://assets/sprites/shop/"
const FRAME := Vector2(72, 64)

var item: Dictionary = {}
var selected := false: set = _set_selected

var _hover := false
var _frame := NinePatchRect.new()
var _icon := TextureRect.new()
var _stamp := TextureRect.new()


func _init(data: Dictionary) -> void:
	item = data
	size = Vector2(FRAME.x, FRAME.y + 15)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_frame.size = FRAME
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		_frame.set_patch_margin(side, 6)
	_add(_frame)
	_icon.texture = load(SPRITES + "item_%s.png" % item.id)
	_icon.position = ((FRAME - _icon.texture.get_size()) / 2).round()
	_add(_icon)
	_stamp.texture = load(SPRITES + "sold.png")
	_stamp.position = ((FRAME - _stamp.texture.get_size()) / 2).round()
	_stamp.pivot_offset = _stamp.texture.get_size() / 2
	_stamp.visible = false
	_add(_stamp)

	# billete y precio, centrados juntos debajo del marco
	var text := "$%d" % item.precio
	var bill := TextureRect.new()
	bill.texture = load(SPRITES + "bill_small.png")
	var w := bill.texture.get_width() + 4 \
			+ UI.FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	var x := roundf((FRAME.x - w) / 2)
	bill.position = Vector2(x, FRAME.y + 5)
	_add(bill)
	add_child(UI.label(text, UI.CREAM, Vector2(x + bill.texture.get_width() + 4, FRAME.y + 2)))

	mouse_entered.connect(_set_hover.bind(true))
	mouse_exited.connect(_set_hover.bind(false))
	_paint()


func _add(c: Control) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)


## animate: el sello cae de golpe, para el momento de la compra.
func set_sold(animate := false) -> void:
	_stamp.visible = true
	_icon.modulate = Color(0.45, 0.45, 0.55)
	if animate:
		var tw := create_tween().set_parallel()
		tw.tween_property(_stamp, "scale", Vector2.ONE, 0.22).from(Vector2(2.4, 2.4)) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(_stamp, "modulate:a", 1.0, 0.1).from(0.0)


func _set_selected(on: bool) -> void:
	selected = on
	_paint()


func _set_hover(on: bool) -> void:
	_hover = on
	_paint()


func _paint() -> void:
	var state := "card_selected" if selected else ("card_hover" if _hover else "card")
	_frame.texture = load(SPRITES + state + ".png")


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit(self)
		accept_event()
