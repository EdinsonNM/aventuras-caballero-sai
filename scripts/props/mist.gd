extends Polygon2D
## Niebla que tapa el fondo de las calles, visto desde los techos.

@export var size := Vector2(1000, 120)
@export var tone := Color(0.16, 0.17, 0.3)


func _ready() -> void:
	z_index = 6
	var solid := size.y * 0.75
	polygon = PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, solid), Vector2(size.x, size.y), Vector2(0, size.y), Vector2(0, solid)])
	var clear := Color(tone, 0.0)
	vertex_colors = PackedColorArray([clear, clear, Color(tone, 0.92), Color(tone, 0.92), Color(tone, 0.92), Color(tone, 0.92)])
	polygons = [PackedInt32Array([0, 1, 2, 5]), PackedInt32Array([5, 2, 3, 4])]
