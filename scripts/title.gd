extends Control


func _ready() -> void:
	GameManager.play_music(GameManager.MUSIC_DEFAULT)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		GameManager.new_game()
