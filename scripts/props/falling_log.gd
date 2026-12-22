extends AnimatableBody2D
## Tronco que cruza un hueco: al pisarlo tiembla un momento y se cae.
## Vuelve a aparecer en su sitio unos segundos después.

const TILESET := preload("res://assets/sprites/forest/forest_tileset.png")

@export var tiles := 3
@export var shake_time := 0.5
@export var respawn_time := 2.6

var start := Vector2.ZERO
var state := 0  # 0 quieto, 1 temblando, 2 cayendo
var timer := 0.0
var fall_v := 0.0
var shape: CollisionShape2D
var art: Node2D


func _ready() -> void:
	add_to_group("troncos")
	sync_to_physics = false
	collision_layer = 1
	collision_mask = 0
	start = position
	var w := tiles * 16.0
	shape = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(w, 7)
	shape.shape = r
	shape.position = Vector2(0, -2.5)
	shape.one_way_collision = true
	add_child(shape)
	art = Node2D.new()
	add_child(art)
	for i in tiles:
		var s := Sprite2D.new()
		var at := AtlasTexture.new()
		at.atlas = TILESET
		var col := 10 if (i > 0 and i < tiles - 1) else (9 if i == 0 else 11)
		at.region = Rect2(col * 16, 0, 16, 16)
		s.texture = at
		s.position = Vector2(-w / 2.0 + 8 + i * 16, 0)
		art.add_child(s)
	var sensor := Area2D.new()
	sensor.collision_layer = 0
	sensor.collision_mask = 2
	var cs := CollisionShape2D.new()
	var sr := RectangleShape2D.new()
	sr.size = Vector2(w - 4, 6)
	cs.shape = sr
	cs.position = Vector2(0, -9)
	sensor.add_child(cs)
	add_child(sensor)
	sensor.body_entered.connect(_on_step)


func _on_step(body: Node) -> void:
	if state == 0 and body.is_in_group("jugador"):
		state = 1
		timer = shake_time


func _physics_process(delta: float) -> void:
	match state:
		1:
			timer -= delta
			art.position = Vector2(randf_range(-1, 1), randf_range(-0.5, 0.5))
			if timer <= 0.0:
				state = 2
				fall_v = 0.0
				art.position = Vector2.ZERO
				timer = respawn_time
				Fx.dust(get_parent(), position + Vector2(0, 4), 6)
		2:
			fall_v = minf(fall_v + 900.0 * delta, 420.0)
			position.y += fall_v * delta
			timer -= delta
			if timer < 0.6:
				shape.disabled = true
				modulate.a = maxf(0.0, timer / 0.6)
			if timer <= 0.0:
				_reset()


func _reset() -> void:
	state = 0
	position = start
	shape.disabled = false
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.4)
