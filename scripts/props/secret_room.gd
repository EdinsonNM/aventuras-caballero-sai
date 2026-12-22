extends Node2D
## Cuarto secreto dentro del terreno. La capa "Tapa" lo dibuja como roca
## maciza; al romper un bloque de la "Entrada" se desvanece y se ve el
## interior. Una vez descubierto sigue abierto al reaparecer en un checkpoint.
## Lo construye tools/secret_rooms.gd.

signal revealed

var found := false


func _ready() -> void:
	if GameManager.level_flags.get(_flag(), false):
		found = true
		$Tapa.hide()
		for b in $Entrada.get_children():
			b.queue_free()
		return
	for b in $Entrada.get_children():
		b.broke.connect(_reveal)


func _flag() -> String:
	return "cuarto:" + name


func _reveal() -> void:
	if found:
		return
	found = true
	GameManager.level_flags[_flag()] = true
	create_tween().tween_property($Tapa, "modulate:a", 0.0, 0.5)
	var snd := AudioStreamPlayer.new()
	snd.stream = preload("res://assets/sounds/power_up.wav")
	snd.volume_db = -6.0
	snd.pitch_scale = 1.3
	add_child(snd)
	snd.play()
	snd.finished.connect(snd.queue_free)
	_message()
	revealed.emit()


## El aviso va sobre Sai, para que se lea también si cae dentro del cuarto.
func _message() -> void:
	var sai := get_tree().get_first_node_in_group("jugador")
	if sai == null:
		return
	var l := Label.new()
	l.text = "¡Cuarto secreto!"
	l.add_theme_font_override("font", preload("res://assets/fonts/PixelOperator8-Bold.ttf"))
	l.add_theme_font_size_override("font_size", 8)
	l.add_theme_color_override("font_color", Color(1, 0.9, 0.45))
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.15))
	l.add_theme_constant_override("outline_size", 4)
	l.z_index = 20
	sai.add_child(l)
	l.reset_size()
	l.position = Vector2(-l.size.x / 2.0, -36.0)
	var t := l.create_tween()
	t.tween_property(l, "position:y", l.position.y - 10.0, 1.6)
	t.tween_property(l, "modulate:a", 0.0, 0.5)
	t.tween_callback(l.queue_free)
