extends AnimatableBody2D
## Ascensor: espera abajo; cuando Sai se sube, lo lleva hasta `travel` y,
## cuando Sai se baja arriba, vuelve a bajar.

@export var travel := Vector2(0, -160)
@export var speed := 70.0
@export var wait := 0.4

var start := Vector2.ZERO
var riders := 0
var moving := false
var at_top := false
var empty_time := 0.0


func _ready() -> void:
	sync_to_physics = true
	start = position
	var sensor := Area2D.new()
	sensor.collision_layer = 0
	sensor.collision_mask = 2
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(30, 8)
	cs.shape = r
	cs.position = Vector2(0, -8)
	sensor.add_child(cs)
	add_child(sensor)
	sensor.body_entered.connect(func(b): if b.is_in_group("jugador"): riders += 1)
	sensor.body_exited.connect(func(b): if b.is_in_group("jugador"): riders = maxi(0, riders - 1))


func _physics_process(delta: float) -> void:
	if moving:
		return
	if not at_top and riders > 0:
		_go(start + travel, true)
	elif at_top:
		empty_time = empty_time + delta if riders == 0 else 0.0
		if empty_time > 1.5:
			_go(start, false)


func _go(target: Vector2, up: bool) -> void:
	moving = true
	var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_interval(wait)
	tw.tween_property(self, "position", target, travel.length() / speed).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	at_top = up
	empty_time = 0.0
	moving = false
