extends Area2D
## Rejilla de fuego en el suelo o en la pared: echa una llamarada con ritmo.
## Antes de salir humea para avisar.

const CU := preload("res://scripts/castle/castle_util.gd")

@export var dir := Vector2.UP
@export var length := 48.0
@export var period := 2.8
@export var on_time := 1.0
@export var offset := 0.0

var t := 0.0
var shape: CollisionShape2D
var glow: PointLight2D
var fire: CPUParticles2D
var was_on := false


func _ready() -> void:
	add_to_group("fuegos")
	collision_layer = 0
	collision_mask = 2
	shape = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(10, length) if dir.y != 0.0 else Vector2(length, 10)
	shape.shape = r
	shape.position = dir * length / 2.0
	add_child(shape)
	var grate := Polygon2D.new()
	var side := Vector2(dir.y, dir.x).abs()
	grate.polygon = PackedVector2Array([-side * 7, side * 7, side * 7 + dir * 3, -side * 7 + dir * 3])
	grate.color = Color("3a3440")
	add_child(grate)
	fire = CPUParticles2D.new()
	fire.amount = 40
	fire.lifetime = 0.45
	fire.direction = dir
	fire.spread = 10.0
	fire.initial_velocity_min = length * 1.8
	fire.initial_velocity_max = length * 2.3
	fire.gravity = Vector2.ZERO
	fire.scale_amount_min = 2.0
	fire.scale_amount_max = 4.0
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.95, 0.5))
	g.set_color(1, Color(0.9, 0.2, 0.05, 0.0))
	g.add_point(0.4, Color(1.0, 0.55, 0.1))
	fire.color_ramp = g
	fire.emitting = false
	add_child(fire)
	glow = CU.light(Color(1.0, 0.55, 0.2), 2.0, 0.0)
	glow.position = dir * length * 0.4
	add_child(glow)
	t = offset
	z_index = 3


func _physics_process(delta: float) -> void:
	t += delta
	var phase := fmod(t, period)
	var on := phase < on_time
	var warn := phase > period - 0.6
	shape.set_deferred("disabled", not on)
	fire.emitting = on
	glow.energy = 1.3 if on else (0.3 if warn else 0.0)
	if warn and int(t * 12.0) % 3 == 0:
		Fx.dust(get_parent(), global_position + dir * 4.0, 1)
	if on and not was_on:
		var p := CU.player(self)
		if p and p.global_position.distance_to(global_position) < 200.0:
			CU.sfx(self, "res://assets/sounds/castle/llamarada.wav", -10.0)
	was_on = on
	if on:
		for b in get_overlapping_bodies():
			if b.is_in_group("jugador") and b.has_method("take_hit"):
				b.take_hit(1, global_position)
