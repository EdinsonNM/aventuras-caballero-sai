extends Node2D
## Consejo en pantalla que aparece cuando Sai pasa galopando por aquí.

@export var text := ""
@export var time := 3.0

var shown := false


func _physics_process(_delta: float) -> void:
	var p := get_tree().get_first_node_in_group("jugador") as Node2D
	if shown or p == null or not p.is_riding() or p.global_position.x < global_position.x:
		return
	say()


func say() -> void:
	shown = true
	set_physics_process(false)
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.set_anchors_preset(Control.PRESET_TOP_WIDE)
	l.offset_top = 130.0
	l.add_theme_font_override("font", preload("res://assets/fonts/PixelOperator8-Bold.ttf"))
	l.add_theme_font_size_override("font_size", 32)
	l.add_theme_color_override("font_color", Color(1.0, 0.9, 0.5))
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.2))
	l.add_theme_constant_override("outline_size", 10)
	l.modulate.a = 0.0
	layer.add_child(l)
	var t := l.create_tween()
	t.tween_property(l, "modulate:a", 1.0, 0.25)
	t.tween_interval(time)
	t.tween_property(l, "modulate:a", 0.0, 0.4)
	t.tween_callback(layer.queue_free)
