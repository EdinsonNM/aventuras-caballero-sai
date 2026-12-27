extends StaticBody2D
## Escalera de piedra que une el Pueblo de los Tejados con los techos. El
## origen es el pie de la escalera, a la izquierda; sube hacia la derecha. Se
## camina como una rampa, sin tener que saltar.

const TEX := preload("res://assets/sprites/town/stairs.png")
## Medidas de tools/art/draw_storm_roofs.py.
const SIZE := Vector2(135, 90)


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	var cs := CollisionPolygon2D.new()
	cs.polygon = PackedVector2Array([Vector2(-6, 0), Vector2(SIZE.x - 4, -SIZE.y), Vector2(SIZE.x, -SIZE.y), Vector2(SIZE.x, 0)])
	add_child(cs)
	var s := Sprite2D.new()
	s.texture = TEX
	s.centered = false
	s.position = Vector2(-1, -TEX.get_height())
	add_child(s)
