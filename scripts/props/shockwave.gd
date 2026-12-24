extends Area2D
## Onda de choque de cristal del Gólem Guardián: recorre el suelo hacia un
## lado y hace daño a Sai si la toca en el suelo. Se esquiva saltando.

const U := preload("res://scripts/props/cave_util.gd")

@export var dir := 1.0
@export var speed := 150.0
## Límites (x global) donde la onda se deshace.
@export var min_x := -INF
@export var max_x := INF
## Colores de los picos: borde, centro, medio y brillo.
@export var tones: Array = [Color("7a3fb8"), Color("b57cf0"), Color("9a5ad8"), Color("f0dcff")]

var art: Node2D
var dust_t := 0.0
var done := false


func _ready() -> void:
	add_to_group("ondas_choque")
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(14, 12)
	cs.shape = r
	cs.position = Vector2(0, -6)
	add_child(cs)
	# Picos de cristal que brotan del suelo.
	art = Node2D.new()
	art.scale.x = dir
	add_child(art)
	for k in [[-7, 8, tones[0]], [-2, 14, tones[1]], [3, 10, tones[2]], [7, 6, tones[0]]]:
		var p := Polygon2D.new()
		var x: float = k[0]
		var h: float = k[1]
		p.polygon = PackedVector2Array([Vector2(x - 2.5, 0), Vector2(x, -h), Vector2(x + 2.5, 0)])
		p.color = k[2]
		art.add_child(p)
		var f := Polygon2D.new()
		f.polygon = PackedVector2Array([Vector2(x - 0.5, -1), Vector2(x, -h + 2), Vector2(x + 1, -1)])
		f.color = tones[3]
		art.add_child(f)
	var glow := U.light(tones[1], 1.1, 0.9)
	glow.position = Vector2(0, -6)
	add_child(glow)
	z_index = 3
	body_entered.connect(_on_body)


func _on_body(body: Node) -> void:
	if done or not body.is_in_group("jugador") or not body.has_method("take_hit"):
		return
	body.take_hit.call_deferred(1, global_position - Vector2(dir * 10, 0))


func _physics_process(delta: float) -> void:
	if done:
		return
	position.x += dir * speed * delta
	art.scale.y = 1.0 + 0.15 * sin(Time.get_ticks_msec() / 40.0)
	dust_t -= delta
	if dust_t <= 0.0:
		dust_t = 0.06
		Fx.dust(get_parent(), position + Vector2(-dir * 6, 0), 2)
	if global_position.x < min_x or global_position.x > max_x:
		done = true
		set_deferred("monitoring", false)
		Fx.debris(get_parent(), position + Vector2(0, -6), tones[1])
		var t := create_tween()
		t.tween_property(self, "modulate:a", 0.0, 0.25)
		t.tween_callback(queue_free)
