extends CanvasLayer

@onready var lives_label: Label = $Margin/Box/Lives
@onready var coins_label: Label = $Margin/Box/Coins
@onready var level_label: Label = $Margin/Box/Level


func _ready() -> void:
	GameManager.lives_changed.connect(_update_lives)
	GameManager.coins_changed.connect(_update_coins)
	_update_lives(GameManager.lives)
	_update_coins(GameManager.coins)
	level_label.text = "Nivel %d: %s" % [GameManager.current_level + 1, GameManager.level_name()]


func _update_lives(value: int) -> void:
	lives_label.text = "Vidas: %d" % value


func _update_coins(value: int) -> void:
	coins_label.text = "Monedas: %d" % value
