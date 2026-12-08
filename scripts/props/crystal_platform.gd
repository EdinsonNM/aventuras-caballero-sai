extends StaticBody2D
## Plataforma de cristal (se puede atravesar desde abajo).
##   mode "rhythm": aparece y desaparece con un ritmo fijo (con aviso).
##   mode "switch": está apagada hasta que un interruptor la enciende.

@export var mode := "rhythm"
@export var tiles := 2
@export var period := 2.6
@export var on_time := 1.5
@export var offset := 0.0

var solid := true
var t := 0.0
var shape: CollisionShape2D
var art: Node2D
var glow: PointLight2D


func _ready() -> void:
	add_to_group("plataformas_cristal")
	collision_layer = 1
	collision_mask = 0
	var w := tiles * 16.0
	shape = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(w, 6)
	shape.shape = r
	shape.position = Vector2(0, 3)
	shape.one_way_collision = true
	add_child(shape)
	art = Node2D.new()
	add_child(art)
	_draw_slab(w)
	glow = preload("res://scripts/props/cave_util.gd").light(Color(0.85, 0.5, 1.0), 0.4 + tiles * 0.35, 0.7)
	glow.position = Vector2(0, 2)
	add_child(glow)
	t = offset
	if mode == "switch":
		_set_solid(false, false)


## Losa de cristal violeta con facetas claras, dibujada en píxeles.
func _draw_slab(w: float) -> void:
	var h := w / 2.0
	var body := Polygon2D.new()
	body.polygon = PackedVector2Array([Vector2(-h, 0), Vector2(h, 0), Vector2(h - 2, 5), Vector2(h * 0.4, 8),
		Vector2(0, 6), Vector2(-h * 0.45, 9), Vector2(-h + 2, 5)])
	body.color = Color("7a3fb8")
	art.add_child(body)
	var top := Polygon2D.new()
	top.polygon = PackedVector2Array([Vector2(-h, 0), Vector2(h, 0), Vector2(h - 1, 2), Vector2(-h + 1, 2)])
	top.color = Color("e0b8ff")
	art.add_child(top)
	var k := 0
	var x := -h + 3.0
	while x < h - 3.0:
		var f := Polygon2D.new()
		f.polygon = PackedVector2Array([Vector2(x, 2), Vector2(x + 3, 2), Vector2(x + 1, 6)])
		f.color = Color("b57cf0") if k % 2 == 0 else Color("5a2a90")
		art.add_child(f)
		x += 5.0
		k += 1


func set_active(v: bool) -> void:
	if mode == "switch":
		_set_solid(v, true)


func _set_solid(v: bool, fx: bool) -> void:
	if v == solid:
		return
	solid = v
	shape.set_deferred("disabled", not v)
	art.modulate.a = 1.0 if v else 0.18
	glow.energy = 0.7 if v else 0.15
	if fx and v:
		Fx.puff(get_parent(), position, Color(0.85, 0.6, 1.0))


func _physics_process(delta: float) -> void:
	if mode != "rhythm":
		return
	t = fmod(t + delta, period)
	var want := t < on_time
	_set_solid(want, false)
	# Parpadeo de aviso antes de desaparecer.
	if want and t > on_time - 0.45:
		art.modulate.a = 0.55 if int(t * 16.0) % 2 == 0 else 1.0
	elif want:
		art.modulate.a = 1.0
	elif t > period - 0.35:
		art.modulate.a = 0.45  # a punto de volver
	else:
		art.modulate.a = 0.18
