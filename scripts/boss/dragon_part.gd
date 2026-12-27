extends CharacterBody2D
## Cabeza del Dragón Mecánico: lo único que recibe daño. Pasa los golpes al
## jefe (dragon.gd).

var boss: Node2D
var dead: bool:
	get:
		return boss.dead


func _ready() -> void:
	collision_layer = 0
	collision_mask = 0
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(54, 36)
	cs.shape = r
	add_child(cs)


func take_damage(amount: int, from_pos: Vector2) -> void:
	boss.hit_head(amount, from_pos)
