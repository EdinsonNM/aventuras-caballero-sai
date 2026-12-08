extends Node2D
## Script raíz de cada nivel: coloca a Sai en el último checkpoint.

## Habilidades que Sai ya debe tener en este nivel (por si se empieza aquí
## directamente, p. ej. al probar).
@export var grant_abilities: Array[String] = []

@onready var player: Node2D = $sai


func _ready() -> void:
	for a in grant_abilities:
		GameManager.abilities[a] = true
	GameManager.reset_health()
	GameManager.play_music()
	if GameManager.checkpoint_position != null:
		player.global_position = GameManager.checkpoint_position
