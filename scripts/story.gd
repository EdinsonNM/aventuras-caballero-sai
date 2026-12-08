extends Control
## Muestra páginas de historia: ilustración a pantalla completa y el texto
## sobre una franja oscura abajo.
## Enter/Espacio avanza; si el texto aún se escribe, lo completa.

@onready var image_rect: TextureRect = $Image
@onready var band: TextureRect = $Band
@onready var text_label: Label = $Text
@onready var hint_label: Label = $Hint
var pages: Array = []
var index := 0
var tween: Tween
var current_image := ""


func _ready() -> void:
	pages = GameManager.story_pages()
	image_rect.modulate.a = 0.0
	_show_page()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("attack"):
		if tween and tween.is_running():
			tween.kill()
			text_label.visible_ratio = 1.0
			image_rect.modulate.a = 1.0 if image_rect.texture else 0.0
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
	var page = pages[index]
	var text: String = page if page is String else page.get("text", "")
	var image: String = "" if page is String else page.get("image", "")
	text_label.text = text
	text_label.visible_ratio = 0.0
	if tween:
		tween.kill()
	tween = create_tween()
	if image != current_image:
		# Fundido: sale la imagen anterior y entra la nueva.
		if image_rect.texture:
			tween.tween_property(image_rect, "modulate:a", 0.0, 0.25)
		tween.tween_callback(_set_image.bind(image))
		if image != "":
			tween.tween_property(image_rect, "modulate:a", 1.0, 0.4)
	tween.tween_property(text_label, "visible_ratio", 1.0, 0.03 * text.length())


func _set_image(path: String) -> void:
	current_image = path
	image_rect.texture = load(path) if path != "" else null
	var has_image := image_rect.texture != null
	band.visible = has_image
	# Con imagen, el texto va en la franja de abajo; sin ella, al centro.
	if has_image:
		text_label.anchor_top = 1.0
		text_label.offset_top = -170.0
		text_label.offset_bottom = -40.0
	else:
		text_label.anchor_top = 0.0
		text_label.offset_top = 60.0
		text_label.offset_bottom = -56.0
