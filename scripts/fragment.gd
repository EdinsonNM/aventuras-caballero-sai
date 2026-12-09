extends Area2D
## Fragmento del Cristal del Alba: meta de cada nivel.

var taken := false


func _ready() -> void:
	var tween := create_tween().set_loops()
	tween.tween_property($Crystal, "position:y", -4.0, 0.8).set_trans(Tween.TRANS_SINE)
	tween.tween_property($Crystal, "position:y", 0.0, 0.8).set_trans(Tween.TRANS_SINE)


func _on_body_entered(body: Node) -> void:
	if taken or not body.is_in_group("jugador"):
		return
	taken = true
	$Sound.play()
	$Crystal.visible = false
	await $Sound.finished
	GameManager.complete_level()
