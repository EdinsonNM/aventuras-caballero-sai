extends "res://scripts/enemies/skeleton.gd"
## Caballero oscuro de Morgrath: patrulla y lanza tajos como el esqueleto,
## pero su escudo para los espadazos de frente. Hay que pegarle por la
## espalda (saltando por encima), pisarlo o usar la onda de luz.

const CLANK := preload("res://assets/sounds/castle/escudo_bloquea.wav")


func take_damage(amount: int, from_pos: Vector2) -> void:
	if dead:
		return
	var from_front := signf(from_pos.x - global_position.x) == float(direction)
	# El escudo aguanta golpes normales de frente (no la onda de luz, que
	# hace más daño, ni los pisotones, que vienen de arriba).
	if from_front and amount <= 1 and from_pos.y > global_position.y - 20.0:
		_block(from_pos)
		return
	super.take_damage(amount, from_pos)


func _block(from_pos: Vector2) -> void:
	var p := AudioStreamPlayer2D.new()
	p.stream = CLANK
	p.pitch_scale = randf_range(0.9, 1.1)
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
	Fx.hit_spark(get_parent(), global_position + Vector2(direction * 9, -12))
	Fx.flash(sprite, Color(1.6, 1.6, 2.2), 0.08)
	velocity.x = -signf(from_pos.x - global_position.x) * 60.0
	var sai := get_player()
	if sai and sai is CharacterBody2D:
		sai.velocity.x = signf(sai.global_position.x - global_position.x) * 150.0
