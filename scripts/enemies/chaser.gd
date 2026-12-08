extends EnemyBase
## Zombie: patrulla despacio y persigue a Sai cuando lo ve cerca, a su altura.
## Si tiene animación "attack", la usa al estar pegado a Sai.

@export var chase_speed := 50.0
@export var sight := 110.0
@export var attack_range := 18.0

var attacking := 0.0


func ai(delta: float) -> void:
	var p := get_player()
	if attacking > 0.0:
		attacking -= delta
		velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
		return
	if p and absf(p.global_position.y - global_position.y) < 24.0 and absf(p.global_position.x - global_position.x) < sight:
		var dx := p.global_position.x - global_position.x
		face_towards(p.global_position.x)
		if absf(dx) < attack_range and sprite.sprite_frames.has_animation("attack"):
			attacking = 0.6
			velocity.x = direction * 60.0
			sprite.play("attack")
			return
		if should_turn():
			# No se lanza al vacío ni atraviesa paredes persiguiendo.
			velocity.x = 0.0
			play_anim("idle")
			return
		velocity.x = direction * chase_speed
		play_anim("walk")
	else:
		patrol()
