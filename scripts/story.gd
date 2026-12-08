extends Control
## Muestra páginas de historia; Enter/Espacio avanza.

@onready var text_label: Label = $Text
@onready var hint_label: Label = $Hint
var pages: Array = []
var index := 0
var tween: Tween


func _ready() -> void:
	pages = GameManager.story_pages()
	_show_page()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("attack"):
		if tween and tween.is_running():
			tween.kill()
			text_label.visible_ratio = 1.0
			return
		index += 1
		if index >= pages.size():
			GameManager.story_finished()
		else:
			_show_page()


func _show_page() -> void:
	if pages.is_empty():
		GameManager.story_finished()
		return
	text_label.text = pages[index]
	text_label.visible_ratio = 0.0
	if tween:
		tween.kill()
	tween = create_tween()
	tween.tween_property(text_label, "visible_ratio", 1.0, 0.03 * pages[index].length())
