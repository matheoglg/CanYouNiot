extends Control
## Tienda "SHAIN", después de cada caso. Izquierda: la oficina de Mía (se
## puede interactuar, pero solo comenta lo que se selecciona) y su dinero.
## Derecha: seis objetos, su descripción y Comprar. La flecha avanza.

const DATA := "res://data/shop/tienda.json"
const SPRITES := "res://assets/sprites/shop/"
const SFX_BUY := preload("res://assets/audio/sfx/comprar.wav")
const SFX_DENIED := preload("res://assets/audio/sfx/denied.wav")
const SFX_SELECT := preload("res://assets/audio/sfx/clic_sensor.wav")
const SFX_BLIP := preload("res://assets/audio/sfx/hover_blip.wav")

const SHOP_POS := Vector2(312, 36)
const CARDS_POS := Vector2(23, 20)     # dentro del panel de la tienda
const CARD_STEP := Vector2(92, 83)
const DESC_POS := Vector2(16, 185)
const MONEY_POS := Vector2(118, 26)
const HINT := "Selecciona un objeto para ver su descripción."

@onready var _office: Control = $Office
@onready var _options: OptionsMenu = $OptionsMenu
@onready var _fade: ColorRect = $FadeLayer/Fade

var _cards: Array[ShopCard] = []
var _selected: ShopCard
var _name_label: Label
var _desc_label: Label
var _buy: Button
var _buy_lit := false
var _glow: Tween
var _money_box: Control
var _money_label: Label
var _shown_money := 0
var _count: Tween
var _leaving := false


func _ready() -> void:
	_build_left()
	_build_shop()
	_options.exit_confirmed.connect(_exit_to_menu)
	_shown_money = Progress.money
	_draw_money(_shown_money)
	_deselect(false)

	_fade.visible = true
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 0.0, 0.8).from(1.0)
	tw.tween_callback(_fade.hide)
	Music.play_office()


# --- Construcción -----------------------------------------------------------------

func _pic(file: String, pos: Vector2, parent: Control = self) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(SPRITES + file + ".png")
	t.position = pos
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t


func _build_left() -> void:
	var buttons := SystemButtons.new()
	buttons.position = Vector2(30, 32)
	buttons.settings_requested.connect(_options.open)
	add_child(buttons)

	_money_box = _pic("panel_money", MONEY_POS)
	_pic("bill", Vector2(12, 5), _money_box)
	_money_label = UI.label("", UI.GREEN, Vector2(42, 6))
	_money_box.add_child(_money_label)

	var status := _pic("panel_status", Vector2(82, 291))
	var text := UI.rich("[center]MÍA · ESTADO: [color=#%s]%s[/color][/center]"
			% [UI.GREEN.to_html(false), Progress.status], Vector2(0, 3), Vector2(166, 14))
	status.add_child(text)


func _build_shop() -> void:
	var panel := _pic("panel_shop", SHOP_POS)
	var title := _pic("title_shain", Vector2.ZERO, panel)
	title.position = Vector2(roundf((panel.texture.get_width() - title.texture.get_width()) / 2.0), -18)

	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	var items: Array = data.objetos
	for i in items.size():
		var card := ShopCard.new(items[i])
		card.position = CARDS_POS + CARD_STEP * Vector2(i % 3, i / 3)
		card.clicked.connect(_on_card)
		panel.add_child(card)
		if Progress.owned.has(items[i].id):
			card.set_sold()
		_cards.append(card)

	var desc := _pic("panel_desc", DESC_POS, panel)
	desc.mouse_filter = Control.MOUSE_FILTER_STOP   # leer no quita la selección
	_name_label = UI.label("", UI.CYAN_LIGHT, Vector2(10, 4))
	desc.add_child(_name_label)
	_desc_label = UI.label("", UI.CREAM, Vector2(10, 17))
	_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_child(_desc_label)
	_desc_label.size = Vector2(250, 28)

	_buy = UI.patch_button("COMPRAR", "button", Vector2(86, 20))
	_buy.position = Vector2(108, 241)
	_buy.pressed.connect(_on_buy)
	panel.add_child(_buy)
	_buy.reset_size()

	var next := TextureButton.new()
	next.texture_normal = load(SPRITES + "next.png")
	next.texture_hover = load(SPRITES + "next_hover.png")
	next.texture_pressed = load(SPRITES + "next_pressed.png")
	next.position = Vector2(546, 314)
	next.focus_mode = Control.FOCUS_NONE
	next.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	next.pressed.connect(_on_next)
	add_child(next)


# --- Selección --------------------------------------------------------------------

func _on_card(card: ShopCard) -> void:
	if card == _selected:
		_deselect()
		return
	if _selected:
		_selected.selected = false
	_selected = card
	card.selected = true
	UI.play(self, SFX_SELECT, -4.0)
	_name_label.text = card.item.nombre
	_desc_label.text = card.item.descripcion
	_desc_label.add_theme_color_override("font_color", UI.CREAM)
	_office.say(card.item.mia)
	_update_buy()


func _deselect(with_sound := true) -> void:
	if _selected:
		_selected.selected = false
		_selected = null
		if with_sound:
			UI.play(self, SFX_BLIP, -4.0)
	_name_label.text = ""
	_desc_label.text = HINT
	_desc_label.add_theme_color_override("font_color", UI.DIM)
	_office.hush()
	_update_buy()


## Un clic en cualquier parte vacía quita la selección.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT and _selected:
		_deselect()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _selected:
		_deselect()
		get_viewport().set_input_as_handled()


# --- Compra -----------------------------------------------------------------------

## Encendido solo si el objeto se puede pagar y no se tiene. Apagado sigue
## recibiendo clics, para poder sonar a error.
func _update_buy() -> void:
	_buy_lit = _selected != null and Progress.can_buy(_selected.item.id, int(_selected.item.precio))
	UI.skin_button(_buy, "button" if _buy_lit else "button_disabled")
	var gray := Color8(140, 140, 150)
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		_buy.add_theme_color_override(c, UI.CREAM if _buy_lit else gray)
	_buy.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _buy_lit \
			else Control.CURSOR_ARROW
	if _glow:
		_glow.kill()
	_buy.modulate = Color.WHITE
	if _buy_lit:
		_glow = create_tween().set_loops()
		_glow.tween_property(_buy, "modulate", Color(1.35, 1.25, 1.45), 0.5).set_trans(Tween.TRANS_SINE)
		_glow.tween_property(_buy, "modulate", Color.WHITE, 0.5).set_trans(Tween.TRANS_SINE)


func _on_buy() -> void:
	if _selected == null or not Progress.buy(_selected.item.id, int(_selected.item.precio)):
		UI.play(self, SFX_DENIED, -4.0)
		return
	UI.play(self, SFX_BUY, -2.0)
	_selected.set_sold(true)
	_spend(int(_selected.item.precio))
	Flow.save_shop()
	_update_buy()


## El gasto sale volando en rojo y el dinero baja contando.
func _spend(price: int) -> void:
	var fly := UI.label("-$%d" % price, UI.RED, MONEY_POS + Vector2(44, 6))
	fly.add_theme_color_override("font_outline_color", Color8(9, 14, 35))
	fly.add_theme_constant_override("outline_size", 4)
	fly.z_index = 5
	add_child(fly)
	var tw := fly.create_tween().set_parallel()
	tw.tween_property(fly, "position", fly.position + Vector2(52, -20), 1.1) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(fly, "modulate:a", 0.0, 0.5).set_delay(0.7)
	tw.chain().tween_callback(fly.queue_free)

	if _count:
		_count.kill()
	_count = create_tween()
	_count.tween_method(_draw_money, _shown_money, Progress.money, 0.7) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _draw_money(amount: int) -> void:
	_shown_money = amount
	_money_label.text = "$%d" % amount


# --- Salidas ----------------------------------------------------------------------

func _on_next() -> void:
	if _leaving:
		return
	await _leave()
	Flow.leave_shop()


func _exit_to_menu() -> void:
	if _leaving:
		return
	_options.close()
	Flow.save_shop()
	await _leave()
	get_tree().change_scene_to_file(Flow.MAIN_MENU)


func _leave() -> void:
	_leaving = true
	UI.play(self, SFX_BLIP)
	Music.stop(0.9)
	_fade.visible = true
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.9).from(0.0)
	await tw.finished
