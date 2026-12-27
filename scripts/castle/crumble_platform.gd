extends StaticBody2D
## Plataforma de piedra que se derrumba: tiembla al pisarla, cae al poco y
## vuelve a aparecer después.

const CU := preload("res://scripts/castle/castle_util.gd")

@export var tiles := 3
@export var delay := 0.55
@export var respawn := 3.0
## Dibujo propio (los tablones de los techos); sin él, bloques de piedra.
@export var texture: Texture2D
@export var debris_color := Color("5c5866")

var shape: CollisionShape2D
var body: Node2D
var t := -1.0
var gone := 0.0


func _ready() -> void:
	add_to_group("derrumbes")
	collision_layer = 1
	collision_mask = 0
	var w := tiles * 16.0
	shape = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(w, 10)
	shape.shape = r
	shape.position = Vector2(0, 5)
	add_child(shape)
	body = Node2D.new()
	add_child(body)
	if texture:
		var spr := Sprite2D.new()
		spr.texture = texture
		spr.position = Vector2(0, texture.get_height() / 2.0 - 1.0)
		body.add_child(spr)
	for i in (0 if texture else tiles):
		var x := -w / 2.0 + i * 16.0
		var p := Polygon2D.new()
		p.polygon = PackedVector2Array([Vector2(x, 0), Vector2(x + 16, 0), Vector2(x + 15, 10), Vector2(x + 1, 10)])
		p.color = Color("5c5866") if i % 2 == 0 else Color("524e5c")
		body.add_child(p)
		var top := Polygon2D.new()
		top.polygon = PackedVector2Array([Vector2(x, 0), Vector2(x + 16, 0), Vector2(x + 16, 2), Vector2(x, 2)])
		top.color = Color("8a8696")
		body.add_child(top)
		var crack := Polygon2D.new()
		crack.polygon = PackedVector2Array([Vector2(x + 6, 2), Vector2(x + 7, 2), Vector2(x + 9, 7), Vector2(x + 8, 7)])
		crack.color = Color("2a2830")
		body.add_child(crack)
	var sensor := Area2D.new()
	sensor.collision_layer = 0
	sensor.collision_mask = 2
	var scs := CollisionShape2D.new()
	var sr := RectangleShape2D.new()
	sr.size = Vector2(w - 2, 6)
	scs.shape = sr
	scs.position = Vector2(0, -3)
	sensor.add_child(scs)
	add_child(sensor)
	sensor.body_entered.connect(func(b):
		if b.is_in_group("jugador") and t < 0.0 and gone <= 0.0:
			t = 0.0)


func _physics_process(delta: float) -> void:
	if gone > 0.0:
		gone -= delta
		if gone <= 0.0:
			shape.set_deferred("disabled", false)
			body.position = Vector2.ZERO
			body.modulate.a = 0.0
			create_tween().tween_property(body, "modulate:a", 1.0, 0.3)
		return
	if t < 0.0:
		return
	t += delta
	body.position = Vector2(randf_range(-1, 1), randf_range(0, 1)) if t < delay else body.position
	if t >= delay:
		t = -1.0
		gone = respawn
		shape.set_deferred("disabled", true)
		CU.sfx(self, "res://assets/sounds/castle/derrumbe.wav", -6.0)
		Fx.debris(get_parent(), global_position + Vector2(0, 4), debris_color)
		var tw := create_tween().set_parallel()
		tw.tween_property(body, "position:y", 60.0, 0.5).set_ease(Tween.EASE_IN)
		tw.tween_property(body, "modulate:a", 0.0, 0.5)
