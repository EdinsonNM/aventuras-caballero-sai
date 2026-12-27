extends Node2D
## Claro del árbol maldito: cuando Sai entra, se cierra un muro de piedra a
## su espalda y despierta el Ent. Al vencerlo se abre el muro y aparece el
## fragmento del Cristal del Alba. Muestra la barra de vida del jefe.

const FRAGMENT := preload("res://scenes/fragment.tscn")
const TILESET := preload("res://assets/sprites/forest/forest_tileset.png")

@export var boss_path := NodePath("Ent")
## Columna del muro (x local) y del fragmento.
@export var wall_x := 0.0
@export var trigger_x := 64.0
@export var fragment_pos := Vector2(160, -40)
@export var wall_height := 6
@export var boss_name := "Ent Corrupto"
## Hoja de tiles para el muro (por defecto la del bosque).
@export var wall_tileset: Texture2D
## Fija la cámara en vertical durante la pelea: el suelo queda abajo, con
## sitio debajo para la barra de vida, y el jefe siempre se ve entero.
@export var lock_camera := false
@export var camera_floor_margin := 44.0
## Zoom durante la pelea (0 = el de siempre). Con zoom propio la cámara queda
## quieta y encuadra la arena entera a partir del muro.
@export var camera_zoom := 0.0
## Falso en los jefes que no guardan un fragmento.
@export var gives_fragment := true
## Salida del nivel que se abre al vencer al jefe (level_exit.gd).
@export var exit_path := NodePath()

var boss: Node2D
var wall: StaticBody2D
var started := false
## Barras de vida de más que ha sacado el jefe.
var forms := 0
var _old_camera := {}
var bar_layer: CanvasLayer
var bar: ProgressBar
var bar_label: Label


func _ready() -> void:
	boss = get_node(boss_path)
	boss.hp_changed.connect(_on_hp)
	boss.phase_changed.connect(_on_phase)
	boss.defeated.connect(_on_defeated)
	if boss.has_signal("form_changed"):
		boss.form_changed.connect(_on_form)
	_build_wall()
	_build_bar()


func _physics_process(_delta: float) -> void:
	if started:
		return
	var p := get_tree().get_first_node_in_group("jugador") as Node2D
	if p and p.global_position.x > global_position.x + trigger_x:
		start_fight()


func start_fight() -> void:
	if started:
		return
	started = true
	wall.position.y = 0.0
	var cs: CollisionShape2D = wall.get_node("CollisionShape2D")
	cs.set_deferred("disabled", false)
	wall.visible = true
	wall.position.y = wall_height * 16.0
	var t := create_tween()
	t.tween_property(wall, "position:y", 0.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Fx.shake(3.0, 0.4)
	bar_layer.visible = true
	if camera_zoom > 0.0:
		_frame_camera()
	elif lock_camera:
		_lock_camera()
	boss.awaken()
	GameManager.boss_music()


func _lock_camera() -> void:
	var p := get_tree().get_first_node_in_group("jugador") as Node2D
	var cam := p.get_node_or_null("Camera2D") as Camera2D if p else null
	if cam == null:
		return
	var view_h := get_viewport().get_visible_rect().size.y / cam.zoom.y
	cam.limit_bottom = int(global_position.y + camera_floor_margin)
	cam.limit_top = int(global_position.y + camera_floor_margin - view_h)


func _camera() -> Camera2D:
	var p := get_tree().get_first_node_in_group("jugador") as Node2D
	return p.get_node_or_null("Camera2D") as Camera2D if p else null


## Aleja la cámara hasta ver la arena entera.
func _frame_camera() -> void:
	var cam := _camera()
	if cam == null:
		return
	_old_camera = {"zoom": cam.zoom}
	for side in ["limit_left", "limit_right", "limit_top", "limit_bottom"]:
		_old_camera[side] = cam.get(side)
	var view := get_viewport().get_visible_rect().size / camera_zoom
	var left := global_position.x + wall_x - 8.0
	var bottom := global_position.y + camera_floor_margin
	_move_camera(cam, Vector2(camera_zoom, camera_zoom), Rect2(left, bottom - view.y, view.x, view.y), 0.9)


func _release_camera() -> void:
	var cam := _camera()
	if cam == null or _old_camera.is_empty():
		return
	var l := _old_camera
	_move_camera(cam, l.zoom, Rect2(l.limit_left, l.limit_top, l.limit_right - l.limit_left, l.limit_bottom - l.limit_top), 1.4)


## Los límites parten de lo que se ve ahora, para que no haya saltos.
func _move_camera(cam: Camera2D, zoom: Vector2, box: Rect2, time: float) -> void:
	var view := get_viewport().get_visible_rect().size / cam.zoom
	var now := Rect2(cam.get_screen_center_position() - view / 2.0, view)
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	t.tween_property(cam, "zoom", zoom, time)
	for e in [["limit_left", now.position.x, box.position.x], ["limit_right", now.end.x, box.end.x],
			["limit_top", now.position.y, box.position.y], ["limit_bottom", now.end.y, box.end.y]]:
		cam.set(e[0], int(e[1]))
		t.tween_property(cam, e[0], int(e[2]), time)


func _build_wall() -> void:
	wall = StaticBody2D.new()
	wall.name = "Muro"
	wall.collision_layer = 1
	wall.position = Vector2(wall_x, 0)
	var cs := CollisionShape2D.new()
	cs.name = "CollisionShape2D"
	var r := RectangleShape2D.new()
	r.size = Vector2(16, wall_height * 16)
	cs.shape = r
	cs.position = Vector2(0, -wall_height * 8.0)
	cs.disabled = true
	wall.add_child(cs)
	for i in wall_height:
		var s := Sprite2D.new()
		var at := AtlasTexture.new()
		at.atlas = wall_tileset if wall_tileset else TILESET
		at.region = Rect2(8 * 16, (0 if i == wall_height - 1 else 1) * 16, 16, 16)
		s.texture = at
		s.position = Vector2(0, -8 - i * 16)
		wall.add_child(s)
	wall.visible = false
	add_child(wall)


func _build_bar() -> void:
	bar_layer = CanvasLayer.new()
	bar_layer.layer = 2
	bar_layer.visible = false
	add_child(bar_layer)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	box.anchor_left = 0.2
	box.anchor_right = 0.8
	box.anchor_top = 1.0
	box.anchor_bottom = 1.0
	box.offset_top = -86
	box.offset_bottom = -24
	box.add_theme_constant_override("separation", 6)
	bar_layer.add_child(box)
	bar_label = Label.new()
	bar_label.text = boss_name
	bar_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bar_label.add_theme_font_override("font", load("res://assets/fonts/PixelOperator8-Bold.ttf"))
	bar_label.add_theme_font_size_override("font_size", 24)
	bar_label.add_theme_color_override("font_color", Color(0.85, 1.0, 0.7))
	bar_label.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.12))
	bar_label.add_theme_constant_override("outline_size", 8)
	box.add_child(bar_label)
	bar = ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 22)
	bar.show_percentage = false
	bar.max_value = boss.max_hp
	bar.value = boss.max_hp
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.1, 0.06, 0.14)
	bg.border_color = Color(0.9, 0.85, 0.75)
	bg.set_border_width_all(3)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.45, 0.85, 0.3)
	fill.set_border_width_all(3)
	fill.border_color = Color(0, 0, 0, 0)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	box.add_child(bar)


func _on_hp(hp: int, max_hp: int) -> void:
	bar.max_value = max_hp
	var t := create_tween()
	t.tween_property(bar, "value", float(hp), 0.2)


func _on_phase(phase: int) -> void:
	var fill: StyleBoxFlat = bar.get_theme_stylebox("fill")
	fill.bg_color = Color(0.75, 0.35, 0.95) if phase == 2 else Color(0.95, 0.3, 0.45)
	bar_label.text = boss_name + (" ¡furioso!" if phase == 2 else " ¡desatado!")


## Otra barra de vida: se llena de golpe, con su nombre; la segunda en naranja
## y la tercera en rojo.
func _on_form(title: String) -> void:
	forms += 1
	bar_label.text = title
	var fill: StyleBoxFlat = bar.get_theme_stylebox("fill")
	fill.bg_color = Color(1.0, 0.55, 0.2) if forms == 1 else Color(0.95, 0.25, 0.3)
	Fx.flash(bar, Color(3, 3, 3), 0.3)


func _on_defeated() -> void:
	GameManager.victory_music()
	var t := create_tween()
	t.tween_property(wall, "position:y", wall_height * 16.0, 0.6)
	t.tween_callback(func():
		wall.get_node("CollisionShape2D").set_deferred("disabled", true)
		wall.visible = false)
	bar_layer.visible = false
	if camera_zoom > 0.0:
		_release_camera()
	var exit := get_node_or_null(exit_path)
	if exit:
		exit.open()
	if not gives_fragment:
		return
	var frag: Node2D = FRAGMENT.instantiate()
	frag.name = "Fragment"
	frag.position = fragment_pos + Vector2(0, -40)
	frag.modulate.a = 0.0
	add_child(frag)
	var ft := frag.create_tween().set_parallel()
	ft.tween_property(frag, "position", fragment_pos, 1.0).set_trans(Tween.TRANS_SINE)
	ft.tween_property(frag, "modulate:a", 1.0, 0.6)
	Fx.puff(self, fragment_pos, Color(0.6, 0.95, 1.0))
