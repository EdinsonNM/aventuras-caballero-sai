extends CanvasLayer
## Globo de diálogo de los jefes: arriba de la pantalla, con nombre, texto que
## aparece letra a letra y un "blip" de voz grave por letra. Si Sai o el jefe
## quedan detrás del globo, se mueve a una esquina libre (arriba a la izquierda
## o a la derecha, o abajo encima de la barra de vida) para no taparlos.

const FONT := preload("res://assets/fonts/PixelOperator8-Bold.ttf")
const VOICE := preload("res://assets/sounds/boss/voz_jefe.wav")
const CPS := 32.0  # letras por segundo
const TOP := 46.0
const MARGIN := 16.0
const W := 600.0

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
	panel.position = Vector2(340, TOP)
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
	var was_visible := panel.visible
	panel.visible = true
	panel.modulate.a = 1.0
	if not was_visible:
		panel.position = _best_spot()


## Calla del todo: ni la frase de ahora ni las que esperaban.
func hush() -> void:
	queue.clear()
	important = false
	panel.visible = false


func is_talking() -> bool:
	return panel.visible


func current_text() -> String:
	return full if panel.visible else ""


## Rectángulos en pantalla de Sai y de los jefes.
func _actors() -> Array:
	var out := []
	var nodes := get_tree().get_nodes_in_group("jefes")
	var p := get_tree().get_first_node_in_group("jugador")
	if p:
		nodes.append(p)
	for n in nodes:
		if not (n is Node2D) or not n.is_visible_in_tree():
			continue
		var r: Rect2
		var spr = n.get("sprite")
		if n != p and spr is AnimatedSprite2D and spr.sprite_frames:
			# Rectángulo real del dibujo del jefe (con su escala y desplazamiento).
			var tex: Texture2D = spr.sprite_frames.get_frame_texture(spr.animation, spr.frame)
			var sz := tex.get_size() if tex else Vector2(32, 32)
			var local := Rect2(spr.offset - sz / 2.0 if spr.centered else spr.offset, sz)
			r = spr.get_global_transform_with_canvas() * local
			r = r.abs()
		else:
			var xf: Transform2D = (n as Node2D).get_global_transform_with_canvas()
			var sc := xf.get_scale()
			r = Rect2(xf.origin.x - 8.0 * sc.x, xf.origin.y - 24.0 * sc.y, 16.0 * sc.x, 24.0 * sc.y)
		out.append(r.grow(12.0))
	return out


## Primer sitio donde el globo no tapa a nadie (arriba al centro si se puede).
func _best_spot() -> Vector2:
	var vs := get_viewport().get_visible_rect().size
	var h := maxf(panel.size.y, 60.0)
	var spots := [Vector2((vs.x - W) / 2.0, TOP), Vector2(MARGIN, TOP), Vector2(vs.x - W - MARGIN, TOP),
		Vector2((vs.x - W) / 2.0, vs.y - 112.0 - h)]
	var actors := _actors()
	for sp in spots:
		var r := Rect2(sp, Vector2(W, h))
		var free := true
		for a in actors:
			if r.intersects(a):
				free = false
				break
		if free:
			return sp
	return spots[0]


func _process(delta: float) -> void:
	if not panel.visible:
		return
	panel.position = panel.position.lerp(_best_spot(), minf(1.0, delta * 12.0))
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
