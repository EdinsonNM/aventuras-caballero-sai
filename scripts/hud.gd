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
