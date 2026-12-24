extends Area2D
## Misil del Robot Gigante: sale hacia arriba por la chimenea, desaparece por
## lo alto y cae sobre la marca roja del suelo. Un espadazo lo revienta en el
## aire sin peligro.

const TEX := preload("res://assets/sprites/boss/giant_robot/missile.png")
const V := preload("res://scripts/boss/boss_voice.gd")
const BLAST := 21.0

## Punto del suelo (global) donde cae y altura desde la que aparece.
@export var target := Vector2.ZERO
@export var top_y := -200.0
@export var warn_time := 1.0
@export var fall_speed := 250.0

enum { UP, WAIT, DOWN }
var mode := UP
var timer := 0.0
var spr: Sprite2D
var mark: Node2D
var smoke_t := 0.0


func _ready() -> void:
	add_to_group("misiles")
	collision_layer = 64  # ORB_LAYER de sai.gd: la espada los busca ahí.
	collision_mask = 0
	z_index = 5
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(10, 22)
	cs.shape = r
	add_child(cs)
	spr = Sprite2D.new()
	spr.texture = TEX
	spr.flip_v = true
	add_child(spr)
	mark = Node2D.new()
	mark.top_level = true
	mark.z_index = 2
	mark.visible = false
	for k in [[BLAST, 3.0, Color(0.9, 0.12, 0.1, 0.55)], [BLAST * 0.55, 1.8, Color(1.0, 0.75, 0.4, 0.8)]]:
		var p := Polygon2D.new()
		var pts := PackedVector2Array()
		for i in 18:
			pts.append(Vector2(cos(TAU * i / 18.0) * k[0], sin(TAU * i / 18.0) * k[1]))
		p.polygon = pts
		p.color = k[2]
		mark.add_child(p)
	add_child(mark)
	mark.global_position = target + Vector2(0, -1)


func _physics_process(delta: float) -> void:
	timer -= delta
	smoke_t -= delta
	if mode != WAIT and smoke_t <= 0.0:
		smoke_t = 0.07
		Fx.dust(get_parent(), position + Vector2(0, 12 if mode == UP else -12), 2)
	match mode:
		UP:
			position.y -= 330.0 * delta
			if global_position.y < top_y:
				mode = WAIT
				timer = warn_time
				spr.visible = false
				spr.flip_v = false
				global_position = Vector2(target.x, top_y)
				mark.visible = true
		WAIT:
			_blink()
			if timer <= 0.0:
				mode = DOWN
				spr.visible = true
				V.sfx(self, "robot_misil", -12.0, 1.3)
		DOWN:
			_blink()
			position.y += fall_speed * delta
			if global_position.y >= target.y - 10.0:
				_explode()


func _blink() -> void:
	mark.modulate.a = 0.55 + 0.45 * sin(Time.get_ticks_msec() / 45.0)


func _explode() -> void:
	var p := get_tree().get_first_node_in_group("jugador") as Node2D
	if p:
		var d := p.global_position - target
		if absf(d.x) < BLAST and d.y > -34.0:
			p.take_hit(1, target)
	_boom(24.0)


## Un espadazo de Sai lo revienta (lo llama sai.gd).
func cut() -> void:
	if mode == DOWN:
		_boom(14.0)


func _boom(radius: float) -> void:
	if is_queued_for_deletion():
		return
	Fx.explosion(get_parent(), position, radius, false)
	V.sfx(self, "res://assets/sounds/explosion.wav", -10.0, 1.2)
	queue_free()
