extends Area2D
## Cristal que cae del techo (lo lanza el Gólem Guardián): primero marca en
## el suelo dónde caerá, luego cae, hace daño y se rompe en pedazos.

const FRAMES := preload("res://assets/sprites/boss/crystal_shard.png")

@export var warn_time := 0.7
@export var ground_y := 0.0
@export var fall_speed := 380.0

var phase := 0  # 0 aviso, 1 cae, 2 roto
var timer := 0.0
var sprite: Sprite2D
var mark: Polygon2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	sprite = Sprite2D.new()
	sprite.texture = FRAMES
	sprite.hframes = 4
	sprite.frame = 2
	sprite.visible = false
	sprite.z_index = 3
	add_child(sprite)
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(10, 18)
	cs.shape = r
	add_child(cs)
	mark = Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 12:
		var a := TAU * i / 12.0
		pts.append(Vector2(cos(a) * 8.0, sin(a) * 2.5))
	mark.polygon = pts
	mark.color = Color(0.85, 0.5, 1.0, 0.7)
	mark.top_level = true
	mark.z_index = 2
	add_child(mark)
	timer = warn_time


func _physics_process(delta: float) -> void:
	timer -= delta
	match phase:
		0:
			mark.global_position = Vector2(global_position.x, ground_y - 1)
			mark.visible = int(timer * 12.0) % 2 == 0
			if timer <= 0.0:
				phase = 1
				sprite.visible = true
				mark.visible = true
		1:
			global_position.y += fall_speed * delta
			for b in get_overlapping_bodies():
				if b.is_in_group("jugador") and b.has_method("take_hit"):
					b.take_hit(1, global_position)
			if global_position.y >= ground_y - 9.0:
				global_position.y = ground_y - 9.0
				phase = 2
				timer = 0.35
				preload("res://scripts/boss/boss_voice.gd").sfx(self, "cristal_roto", -9.0)
				sprite.frame = 3
				mark.visible = false
				Fx.dust(get_parent(), Vector2(global_position.x, ground_y) - get_parent().global_position, 4)
		2:
			sprite.modulate.a = maxf(0.0, timer / 0.35)
			if timer <= 0.0:
				queue_free()
