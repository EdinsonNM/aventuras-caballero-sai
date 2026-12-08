extends Area2D
## Raíz que sale del suelo: avisa con polvo y temblor, sale de golpe y hace
## daño mientras está arriba, luego se esconde. En modo trampa repite el ciclo;
## el Ent la usa de una sola vez (one_shot).

const FRAMES := preload("res://assets/sprites/enemies/root_spike.png")

@export var warn_time := 0.7
@export var up_time := 0.9
@export var down_time := 1.6
@export var offset := 0.0
@export var one_shot := false

var phase := 0  # 0 escondida, 1 aviso, 2 arriba
var timer := 0.0
var sprite: Sprite2D
var hframes := 4


func _ready() -> void:
	add_to_group("raices")
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	sprite = Sprite2D.new()
	sprite.texture = FRAMES
	sprite.hframes = hframes
	sprite.centered = false
	var fw := FRAMES.get_width() / hframes
	sprite.offset = Vector2(-fw / 2.0, -FRAMES.get_height() + 2)
	sprite.visible = false
	sprite.z_index = 2
	add_child(sprite)
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(maxf(8.0, fw * 0.45), FRAMES.get_height() * 0.8)
	cs.shape = r
	cs.position = Vector2(0, -r.size.y / 2.0)
	add_child(cs)
	timer = offset if not one_shot else 0.0
	if one_shot:
		_warn()


func _physics_process(delta: float) -> void:
	timer -= delta
	match phase:
		0:
			if timer <= 0.0 and not one_shot:
				_warn()
		1:
			if int(timer * 20.0) % 3 == 0:
				Fx.dust(get_parent(), position + Vector2(randf_range(-5, 5), 0), 1)
			if timer <= 0.0:
				phase = 2
				timer = up_time
				sprite.visible = true
				_grow()
		2:
			_hurt_player()
			if timer <= 0.0:
				_retract()


func _warn() -> void:
	phase = 1
	timer = warn_time
	sprite.visible = true
	sprite.frame = 0
	sprite.scale = Vector2(1, 0.35)


func _grow() -> void:
	sprite.scale = Vector2.ONE
	var t := create_tween()
	for f in [1, 2, 3]:
		t.tween_callback(func(): sprite.frame = f)
		t.tween_interval(0.04)
	Fx.dust(get_parent(), position, 5)


func _retract() -> void:
	phase = 0
	timer = down_time
	var t := create_tween()
	for f in [2, 1, 0]:
		t.tween_callback(func(): sprite.frame = f)
		t.tween_interval(0.06)
	t.tween_callback(func(): sprite.visible = false)
	if one_shot:
		t.tween_callback(queue_free)


func is_up() -> bool:
	return phase == 2


func _hurt_player() -> void:
	for body in get_overlapping_bodies():
		if body.is_in_group("jugador") and body.has_method("take_hit") and sprite.frame >= 2:
			body.take_hit(1, global_position + Vector2(0, 10))
