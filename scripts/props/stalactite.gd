extends Area2D
## Estalactita: cuelga del techo; cuando Sai pasa por debajo tiembla y cae.
## Se rompe contra el suelo y vuelve a crecer unos segundos después.
## Con falls = false es un pincho fijo (solo hace daño).

const U := preload("res://scripts/props/cave_util.gd")
const TEX := preload("res://assets/sprites/cave/stalactite.png")

@export var falls := true
@export var sense := 22.0
@export var regrow := 4.0
## Pincho de cristal que sale de abajo (en el río de ácido); no cae.
@export var upward := false

var start := Vector2.ZERO
var state := 0  # 0 colgando, 1 temblando, 2 cayendo, 3 rota
var timer := 0.0
var vy := 0.0
var floor_y := INF
var sprite: Sprite2D


func _ready() -> void:
	add_to_group("estalactitas")
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	start = position
	sprite = Sprite2D.new()
	sprite.texture = TEX
	sprite.centered = false
	sprite.offset = Vector2(-TEX.get_width() / 2.0, 0)  # cuelga desde el origen
	add_child(sprite)
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(8, 16)
	cs.shape = r
	cs.position = Vector2(0, 14)
	if upward:
		falls = false
		sprite.flip_v = true
		sprite.offset = Vector2(-TEX.get_width() / 2.0, -TEX.get_height())
		sprite.z_index = -1
		cs.position = Vector2(0, -14)
	add_child(cs)
	body_entered.connect(_on_body)


func _find_floor() -> void:
	var q := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, 4), global_position + Vector2(0, 600), 1)
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	floor_y = hit.position.y if hit else global_position.y + 600.0


func _on_body(body: Node) -> void:
	if state == 3 or not body.is_in_group("jugador"):
		return
	if body.has_method("take_hit"):
		body.take_hit.call_deferred(1, global_position)
	if state == 2:
		_shatter()


func _physics_process(delta: float) -> void:
	match state:
		0:
			if not falls:
				return
			var p := _player()
			if p and absf(p.global_position.x - global_position.x) < sense and p.global_position.y > global_position.y:
				state = 1
				timer = 0.45
				U.sfx(self, "res://assets/sounds/tap.wav", 0.6, -10.0)
		1:
			timer -= delta
			sprite.position.x = randf_range(-1, 1)
			if timer <= 0.0:
				sprite.position.x = 0
				_find_floor()
				state = 2
				vy = 0.0
		2:
			vy = minf(vy + 900.0 * delta, 480.0)
			position.y += vy * delta
			if global_position.y + 26.0 >= floor_y:
				_shatter()
		3:
			timer -= delta
			if timer <= 0.0:
				state = 0
				position = start
				sprite.visible = true
				sprite.modulate.a = 0.0
				set_deferred("monitoring", true)
				create_tween().tween_property(sprite, "modulate:a", 1.0, 0.5)


func _shatter() -> void:
	state = 3
	timer = regrow
	sprite.visible = false
	set_deferred("monitoring", false)
	Fx.debris(get_parent(), position + Vector2(0, 22), Color(0.6, 0.5, 0.75))
	U.sfx(self, "res://assets/sounds/explosion.wav", 1.8, -14.0)


func _player() -> Node2D:
	var list := get_tree().get_nodes_in_group("jugador")
	return list[0] if list.size() > 0 else null
