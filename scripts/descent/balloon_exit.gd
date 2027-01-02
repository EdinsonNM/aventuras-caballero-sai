extends "res://scripts/props/level_exit.gd"
## Final de los techos: Sai salta a la cesta, el globo despega y la pantalla se
## oscurece. La bajada (descent.tscn) empieza con él ya en el aire.

@export var balloon_path := NodePath()

const RISE := 120.0
const RISE_TIME := 2.2


func _on_body(body: Node2D) -> void:
	if locked or reached or not body.is_in_group("jugador") or body.state == body.State.DEAD:
		return
	reached = true
	var balloon: Node2D = get_node(balloon_path)
	body.facing = 1
	# Diferido: se llega aquí en plena señal de colisión.
	body.board.call_deferred(balloon)
	await get_tree().create_timer(0.5, false).timeout
	balloon.burning = true
	balloon.CU.sfx(balloon, "res://assets/sounds/castle/llamarada.wav", -8.0, 0.7)
	var t := balloon.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(balloon, "position", balloon.position + Vector2(36, -RISE), RISE_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await get_tree().create_timer(RISE_TIME - FADE_TIME, false).timeout
	await Fx.fade_black(self, 0.0, 1.0, FADE_TIME).finished
	GameManager.walking_in = true
	GameManager.complete_level()
