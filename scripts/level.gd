extends Node2D
## Script raíz de cada nivel: coloca a Sai en el último checkpoint.

@onready var player: Node2D = $sai


func _ready() -> void:
	if GameManager.checkpoint_position != null:
		player.global_position = GameManager.checkpoint_position
