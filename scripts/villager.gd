extends Node2D
## Aldeano rescatado: sale de su casa, camina hacia Sai, le da las gracias con
## un globo de diálogo y le lanza unas monedas.

const COIN := preload("res://scenes/coin.tscn")
const FONT := preload("res://assets/fonts/PixelOperator8-Bold.ttf")
const LINES := [
	"¡Gracias, caballero Sai! Toma esto.",
	"¡Nos salvaste! Acepta estas monedas.",
	"¡Qué valiente! Esto es para ti.",
	"¡Por fin se fueron! Gracias, Sai.",
	"¡Larga vida al caballero Sai!",
	"¡Mi casa está a salvo! Toma, por favor.",
]
const WALK_SPEED := 32.0
const MAX_WALK := 44.0

@export var coins := 8
var home_x := 0.0

var _bubble_layer: CanvasLayer
var _bubble: PanelContainer
var _label: Label

@onready var spr: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	spr.play("idle")
	_build_bubble()


func thank() -> void:
	var sai := get_tree().get_first_node_in_group("jugador") as Node2D
	if sai:
		var dir := signf(sai.global_position.x - global_position.x)
		var target := clampf(sai.global_position.x - dir * 22.0, home_x - MAX_WALK, home_x + MAX_WALK)
		var dx := target - global_position.x
		if absf(dx) > 2.0:
			spr.flip_h = dx < 0.0
			spr.play("walk")
			var t := create_tween()
			t.tween_property(self, "global_position:x", target, absf(dx) / WALK_SPEED)
			await t.finished
		spr.flip_h = sai.global_position.x < global_position.x
	spr.play("wave")
	say(LINES.pick_random())
	await get_tree().create_timer(0.5).timeout
	throw_coins()
	await get_tree().create_timer(3.0).timeout
	_bubble.visible = false
	spr.play("idle")


func say(text: String) -> void:
	_label.text = text
	_bubble.visible = true
	_bubble.reset_size()


func throw_coins() -> void:
	var snd := AudioStreamPlayer2D.new()
	snd.stream = preload("res://assets/sounds/coin.wav")
	snd.pitch_scale = 1.3
	add_child(snd)
	snd.play()
	for i in coins:
		var c: Node2D = COIN.instantiate()
		get_parent().add_child(c)
		var start := global_position + Vector2(0, -14)
		c.global_position = start
		var end := global_position + Vector2(randf_range(-40, 40), -9)
		var peak := minf(start.y, end.y) - randf_range(18, 34)
		var time := randf_range(0.45, 0.65)
		var tx := c.create_tween()
		tx.tween_property(c, "global_position:x", end.x, time)
		var ty := c.create_tween()
		ty.tween_property(c, "global_position:y", peak, time * 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		ty.tween_property(c, "global_position:y", end.y, time * 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


func _process(_delta: float) -> void:
	if _bubble.visible:
		var p := get_global_transform_with_canvas() * Vector2(0, -30)
		_bubble.position = p - Vector2(_bubble.size.x * 0.5, _bubble.size.y)


func _build_bubble() -> void:
	_bubble_layer = CanvasLayer.new()
	_bubble_layer.layer = 1
	add_child(_bubble_layer)
	_bubble = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 0.98, 0.9)
	sb.border_color = Color(0.2, 0.15, 0.1)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	_bubble.add_theme_stylebox_override("panel", sb)
	_label = Label.new()
	_label.add_theme_font_override("font", FONT)
	_label.add_theme_font_size_override("font_size", 16)
	_label.add_theme_color_override("font_color", Color(0.15, 0.1, 0.05))
	_bubble.add_child(_label)
	_bubble.visible = false
	_bubble_layer.add_child(_bubble)
