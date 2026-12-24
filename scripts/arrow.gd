extends Area2D
## Flecha del arco de Sai: vuela recta, golpea al primero que toca (como un
## golpe normal de espada) y se clava en las paredes.

const TEX := preload("res://assets/sprites/merchant/arrow.png")
const STUCK := preload("res://assets/sounds/flecha_clavada.wav")

@export var speed := 330.0
@export var damage := 1
@export var life := 0.85

var dir := 1
var stuck := false
var spr: Sprite2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 | 4  # suelo y paredes; enemigos y cosas que se golpean
	z_index = 5
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(12, 4)
	cs.shape = r
	add_child(cs)
	spr = Sprite2D.new()
	spr.texture = TEX
	spr.flip_h = dir < 0
	spr.scale = Vector2(0.9, 0.9)
	add_child(spr)


func _physics_process(delta: float) -> void:
	if stuck:
		return
	# Primero los golpes: junto a una pared, el enemigo cuenta antes.
	var wall := false
	for body in get_overlapping_bodies():
		if body.has_method("take_damage"):
			if body.get("dead") or body.get("broken"):
				continue
			body.take_damage(damage, global_position - Vector2(dir * 10, 0))
			_sound()
			Fx.hitstop(0.03)
			queue_free()
			return
		wall = true
	if wall:
		_stick()
		return
	position.x += dir * speed * delta
	life -= delta
	modulate.a = clampf(life / 0.15, 0.0, 1.0)
	if life <= 0.0:
		queue_free()


func _stick() -> void:
	stuck = true
	_sound()
	Fx.dust(get_parent(), global_position + Vector2(dir * 6, 0), 3)
	var t := create_tween()
	t.tween_interval(1.2)
	t.tween_property(self, "modulate:a", 0.0, 0.4)
	t.tween_callback(queue_free)


func _sound() -> void:
	var p := AudioStreamPlayer2D.new()
	p.stream = STUCK
	p.volume_db = -6.0
	p.position = position
	get_parent().add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
