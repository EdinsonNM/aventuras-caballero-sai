extends Area2D
## Zona de caída al vacío: Sai pierde una vida.


func _on_body_entered(body: Node) -> void:
	if body.has_method("fall_death"):
		body.fall_death()
	elif body.is_in_group("enemigos"):
		body.queue_free()


func _on_timer_timeout() -> void:
	pass
