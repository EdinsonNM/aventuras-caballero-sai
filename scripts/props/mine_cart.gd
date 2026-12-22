extends AnimatableBody2D
## Vagoneta minera: cuando Sai se sube, rueda por los rieles hasta
## end_x. Si Sai se baja (o se cae), vuelve sola al inicio.

const U := preload("res://scripts/props/cave_util.gd")
const TEX := preload("res://assets/sprites/cave/cart.png")

@export var end_x := 320.0  # distancia a recorrer (local, hacia la derecha)
@export var speed := 88.0

var start := Vector2.ZERO
var riding := false
var away := 0.0  # tiempo sin Sai encima
var sprite: Sprite2D
var sensor: Area2D
var lamp: PointLight2D
var sparks_cd := 0.0
var vx := 0.0
var rider: Node2D = null


func _ready() -> void:
	add_to_group("vagonetas")
	sync_to_physics = false
	collision_layer = 1
	collision_mask = 0
	start = position
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(30, 6)
	cs.shape = r
	cs.position = Vector2(0, -15)
	cs.one_way_collision = true
	add_child(cs)
	sprite = Sprite2D.new()
	sprite.texture = TEX
	sprite.offset = Vector2(0, -TEX.get_height() / 2.0)
	add_child(sprite)
	sensor = Area2D.new()
	sensor.collision_layer = 0
	sensor.collision_mask = 2
	var ss := CollisionShape2D.new()
	var sr := RectangleShape2D.new()
	sr.size = Vector2(28, 8)
	ss.shape = sr
	ss.position = Vector2(0, -22)
	sensor.add_child(ss)
	add_child(sensor)
	lamp = U.light(Color(1.0, 0.75, 0.45), 1.6, 0.6)
	lamp.position = Vector2(0, -20)
	add_child(lamp)


func _physics_process(delta: float) -> void:
	var on := false
	for b in sensor.get_overlapping_bodies():
		if b.is_in_group("jugador"):
			on = true
			rider = b
	if riding and rider and carrying(rider):
		on = true  # saltando sobre la vagoneta: sigue con ella
	away = 0.0 if on else away + delta
	var target := start.x + end_x
	vx = 0.0
	if on and position.x < target:
		vx = speed
		if not riding:
			riding = true
			rider.set("cart", self)
			U.sfx(self, "res://assets/sounds/tap.wav", 0.5, -8.0)
	elif away > 1.5 and position.x > start.x:
		vx = -speed * 0.8  # vuelve sola
		riding = false
	else:
		riding = false
	position.x = clampf(position.x + vx * delta, start.x, target)
	if position.x >= target and riding:
		riding = false
		Fx.shake(1.0, 0.1)
	# Traqueteo y chispas en las ruedas.
	sprite.position.y = -1.0 if vx != 0.0 and int(Time.get_ticks_msec() / 70) % 2 == 0 else 0.0
	sparks_cd -= delta
	if vx != 0.0 and sparks_cd <= 0.0:
		sparks_cd = 0.12
		Fx.hit_spark(get_parent(), position + Vector2(-10 * signf(vx), -2))


## Sai va montado: encima de la caja (o saltando justo sobre ella).
func carrying(body: Node2D) -> bool:
	if not riding or body != rider:
		return false
	var d := body.global_position - global_position
	return absf(d.x) < 22.0 and d.y < -12.0 and d.y > -150.0


func ride_speed() -> float:
	return vx
