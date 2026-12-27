extends Node2D
## Script raíz de cada nivel: coloca a Sai en el último checkpoint.

## Habilidades que Sai ya debe tener en este nivel (por si se empieza aquí
## directamente, p. ej. al probar).
@export var grant_abilities: Array[String] = []

@onready var player: Node2D = $sai


func _enter_tree() -> void:
	# El nivel sabe cuál es (aunque se abra directamente desde el editor con
	# F6): así suenan su música y su nombre en el HUD, y no los del nivel 1.
	for i in GameManager.LEVELS.size():
		if GameManager.LEVELS[i].scene == scene_file_path and GameManager.current_level != i:
			GameManager.current_level = i
			GameManager.checkpoint_position = null
			GameManager.level_flags.clear()


func _ready() -> void:
	for a in grant_abilities:
		GameManager.abilities[a] = true
	GameManager.refill_health()
	GameManager.play_music()
	if GameManager.checkpoint_position != null:
		player.global_position = GameManager.checkpoint_position
	elif GameManager.walking_in:
		_walk_in()
	GameManager.walking_in = false


## Sai llega andando desde el nivel anterior mientras se aclara la pantalla.
func _walk_in() -> void:
	player.auto_walk = 0.7
	await Fx.fade_black(self, 1.0, 0.0, 0.9).finished
	player.auto_walk = 0.0
