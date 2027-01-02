extends Node
## Para probar: empieza la bajada en globo a la fábrica.
##   godot --path . res://tools/play_descent.tscn


func _ready() -> void:
	GameManager.go_to_level(GameManager.LEVELS.find_custom(func(l): return l.scene.ends_with("descent.tscn")))
