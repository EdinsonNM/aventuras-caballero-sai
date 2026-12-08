extends Area2D
## Botellita de vida: recupera un corazón. Si Sai tiene la vida llena, se
## queda en su sitio para más tarde.

@export var heal_amount := 1

var taken := false


func _ready() -> void:
	var t := create_tween().set_loops()
	t.tween_property($Bottle, "position:y", -3.0, 0.9).set_trans(Tween.TRANS_SINE)
	t.tween_property($Bottle, "position:y", 0.0, 0.9).set_trans(Tween.TRANS_SINE)
	var g := create_tween().set_loops()
	g.tween_property($Bottle/Glow, "modulate:a", 0.35, 0.7)
	g.tween_property($Bottle/Glow, "modulate:a", 1.0, 0.7)


func _on_body_entered(body: Node) -> void:
	if taken or not body.is_in_group("jugador"):
		return
	if not GameManager.heal(heal_amount):
		return
	taken = true
	$Sound.play()
	Fx.puff(get_parent(), global_position + Vector2(0, -8), Color(1, 0.45, 0.5))
	var t := create_tween()
	t.tween_property($Bottle, "scale", Vector2(1.6, 1.6), 0.12)
	t.parallel().tween_property($Bottle, "modulate:a", 0.0, 0.2)
	await $Sound.finished
	queue_free()
