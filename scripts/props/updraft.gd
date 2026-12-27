extends Node2D
## Respiradero de una azotea: el aire caliente que sale levanta a Sai hasta el
## techo de al lado. Sopla siempre. El origen va a los pies.

const CU := preload("res://scripts/castle/castle_util.gd")
const TEX := preload("res://assets/sprites/roofs/vent.png")

@export var height := 170.0
@export var lift := 210.0

var steam: CPUParticles2D
var area: Area2D


func _ready() -> void:
	add_to_group("respiraderos")
	var s := Sprite2D.new()
	s.texture = TEX
	s.position = Vector2(0, -TEX.get_height() / 2.0 + 1.0)
	add_child(s)
	area = Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(38, height)
	cs.shape = r
	cs.position = Vector2(0, -height / 2.0)
	area.add_child(cs)
	add_child(area)
	steam = CPUParticles2D.new()
	steam.amount = 46
	steam.lifetime = 1.0
	steam.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	steam.emission_rect_extents = Vector2(14, 1)
	steam.position = Vector2(0, -26)
	steam.direction = Vector2.UP
	steam.spread = 5.0
	steam.gravity = Vector2.ZERO
	steam.initial_velocity_min = height * 0.7
	steam.initial_velocity_max = height * 0.95
	steam.scale_amount_min = 2.0
	steam.scale_amount_max = 5.0
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.86, 0.7, 0.55))
	g.set_color(1, Color(0.85, 0.9, 1.0, 0.0))
	steam.color_ramp = g
	steam.preprocess = 1.0
	steam.z_index = 3
	add_child(steam)
	var glow := CU.light(Color(1.0, 0.6, 0.3), 1.6, 0.6)
	glow.position = Vector2(0, -28)
	add_child(glow)


func _physics_process(delta: float) -> void:
	for b in area.get_overlapping_bodies():
		if b.is_in_group("jugador") and b.state in [b.State.NORMAL, b.State.ATTACK]:
			b.velocity.y = move_toward(b.velocity.y, -lift, 2600.0 * delta)
			b.used_double_jump = false
			b.air_dash_used = false
			b.jump_cut_done = true
