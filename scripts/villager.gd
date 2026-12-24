extends Node2D
## Aldeano rescatado (padre, madre, hija, señora o viejito). El que habla
## camina hacia Sai, le da las gracias con un globo de diálogo y le lanza
## monedas en arco; los demás de la familia lo siguen y saludan.

const COIN := preload("res://scenes/coin.tscn")
const FONT := preload("res://assets/fonts/PixelOperator8-Bold.ttf")
const WALK_SPEED := 30.0

## man, woman, girl, lady, oldman o merchant.
@export var kind := "man"

## Altura del globo de diálogo sobre los pies.
var bubble_height := 34.0

var _bubble_layer: CanvasLayer
var _bubble: PanelContainer
var _label: Label

@onready var spr: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	z_index = 3
	var tex: Texture2D = load("res://assets/sprites/village/villager_%s.png" % kind)
	var cw := tex.get_width() / 4
	var ch := tex.get_height()
	var f := SpriteFrames.new()
	f.remove_animation("default")
	for a in [["idle", [0], 1.0], ["walk", [1, 0, 2, 0], 8.0], ["wave", [3, 0], 3.0]]:
		f.add_animation(a[0])
		f.set_animation_speed(a[0], a[2])
		for i in a[1]:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * cw, 0, cw, ch)
			f.add_frame(a[0], at)
	spr.sprite_frames = f
	spr.position = Vector2(0, -ch / 2.0 + 1)
	spr.play("idle")
	_build_bubble()


## Sale de la puerta y camina hasta x; luego mira a Sai y saluda.
func walk_to(x: float) -> void:
	var dx := x - global_position.x
	if absf(dx) > 2.0:
		spr.flip_h = dx < 0.0
		spr.play("walk")
		var t := create_tween()
		t.tween_property(self, "global_position:x", x, absf(dx) / WALK_SPEED)
		await t.finished
	var sai := get_tree().get_first_node_in_group("jugador") as Node2D
	if sai:
		spr.flip_h = sai.global_position.x < global_position.x
	spr.play("wave")


## El que habla: camina, saluda, dice la frase y después lanza las monedas
## a los lados del grupo (group_min_x..group_max_x queda libre).
func thank(x: float, line: String, coins: int, group_min_x: float, group_max_x: float) -> void:
	await walk_to(x)
	say(line)
	await get_tree().create_timer(1.2, false).timeout
	throw_coins(coins, group_min_x, group_max_x)
	await get_tree().create_timer(2.5, false).timeout
	_bubble.visible = false


func say(text: String) -> void:
	_label.text = text
	_bubble.visible = true
	_bubble.reset_size()


func hush() -> void:
	_bubble.visible = false


## Monedas en arco desde la mano. Caen repartidas a los dos lados del grupo
## de aldeanos (nunca encima de ellos), más del lado de Sai, sobre el suelo
## real de cada punto.
func throw_coins(n: int, group_min_x: float, group_max_x: float) -> void:
	var snd := AudioStreamPlayer2D.new()
	snd.stream = preload("res://assets/sounds/coin.wav")
	snd.pitch_scale = 1.3
	add_child(snd)
	snd.play()
	var sai := get_tree().get_first_node_in_group("jugador") as Node2D
	var toward := -1.0 if sai == null or sai.global_position.x < global_position.x else 1.0
	var front := ceili(n * 0.6)
	var targets := []
	for k in front:
		var base := group_min_x if toward < 0 else group_max_x
		targets.append(base + toward * (14.0 + 13.0 * k))
	for k in n - front:
		var base := group_max_x if toward < 0 else group_min_x
		targets.append(base - toward * (14.0 + 13.0 * k))
	for i in targets.size():
		var c: Node2D = COIN.instantiate()
		get_parent().add_child(c)
		var start := global_position + Vector2(0, -18)
		c.global_position = start
		var x: float = targets[i]
		var end := Vector2(x, _ground_at(x, global_position.y) - 8.0)
		var peak := minf(start.y, end.y) - 22.0 - (i % 3) * 5.0
		var time := 0.5 + absf(x - start.x) / 300.0
		var tx := c.create_tween()
		tx.tween_interval(i * 0.08)
		tx.tween_property(c, "global_position:x", end.x, time)
		var ty := c.create_tween()
		ty.tween_interval(i * 0.08)
		ty.tween_property(c, "global_position:y", peak, time * 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		ty.tween_property(c, "global_position:y", end.y, time * 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


## Altura del suelo en x (si no hay, la del aldeano).
func _ground_at(x: float, fallback: float) -> float:
	var q := PhysicsRayQueryParameters2D.create(Vector2(x, fallback - 40.0), Vector2(x, fallback + 80.0))
	q.collision_mask = 1
	var r := get_world_2d().direct_space_state.intersect_ray(q)
	return r.position.y if r else fallback


func _process(_delta: float) -> void:
	if _bubble.visible:
		var p := get_global_transform_with_canvas() * Vector2(0, -bubble_height)
		_bubble.position = p - Vector2(_bubble.size.x * 0.5, _bubble.size.y)


func _build_bubble() -> void:
	_bubble_layer = CanvasLayer.new()
	_bubble_layer.layer = 1
	add_child(_bubble_layer)
	_bubble = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 0.98, 0.9)
	sb.border_color = Color(0.2, 0.15, 0.1)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	_bubble.add_theme_stylebox_override("panel", sb)
	_label = Label.new()
	_label.add_theme_font_override("font", FONT)
	_label.add_theme_font_size_override("font_size", 16)
	_label.add_theme_color_override("font_color", Color(0.15, 0.1, 0.05))
	_bubble.add_child(_label)
	_bubble.visible = false
	_bubble_layer.add_child(_bubble)
