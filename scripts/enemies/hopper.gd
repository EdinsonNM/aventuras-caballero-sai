extends EnemyBase
## Slime morado: espera y salta hacia Sai cuando está cerca.

@export var sight := 130.0
@export var hop_speed := 75.0
@export var hop_force := -190.0
@export var rest_time := 0.9

var rest := 0.5


func ai(delta: float) -> void:
	if not is_on_floor():
		play_anim("jump")
		return
	velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
	rest -= delta
	play_anim("walk")
	if rest > 0.0:
		return
	var p := get_player()
	if p and p.global_position.distance_to(global_position) < sight:
		face_towards(p.global_position.x)
	elif should_turn():
		set_direction(-direction)
	rest = rest_time
	velocity = Vector2(direction * hop_speed, hop_force)
	var t := create_tween()
	sprite.scale = Vector2(1.3, 0.7)
	t.tween_property(sprite, "scale", Vector2.ONE, 0.3)
