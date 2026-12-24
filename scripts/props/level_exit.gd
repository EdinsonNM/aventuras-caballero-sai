extends Area2D
## Final de un nivel sin jefe: al llegar aquí Sai termina el nivel.

@export var size := Vector2(24, 160)

var reached := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	cs.shape = r
	cs.position = Vector2(0, -size.y / 2.0)
	add_child(cs)
	body_entered.connect(_on_body)


func _on_body(body: Node2D) -> void:
	if reached or not body.is_in_group("jugador") or body.state == body.State.DEAD:
		return
	reached = true
	GameManager.complete_level()
