extends CanvasLayer
## Tienda del comerciante: vende el arco, paquetes de flechas y el mangual. El
## juego se queda en pausa mientras está abierta. Se cierra con Salir, Esc o E.

signal closed

const Style := preload("res://scripts/ui/menu_style.gd")
const BOW := preload("res://assets/sprites/merchant/icon_bow.png")
const ARROWS := preload("res://assets/sprites/merchant/icon_arrows.png")
const FLAIL := preload("res://assets/sprites/merchant/icon_flail.png")

var coins_label: Label
var note: Label
var bow_button: Button
var arrows_button: Button
var flail_button: Button
var exit_button: Button
var _snd: AudioStreamPlayer


func _ready() -> void:
	layer = 9
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.03, 0.1, 0.6)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 560
	panel.add_theme_stylebox_override("panel", Style.box(Color(0.06, 0.04, 0.1, 0.94), Style.LILAC, 24))
	center.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	panel.add_child(col)
	var title := Style.label(Style.FONT_BOLD, 40, Style.GOLD)
	title.text = "TIENDA"
	col.add_child(title)
	coins_label = Style.label(Style.FONT_BOLD, 24, Color(1, 0.85, 0.3))
	col.add_child(coins_label)
	note = Style.label(Style.FONT, 16, Color(0.92, 0.9, 1.0))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.y = 44
	note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	col.add_child(note)
	bow_button = _item(col, BOW, _buy_bow)
	arrows_button = _item(col, ARROWS, _buy_arrows)
	flail_button = _item(col, FLAIL, _buy_flail)
	exit_button = Style.button(col, "Salir", close)
	_snd = AudioStreamPlayer.new()
	_snd.volume_db = -4.0
	add_child(_snd)


func _exit_tree() -> void:
	if visible:
		get_tree().paused = false


func _input(event: InputEvent) -> void:
	if not visible or event.is_echo() or not event.is_pressed():
		return
	if event.is_action("ui_cancel") or event.is_action("interact"):
		close()
		get_viewport().set_input_as_handled()


func open() -> void:
	get_tree().paused = true
	visible = true
	_refresh("¿Qué necesitas, caballero?")
	(arrows_button if GameManager.has_bow else bow_button).grab_focus()


func close() -> void:
	visible = false
	get_tree().paused = false
	closed.emit()


func _refresh(message: String) -> void:
	note.text = message
	coins_label.text = "Tus monedas: %d" % GameManager.coins
	bow_button.text = "Arco: ya lo tienes" if GameManager.has_bow else "Arco: %d monedas" % GameManager.BOW_PRICE
	arrows_button.text = "%d flechas: %d monedas" % [GameManager.ARROWS_PER_PACK, GameManager.ARROWS_PRICE]
	flail_button.text = "Mangual: ya lo tienes" if GameManager.has_flail else "Mangual: %d monedas" % GameManager.FLAIL_PRICE


func _buy_bow() -> void:
	if GameManager.has_bow:
		_refuse("Ya tienes el arco. ¿Unas flechas?")
	elif GameManager.buy_bow():
		_sold("¡El arco es tuyo! Ahora compra flechas.")
	else:
		_refuse(_missing(GameManager.BOW_PRICE))


func _buy_arrows() -> void:
	if not GameManager.has_bow:
		_refuse("Primero necesitas el arco.")
	elif GameManager.buy_arrows():
		_sold("Tienes %d flechas. Con Q cambias de arma." % GameManager.arrows)
	else:
		_refuse(_missing(GameManager.ARROWS_PRICE))


func _buy_flail() -> void:
	if GameManager.has_flail:
		_refuse("Ya tienes el mangual. Sácalo con Q.")
	elif GameManager.buy_flail():
		_sold("¡El mangual es tuyo! Llega lejos y rompe escudos. Sácalo con Q.")
	else:
		_refuse(_missing(GameManager.FLAIL_PRICE))


func _missing(price: int) -> String:
	var n := price - GameManager.coins
	return "Te falta 1 moneda." if n == 1 else "Te faltan %d monedas." % n


func _sold(message: String) -> void:
	_refresh(message)
	_snd.stream = preload("res://assets/sounds/compra.wav")
	_snd.pitch_scale = 1.0
	_snd.play()


func _refuse(message: String) -> void:
	_refresh(message)
	_snd.stream = preload("res://assets/sounds/tap.wav")
	_snd.pitch_scale = 0.6
	_snd.play()


func _item(parent: Node, icon: Texture2D, action: Callable) -> Button:
	var b: Button = Style.button(parent, "", action)
	b.icon = icon
	b.expand_icon = true
	b.add_theme_constant_override("icon_max_width", 32)
	return b
