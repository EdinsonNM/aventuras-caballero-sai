extends Control
## Créditos finales: texto que sube despacio sobre un cielo estrellado con
## la música del final, luego "FIN" y vuelta al título.
## Enter/Espacio acelera; al llegar a "FIN" lo vuelve a pulsar para salir.

const FONT := preload("res://assets/fonts/PixelOperator8.ttf")
const FONT_BOLD := preload("res://assets/fonts/PixelOperator8-Bold.ttf")
const MUSIC := "res://assets/music/final.ogg"
const SPEED := 42.0

var scroll: VBoxContainer
var fin: Label
var stars: Array = []
var done := false
var fast := false
var t := 0.0


static func lines() -> Array:
	return [
		["title", "Las Aventuras del Caballero Sai"],
		["gap", ""],
		["head", "Creado por"],
		["big", "Edinson y Sai"],
		["gap", ""],
		["head", "Historia y diseño de niveles"],
		["text", "Edinson"],
		["gap", ""],
		["head", "Héroe"],
		["text", "Sai, el joven caballero"],
		["text", "y Lucero, su caballo"],
		["gap", ""],
		["head", "Villano"],
		["text", "Morgrath el Nigromante"],
		["gap", ""],
		["head", "Niveles"],
		["text", "Pradera de Lumen"],
		["text", "Bosque Marchito"],
		["text", "Cuevas Púrpura"],
		["text", "Camino al Castillo"],
		["text", "Castillo de Morgrath"],
		["text", "Pradera Dorada"],
		["gap", ""],
		["head", "Jefes"],
		["text", "Ent Corrupto"],
		["text", "Gólem Guardián"],
		["text", "Morgrath el Nigromante"],
		["gap", ""],
		["head", "Motor"],
		["text", "Godot Engine 4"],
		["gap", ""],
		["head", "Arte e ilustraciones"],
		["text", "Personajes, enemigos e historia"],
		["text", "dibujados con ChatGPT para este juego"],
		["gap", ""],
		["head", "Música"],
		["text", "Título y nivel 1: \"Time for Adventure\""],
		["text", "Las demás, compuestas para este juego"],
		["text", "con un sintetizador chiptune propio"],
		["gap", ""],
		["head", "Sonidos"],
		["text", "Jefes, castillo y escudo: creados para este juego"],
		["gap", ""],
		["head", "Programación"],
		["text", "Edinson con ayuda de Claude"],
		["gap", ""],
		["head", "Monedas reunidas"],
		["big", str(GameManager.coins)],
		["gap", ""],
		["text", "¡Gracias por jugar!"],
		["gap", ""],
		["gap", ""],
	]


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.03, 0.1)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.show_behind_parent = true  # las estrellas se dibujan en _draw(), encima
	add_child(bg)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 90:
		stars.append([Vector2(rng.randf_range(0, 1280), rng.randf_range(0, 720)), rng.randf_range(0, TAU), rng.randf_range(1.0, 2.5)])
	scroll = VBoxContainer.new()
	scroll.add_theme_constant_override("separation", 10)
	add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	scroll.position.y = 760
	for l in lines():
		scroll.add_child(_label(l[0], l[1]))
	fin = _label("fin", "FIN")
	fin.set_anchors_preset(Control.PRESET_FULL_RECT)
	fin.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fin.modulate.a = 0.0
	add_child(fin)
	GameManager.play_track(MUSIC, 1.0)


func _label(kind: String, text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(0, 24 if kind == "gap" else 0)
	var sizes := {"title": 32, "big": 36, "head": 22, "text": 20, "fin": 96, "gap": 8}
	l.add_theme_font_override("font", FONT_BOLD if kind in ["title", "big", "head", "fin"] else FONT)
	l.add_theme_font_size_override("font_size", sizes.get(kind, 20))
	var col := {"title": Color(1.0, 0.85, 0.4), "big": Color(1.0, 0.95, 0.7), "head": Color(0.6, 0.85, 1.0), "fin": Color(1.0, 0.9, 0.5)}
	l.add_theme_color_override("font_color", col.get(kind, Color(0.92, 0.9, 1.0)))
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.12))
	l.add_theme_constant_override("outline_size", 8)
	return l


func _process(delta: float) -> void:
	t += delta
	queue_redraw()
	if done:
		return
	scroll.position.y -= SPEED * delta * (5.0 if fast else 1.0)
	if scroll.position.y + scroll.size.y < 0.0:
		_show_fin()


func _draw() -> void:
	for s in stars:
		var a := 0.4 + 0.4 * sin(t * 2.0 + s[1])
		draw_circle(s[0], s[2], Color(1, 1, 0.9, a))


func _show_fin() -> void:
	done = true
	var tw := create_tween()
	tw.tween_property(fin, "modulate:a", 1.0, 1.5)
	tw.tween_interval(4.0)
	tw.tween_callback(finish)


func finish() -> void:
	if is_queued_for_deletion():
		return
	GameManager.play_music(GameManager.MUSIC_DEFAULT)
	get_tree().change_scene_to_file.call_deferred(GameManager.TITLE_SCENE)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("attack"):
		if done:
			finish()
		else:
			fast = true
	elif event.is_action_released("ui_accept") or event.is_action_released("attack"):
		fast = false
