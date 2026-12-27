extends Area2D
## Rayo de la tormenta sobre las murallas: avisa con un brillo en el suelo y
## una chispa en el cielo, y luego cae un rayo que daña si Sai está debajo.

const CU := preload("res://scripts/castle/castle_util.gd")

@export var period := 3.6
@export var offset := 0.0
@export var warn_time := 1.0
@export var height := 220.0
## Cae una sola vez, tras el aviso, y desaparece (lo usan los jefes).
@export var once := false

var t := 0.0
var bolt := 0.0
var warn: Polygon2D
var glow: PointLight2D


func _ready() -> void:
	add_to_group("rayos")
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(14, height)
	cs.shape = r
	cs.position = Vector2(0, -height / 2.0)
	add_child(cs)
	warn = Polygon2D.new()
	warn.polygon = PackedVector2Array([Vector2(-10, 0), Vector2(10, 0), Vector2(7, -3), Vector2(-7, -3)])
	warn.color = Color(1.0, 0.95, 0.5, 0.0)
	add_child(warn)
	glow = CU.light(Color(0.8, 0.85, 1.0), 3.0, 0.0)
	glow.position = Vector2(0, -40)
	add_child(glow)
	t = period - 0.15 - warn_time if once else offset
	z_index = 4


func _physics_process(delta: float) -> void:
	t += delta
	var phase := fmod(t, period)
	var strike_at := period - 0.15
	var warning := phase > strike_at - warn_time and phase < strike_at
	warn.color.a = (0.35 + 0.35 * sin(t * 30.0)) if warning else 0.0
	if phase >= strike_at and phase - delta < strike_at:
		bolt = 0.25
		Fx.shake(3.0, 0.2)
		if _on_screen():
			CU.sfx(self, "res://assets/sounds/castle/trueno.wav", -4.0)
		Fx.debris(get_parent(), global_position, Color(1, 1, 0.7))
	if bolt > 0.0:
		bolt -= delta
		glow.energy = 2.5 * bolt / 0.25
		for b in get_overlapping_bodies():
			if b.is_in_group("jugador") and b.has_method("take_hit"):
				b.take_hit(1, global_position + Vector2(0, -30))
		if once and bolt <= 0.0:
			queue_free()
	else:
		glow.energy = 0.0
	queue_redraw()


func _on_screen() -> bool:
	var p := CU.player(self)
	return p != null and absf(p.global_position.x - global_position.x) < 260.0


func _draw() -> void:
	if bolt <= 0.0:
		return
	var a := bolt / 0.25
	var pts := PackedVector2Array([Vector2(0, 0)])
	var y := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = int(t * 10.0)
	while y > -height:
		y -= 14.0
		pts.append(Vector2(rng.randf_range(-6, 6), y))
	draw_polyline(pts, Color(0.7, 0.8, 1.0, 0.6 * a), 5.0)
	draw_polyline(pts, Color(1, 1, 1, a), 2.0)
