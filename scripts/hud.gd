extends CanvasLayer

const Heart := preload("res://scripts/ui/heart.gd")

@onready var hearts_box: HBoxContainer = $Margin/Box/Hearts
@onready var lives_label: Label = $Margin/Box/Lives
@onready var coins_label: Label = $Margin/Box/Coins
@onready var level_label: Label = $Margin/Box/Level

var hearts: Array = []


func _ready() -> void:
	for i in GameManager.MAX_HEALTH:
		var h := Heart.new()
		hearts_box.add_child(h)
		hearts.append(h)
	GameManager.lives_changed.connect(_update_lives)
	GameManager.coins_changed.connect(_update_coins)
	GameManager.health_changed.connect(_update_health)
	GameManager.extra_life.connect(_on_extra_life)
	_update_lives(GameManager.lives)
	_update_coins(GameManager.coins)
	_update_health(GameManager.health, GameManager.MAX_HEALTH)
	level_label.text = "Nivel %d: %s" % [GameManager.current_level + 1, GameManager.level_name()]


func _update_health(value: int, _max_value: int) -> void:
	for i in hearts.size():
		var was_full: bool = hearts[i].full
		hearts[i].full = i < value
		if was_full != hearts[i].full:
			hearts[i].pop()


func _update_lives(value: int) -> void:
	lives_label.text = "x%d" % value


func _update_coins(value: int) -> void:
	coins_label.text = "Monedas: %d" % value


## +1 vida por juntar monedas: el contador de vidas salta y aparece un
## "+1 VIDA" que sube y se desvanece.
func _on_extra_life() -> void:
	lives_label.pivot_offset = lives_label.size / 2.0
	var t := create_tween()
	lives_label.modulate = Color(0.5, 1.6, 0.6)
	t.tween_property(lives_label, "scale", Vector2(1.8, 1.8), 0.12)
	t.tween_property(lives_label, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
	t.tween_property(lives_label, "modulate", Color.WHITE, 0.4)
	var l := Label.new()
	l.text = "+1 VIDA"
	l.add_theme_font_override("font", lives_label.get_theme_font("font"))
	l.add_theme_font_size_override("font_size", 32)
	l.add_theme_color_override("font_color", Color(0.55, 1.0, 0.45))
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.15, 0.05))
	l.add_theme_constant_override("outline_size", 8)
	add_child(l)
	var vp := get_viewport().get_visible_rect().size
	l.position = Vector2(vp.x / 2.0 - l.get_minimum_size().x / 2.0, vp.y * 0.32)
	l.pivot_offset = l.get_minimum_size() / 2.0
	l.scale = Vector2(0.4, 0.4)
	var f := create_tween()
	f.tween_property(l, "scale", Vector2(1.2, 1.2), 0.18).set_trans(Tween.TRANS_BACK)
	f.tween_property(l, "scale", Vector2.ONE, 0.12)
	f.tween_property(l, "position:y", l.position.y - 50.0, 1.2)
	f.parallel().tween_property(l, "modulate:a", 0.0, 1.2).set_delay(0.5)
	f.tween_callback(l.queue_free)
