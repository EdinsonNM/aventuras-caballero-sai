extends CharacterBody2D
## Cabeza del Robot Gigante. En la primera forma solo es parte del dibujo. En
## la segunda es lo único que se puede golpear y ataca a cabezazos: sigue a
## Sai desde arriba (sombra en el suelo), se detiene, cae y queda clavada un
## buen rato. Solo entonces recibe daño; en el aire los golpes rebotan.

const V := preload("res://scripts/boss/boss_voice.gd")
const REST_POS := Vector2(0, -118)
const HOVER_Y := -128.0
const FLOOR_Y := -23.0
const HALF := 35.0

enum { REST, TRACK, HOLD, FALL, STUCK, BACK, BROKEN }

var boss: Node2D
var mode := REST
var timer := 0.0
var speed := 1.0
var from := Vector2.ZERO
var shadow: Polygon2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 0
	position = REST_POS
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(HALF * 2.0, 66)
	cs.shape = r
	cs.position = Vector2(0, -12)
	add_child(cs)
	shadow = Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 20:
		pts.append(Vector2(cos(TAU * i / 20.0) * 40.0, sin(TAU * i / 20.0) * 3.5))
	shadow.polygon = pts
	shadow.visible = false
	shadow.z_index = 2
	boss.add_child.call_deferred(shadow)


func busy() -> bool:
	return mode != REST


## Desde ahora se la puede golpear.
func expose() -> void:
	collision_layer = 4


func butt(rate := 1.0) -> void:
	speed = rate
	mode = TRACK
	timer = 1.1 / rate
	z_index = 4
	V.sfx(self, "robot_servo", -5.0, 0.7)


func break_down() -> void:
	mode = BROKEN
	collision_layer = 0
	shadow.visible = false


func _physics_process(delta: float) -> void:
	timer -= delta
	match mode:
		TRACK:
			var goal := Vector2(_reach(boss.player_x()), HOVER_Y)
			position = position.lerp(goal, 1.0 - exp(-6.0 * speed * delta))
			_show_shadow(1.0 - clampf(timer * speed, 0.0, 1.0), Color(0.1, 0.05, 0.12, 0.45))
			if timer <= 0.0:
				mode = HOLD
				timer = 0.45 / speed
		HOLD:
			rotation = randf_range(-0.03, 0.03)
			_show_shadow(1.0, Color(0.9, 0.1, 0.1, 0.65))
			if timer <= 0.0:
				rotation = 0.0
				velocity.y = 200.0
				mode = FALL
		FALL:
			velocity.y += 2600.0 * delta
			position.y = minf(position.y + velocity.y * delta, FLOOR_Y)
			_hit_player()
			if position.y >= FLOOR_Y:
				_land()
		STUCK:
			if timer <= 0.0:
				mode = BACK
				timer = 0.6
				from = position
		BACK:
			var t := clampf(1.0 - timer / 0.6, 0.0, 1.0)
			position = from.lerp(REST_POS, smoothstep(0.0, 1.0, t))
			if t >= 1.0:
				mode = REST
				z_index = 0
		BROKEN:
			# Rota en pleno ataque: cae al suelo y se queda ahí.
			if position.distance_to(REST_POS) > 24.0:
				velocity.y += 900.0 * delta
				position.y = minf(position.y + velocity.y * delta, FLOOR_Y)


## No deja la cabeza metida en el muro ni fuera de la pantalla.
func _reach(x: float) -> float:
	return clampf(x, boss.reach_x(-INF) + 20.0, boss.reach_x(INF) - 20.0)


func _land() -> void:
	velocity = Vector2.ZERO
	mode = STUCK
	timer = 1.9 / speed
	shadow.visible = false
	Fx.shake(6.0, 0.35)
	V.sfx(self, "golpe_suelo", 0.0, 0.7)
	V.sfx(self, "robot_golpe", -4.0, 0.6)
	for i in 7:
		Fx.dust(boss.get_parent(), boss.position + Vector2(position.x - 36 + i * 12, 0), 3)
	boss.on_butt(position.x)


func _show_shadow(near: float, color: Color) -> void:
	shadow.visible = true
	shadow.position = Vector2(position.x, -1)
	shadow.scale.x = 0.5 + 0.5 * near
	shadow.color = color


func _hit_player() -> void:
	var p := get_tree().get_first_node_in_group("jugador") as Node2D
	if p == null:
		return
	var d := p.global_position - global_position
	if absf(d.x) < HALF and absf(d.y) < 48.0:
		p.take_hit(1, global_position)


func take_damage(amount: int, from_pos: Vector2) -> void:
	boss.hit(amount, boss.skull, from_pos)
