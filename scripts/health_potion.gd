extends Area2D
## Botellita de vida: da un corazón; con la vida llena suma corazones extra
## (hasta GameManager.HEALTH_CAP). La de escudo (kind = "escudo") da
## corazones azules. Si ya no caben más, se queda en su sitio.

@export var heal_amount := 1
@export_enum("vida", "escudo") var kind := "vida"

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
	var ok := GameManager.add_shield(heal_amount) if kind == "escudo" else GameManager.heal(heal_amount)
	if not ok:
		return
	taken = true
	if kind != "escudo":
		$Sound.play()  # la de escudo suena desde el aura de Sai
	Fx.puff(get_parent(), global_position + Vector2(0, -8), Color(0.5, 0.8, 1.0) if kind == "escudo" else Color(1, 0.45, 0.5))
	var t := create_tween()
	t.tween_property($Bottle, "scale", Vector2(1.6, 1.6), 0.12)
	t.parallel().tween_property($Bottle, "modulate:a", 0.0, 0.2)
	if kind != "escudo":
		await $Sound.finished
	else:
		await get_tree().create_timer(0.3, false).timeout
	queue_free()
