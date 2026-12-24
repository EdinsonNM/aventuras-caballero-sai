extends Area2D
## Salida de un nivel sin fragmento: al llegar aquí Sai termina el nivel.
## Con locked, solo después de vencer al jefe (la abre boss_arena.gd).

@export var size := Vector2(24, 160)

@export var locked := false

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
	if locked or reached or not body.is_in_group("jugador") or body.state == body.State.DEAD:
		return
	reached = true
	GameManager.complete_level()


func open() -> void:
	locked = false
	for b in get_overlapping_bodies():
		_on_body(b)
