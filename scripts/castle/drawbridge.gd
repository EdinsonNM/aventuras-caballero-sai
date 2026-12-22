extends AnimatableBody2D
## Puente levadizo: empieza levantado (vertical, con la bisagra en el lado
## del castillo). Al activar la palanca baja con cadenas y estruendo.

const CU := preload("res://scripts/castle/castle_util.gd")

@export var length := 12 * 16.0
@export var lowered := false

var planks: Node2D
var shape: CollisionShape2D


func _ready() -> void:
	add_to_group("puentes")
	sync_to_physics = false
	collision_layer = 1
	collision_mask = 0
	shape = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(length, 8)
	shape.shape = r
	shape.position = Vector2(-length / 2.0, 4)
	add_child(shape)
	planks = Node2D.new()
	add_child(planks)
	var n := int(length / 8.0)
	for i in n:
		var p := Polygon2D.new()
		var x := -length + i * 8.0
		p.polygon = PackedVector2Array([Vector2(x, 0), Vector2(x + 8, 0), Vector2(x + 8, 8), Vector2(x, 8)])
		p.color = Color("6b4a32") if i % 2 == 0 else Color("5c3e2a")
		planks.add_child(p)
		var line := Polygon2D.new()
		line.polygon = PackedVector2Array([Vector2(x, 0), Vector2(x + 1, 0), Vector2(x + 1, 8), Vector2(x, 8)])
		line.color = Color("2a1a12")
		planks.add_child(line)
	for bx in [-length + 6, -length / 2.0, -10]:
		var band := Polygon2D.new()
		band.polygon = PackedVector2Array([Vector2(bx, 2), Vector2(bx + 4, 2), Vector2(bx + 4, 6), Vector2(bx, 6)])
		band.color = Color("8a8a96")
		planks.add_child(band)
	rotation = 0.0 if lowered else PI / 2.0
	shape.disabled = not lowered


func set_active(v: bool) -> void:
	if not v or lowered:
		return
	lowered = true
	CU.sfx(self, "res://assets/sounds/castle/puente.wav", -2.0)
	var t := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(self, "rotation", 0.0, 1.3)
	t.tween_callback(func():
		shape.disabled = false
		Fx.shake(4.0, 0.3)
		Fx.dust(get_parent(), global_position + Vector2(-length, 4), 14))


func _draw() -> void:
	# Cadenas hasta la torre cuando está bajado.
	if lowered and rotation < 0.05:
		draw_line(Vector2(-length + 4, 0), Vector2(0, -length * 0.45), Color("4a4a55"), 1.5)
