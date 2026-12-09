extends Node2D
## Liana colgando de una rama: si Sai la toca en el aire se agarra y se
## balancea (izquierda/derecha para impulsarse) y se suelta con salto.

@export var length := 72.0

var attached: Node2D = null
var angle := 0.0
var sway := 0.0
var line: Line2D
var leaves: Array = []


func _ready() -> void:
	add_to_group("lianas")
	line = Line2D.new()
	line.width = 2.0
	line.default_color = Color("4f6b3a")
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	add_child(line)
	var knot := Polygon2D.new()
	knot.polygon = PackedVector2Array([Vector2(-4, -2), Vector2(4, -2), Vector2(3, 2), Vector2(-3, 2)])
	knot.color = Color("3b2d2a")
	add_child(knot)
	for i in 5:
		var l := Polygon2D.new()
		l.polygon = PackedVector2Array([Vector2(0, 0), Vector2(3, -1), Vector2(4, 1), Vector2(1, 2)])
		l.color = Color("6f8f45") if i % 2 == 0 else Color("587a38")
		add_child(l)
		leaves.append(l)
	sway = randf() * TAU


func _physics_process(delta: float) -> void:
	sway += delta
	if attached:
		var d := attached.global_position - global_position
		angle = atan2(d.x, d.y)
	else:
		angle = sin(sway * 1.3) * 0.08
		_try_grab()
	var dir := Vector2(sin(angle), cos(angle))
	var pts := PackedVector2Array()
	var n := 8
	for i in n + 1:
		var k := float(i) / n
		var bend := 0.0 if attached else sin(sway * 2.0 + k * 3.0) * 1.5 * k
		pts.append(dir * length * k + Vector2(bend, 0))
	line.points = pts
	for i in leaves.size():
		var k := 0.2 + 0.18 * i
		var l: Polygon2D = leaves[i]
		l.position = dir * length * k
		l.scale.x = -1.0 if i % 2 == 0 else 1.0


func _try_grab() -> void:
	var p := get_tree().get_first_node_in_group("jugador") as Node2D
	if p == null or not p.has_method("grab_vine") or not p.can_grab_vine():
		return
	var local := p.global_position - global_position
	if local.y < length * 0.3 or local.y > length + 14.0:
		return
	if absf(local.x) > 12.0:
		return
	p.grab_vine(self)


func release() -> void:
	attached = null
