extends CanvasLayer
## Menú de pausa de los niveles. Se abre y se cierra con F10 (o Start en el
## mando); con Esc también se cierra. Lo crea el HUD, así que solo existe
## dentro de los niveles.

const Style := preload("res://scripts/ui/menu_style.gd")
## Alto de la lista de niveles: seis enteros y medio más, que avisa de que sigue.
const LEVELS_HEIGHT := 372.0

var title: Label
var note: Label
var resume_button: Button
var restart_button: Button
var levels_button: Button
var music_button: Button
var quit_button: Button
var yes_button: Button
var no_button: Button
var main_box: VBoxContainer
var confirm_box: VBoxContainer
var levels_box: VBoxContainer
var levels_scroll: ScrollContainer
## Un botón por nivel, en el orden de GameManager.LEVELS.
var level_buttons: Array[Button] = []

## Lo que se hará si se responde "Sí" y el botón al que se vuelve.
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
	panel.add_theme_stylebox_override("panel", Style.box(Color(0.06, 0.04, 0.1, 0.94), Style.LILAC, 24))
	center.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 18)
	panel.add_child(col)
	title = Style.label(Style.FONT_BOLD, 40, Style.GOLD)
	col.add_child(title)
	note = Style.label(Style.FONT, 16, Color(0.92, 0.9, 1.0))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(note)

	main_box = _buttons_box(col)
	resume_button = Style.button(main_box, "Continuar", close)
	restart_button = Style.button(main_box, "Reiniciar nivel", func():
		_ask("¿Reiniciar nivel?", "Vuelves al principio, con las monedas que tenías al entrar.", _restart))
	levels_button = Style.button(main_box, "Elegir nivel", _show_levels)
	music_button = Style.button(main_box, "", _toggle_music)
	quit_button = Style.button(main_box, "Salir al título", func():
		_ask("¿Salir?", "La partida no se guarda: perderás tu avance.", _quit))

	levels_box = _buttons_box(col)
	# Ya no caben todos en la pantalla: la lista se desliza sola hasta el elegido.
	levels_scroll = ScrollContainer.new()
	levels_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	levels_scroll.follow_focus = true
	levels_scroll.custom_minimum_size.y = LEVELS_HEIGHT
	levels_box.add_child(levels_scroll)
	var list := _buttons_box(levels_scroll)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in GameManager.LEVELS.size():
		level_buttons.append(Style.button(list, GameManager.level_title(i), _go_to_level.bind(i)))
	Style.button(levels_box, "Volver", _back)

	confirm_box = _buttons_box(col)
	no_button = Style.button(confirm_box, "No, volver", _back)
	yes_button = Style.button(confirm_box, "Sí", func(): _pending.call())


func _exit_tree() -> void:
	# Si el nivel cambia o se recarga, el juego nunca queda congelado.
	get_tree().paused = false


func _input(event: InputEvent) -> void:
	if event.is_echo() or not event.is_pressed():
		return
	var toggle: bool = (event is InputEventKey and event.keycode == KEY_F10) \
			or (event is InputEventJoypadButton and event.button_index == JOY_BUTTON_START)
	if toggle:
		if not visible and get_tree().paused:
			return  # la tienda del comerciante está abierta
		if visible:
			close()
		else:
			open()
	elif visible and event.is_action("ui_cancel"):
		if not main_box.visible:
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
	note.text = GameManager.level_title()
	music_button.text = "Música: %s" % ("Sí" if GameManager.music_on else "No")
	_show_box(main_box)
	focus.grab_focus()


func _show_box(box: VBoxContainer) -> void:
	for b: VBoxContainer in [main_box, levels_box, confirm_box]:
		b.visible = b == box


func _show_levels() -> void:
	_asked_by = levels_button
	title.text = "ELEGIR NIVEL"
	note.text = "Empiezas desde el principio, sin las monedas de este nivel."
	_show_box(levels_box)
	var here := level_buttons[GameManager.current_level]
	here.grab_focus()
	# Hasta el siguiente cuadro la lista no tiene su tamaño y no sabe deslizarse.
	await get_tree().process_frame
	if here.has_focus():
		levels_scroll.ensure_control_visible(here)


func _go_to_level(index: int) -> void:
	close()
	GameManager.go_to_level(index)


func _ask(question: String, detail: String, action: Callable) -> void:
	_pending = action
	_asked_by = get_viewport().gui_get_focus_owner() as Button
	title.text = question
	note.text = detail
	_show_box(confirm_box)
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
