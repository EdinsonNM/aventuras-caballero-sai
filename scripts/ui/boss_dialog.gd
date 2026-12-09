extends CanvasLayer
## Globo de diálogo de los jefes: arriba de la pantalla (no tapa a Sai, al jefe
## ni la barra de vida, que está abajo), con nombre, texto que aparece letra a
## letra y un "blip" de voz grave por letra.

const FONT := preload("res://assets/fonts/PixelOperator8-Bold.ttf")
const VOICE := preload("res://assets/sounds/boss/voz_jefe.wav")
const CPS := 32.0  # letras por segundo

var panel: PanelContainer
var name_label: Label
var text_label: Label
var voice: AudioStreamPlayer
var full := ""
var shown := 0.0
var hold := 0.0
var important := false
var queue := []


static func get_or_create(tree: SceneTree) -> CanvasLayer:
	var d := tree.get_first_node_in_group("dialogo_jefe")
	if d:
		return d
	d = load("res://scripts/ui/boss_dialog.gd").new()
	(tree.current_scene if tree.current_scene else tree.root).add_child(d)
	return d


func _ready() -> void:
	add_to_group("dialogo_jefe")
	layer = 3
	process_mode = Node.PROCESS_MODE_ALWAYS
	panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.04, 0.1, 0.86)
	sb.border_color = Color(0.85, 0.75, 1.0, 0.9)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", sb)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.offset_left = -300
	panel.offset_right = 300
	panel.offset_top = 46
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	name_label = _label(12)
	box.add_child(name_label)
	text_label = _label(16)
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.custom_minimum_size.x = 570
	text_label.add_theme_color_override("font_color", Color.WHITE)
	box.add_child(text_label)
	voice = AudioStreamPlayer.new()
	voice.stream = VOICE
	voice.volume_db = -8.0
	add_child(voice)
	panel.visible = false


func _label(size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 4)
	return l


func say(who: String, text: String, color: Color, time: float, is_important: bool) -> void:
	if panel.visible and important and not is_important:
		return  # una frase ocasional no corta una importante
	if panel.visible and important and is_important:
		queue.append([who, text, color, time])
		return
	_show(who, text, color, time, is_important)


func _show(who: String, text: String, color: Color, time: float, is_important: bool) -> void:
	name_label.text = who
	name_label.add_theme_color_override("font_color", color)
	full = text
	shown = 0.0
	text_label.text = text
	text_label.visible_characters = 0
	hold = time
	important = is_important
	panel.visible = true
	panel.modulate.a = 1.0


func is_talking() -> bool:
	return panel.visible


func current_text() -> String:
	return full if panel.visible else ""


func _process(delta: float) -> void:
	if not panel.visible:
		return
	if shown < full.length():
		var before := int(shown)
		shown = minf(full.length(), shown + CPS * delta)
		for i in range(before, int(shown)):
			if i % 2 == 0 and full[i] != " ":
				voice.pitch_scale = randf_range(0.85, 1.15)
				voice.play()
		text_label.visible_characters = int(shown)
		return
	hold -= delta
	if hold <= 0.0:
		if queue.size() > 0:
			var q: Array = queue.pop_front()
			_show(q[0], q[1], q[2], q[3], true)
		else:
			panel.visible = false
			important = false
