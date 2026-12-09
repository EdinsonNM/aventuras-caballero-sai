extends Area2D
## Sierra de las mazmorras: va y viene por un riel en el suelo girando.

const CU := preload("res://scripts/castle/castle_util.gd")

@export var travel := 160.0
@export var speed := 70.0
@export var radius := 9.0
@export var offset := 0.0

var start := Vector2.ZERO
var t := 0.0
var angle := 0.0
var snd_cd := 0.0


func _ready() -> void:
	add_to_group("sierras")
	collision_layer = 0
	collision_mask = 2
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = radius - 2.0
	cs.shape = c
	add_child(cs)
	start = position
	t = offset
	z_index = 2
	body_entered.connect(func(b):
		if b.is_in_group("jugador") and b.has_method("take_hit"):
			b.take_hit(1, global_position))


func _physics_process(delta: float) -> void:
	t += delta
	var span := travel / speed
	var k := fmod(t, span * 2.0) / span
	position.x = start.x + (k if k <= 1.0 else 2.0 - k) * travel
	angle += delta * 14.0
	snd_cd -= delta
	var p := CU.player(self)
	if snd_cd <= 0.0 and p and p.global_position.distance_to(global_position) < 120.0:
		snd_cd = 0.5
		CU.sfx(self, "res://assets/sounds/castle/sierra.wav", -14.0)
	for b in get_overlapping_bodies():
		if b.is_in_group("jugador") and b.has_method("take_hit"):
			b.take_hit(1, global_position)
	queue_redraw()


func _draw() -> void:
	# Riel (relativo al inicio).
	var x0 := start.x - position.x
	draw_line(Vector2(x0 - 4, radius - 1), Vector2(x0 + travel + 4, radius - 1), Color("26232c"), 3.0)
	var pts := PackedVector2Array()
	for i in 24:
		var a := angle + TAU * i / 24.0
		var rr := radius if i % 2 == 0 else radius - 3.0
		pts.append(Vector2(cos(a), sin(a)) * rr)
	draw_colored_polygon(pts, Color("b8bcc8"))
	draw_circle(Vector2.ZERO, radius - 4.0, Color("7a7e8c"))
	draw_circle(Vector2.ZERO, 2.0, Color("2a2a33"))
