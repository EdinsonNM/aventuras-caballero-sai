extends CanvasLayer
## Menú de pausa de los niveles. Se abre y se cierra con F10 (o Start en el
## mando); con Esc también se cierra. Lo crea el HUD, así que solo existe
## dentro de los niveles.

const FONT := preload("res://assets/fonts/PixelOperator8.ttf")
const FONT_BOLD := preload("res://assets/fonts/PixelOperator8-Bold.ttf")
const GOLD := Color(1.0, 0.85, 0.4)
const LILAC := Color(0.85, 0.75, 1.0)

var title: Label
var note: Label
var resume_button: Button
var restart_button: Button
var music_button: Button
var quit_button: Button
var yes_button: Button
var no_button: Button
var main_box: VBoxContainer
var confirm_box: VBoxContainer

## Lo que se hará si se responde "Sí" y el botón que lo pidió.
var _pending := Callable()
var _asked_by: Button


func _ready() -> void:
	layer = 10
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
	panel.custom_minimum_size.x = 440
	panel.add_theme_stylebox_override("panel", _box(Color(0.06, 0.04, 0.1, 0.94), LILAC, 24))
	center.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 18)
	panel.add_child(col)
	title = _label(FONT_BOLD, 40, GOLD)
	col.add_child(title)
	note = _label(FONT, 16, Color(0.92, 0.9, 1.0))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(note)

	main_box = _buttons_box(col)
	resume_button = _button(main_box, "Continuar", close)
	restart_button = _button(main_box, "Reiniciar nivel", func():
		_ask("¿Reiniciar nivel?", "Vuelves al principio, con las monedas que tenías al entrar.", _restart))
	music_button = _button(main_box, "", _toggle_music)
	quit_button = _button(main_box, "Salir al título", func():
		_ask("¿Salir?", "La partida no se guarda: perderás tu avance.", _quit))

	confirm_box = _buttons_box(col)
	no_button = _button(confirm_box, "No, volver", _back)
	yes_button = _button(confirm_box, "Sí", func(): _pending.call())


func _exit_tree() -> void:
	# Si el nivel cambia o se recarga, el juego nunca queda congelado.
	get_tree().paused = false


func _input(event: InputEvent) -> void:
	if event.is_echo() or not event.is_pressed():
		return
	var toggle: bool = (event is InputEventKey and event.keycode == KEY_F10) \
			or (event is InputEventJoypadButton and event.button_index == JOY_BUTTON_START)
	if toggle:
		if visible:
			close()
		else:
			open()
	elif visible and event.is_action("ui_cancel"):
		if confirm_box.visible:
			_back()
		else:
			close()
	else:
		return
	get_viewport().set_input_as_handled()


func open() -> void:
	get_tree().paused = true
	visible = true
	_show_main(resume_button)


func close() -> void:
	visible = false
	get_tree().paused = false


func _show_main(focus: Button) -> void:
	title.text = "PAUSA"
	note.text = "Nivel %d: %s" % [GameManager.current_level + 1, GameManager.level_name()]
	music_button.text = "Música: %s" % ("Sí" if GameManager.music_on else "No")
	main_box.visible = true
	confirm_box.visible = false
	focus.grab_focus()


func _ask(question: String, detail: String, action: Callable) -> void:
	_pending = action
	_asked_by = get_viewport().gui_get_focus_owner() as Button
	title.text = question
	note.text = detail
	main_box.visible = false
	confirm_box.visible = true
	no_button.grab_focus()


func _back() -> void:
	_show_main(_asked_by if _asked_by else resume_button)


func _toggle_music() -> void:
	GameManager.set_music_on(not GameManager.music_on)
	_show_main(music_button)


func _restart() -> void:
	close()
	GameManager.restart_level()


func _quit() -> void:
	close()
	GameManager.quit_to_title()


func _buttons_box(parent: Node) -> VBoxContainer:
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", 10)
	parent.add_child(b)
	return b


func _button(parent: Node, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = 48
	b.add_theme_font_override("font", FONT_BOLD)
	b.add_theme_font_size_override("font_size", 24)
	b.add_theme_color_override("font_color", Color(0.85, 0.82, 0.95))
	for c in ["font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, GOLD)
	var normal := _box(Color(0.14, 0.1, 0.22), Color(0.35, 0.28, 0.5), 8)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", normal)
	b.add_theme_stylebox_override("pressed", _box(Color(0.3, 0.2, 0.45), GOLD, 8))
	b.add_theme_stylebox_override("focus", _box(Color(0.24, 0.17, 0.38), GOLD, 8))
	# El foco se dibuja encima del fondo: solo el borde, para no tapar el texto.
	(b.get_theme_stylebox("focus") as StyleBoxFlat).draw_center = false
	# Con el ratón se resalta el mismo botón que con las flechas.
	b.mouse_entered.connect(b.grab_focus)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _box(bg: Color, border: Color, margin: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(margin)
	return sb


func _label(font: Font, size: int, color: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.12))
	l.add_theme_constant_override("outline_size", 6)
	return l
