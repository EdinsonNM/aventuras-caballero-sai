extends "res://scripts/props/crystal_switch.gd"
## Antorcha apagada de la biblioteca de Morgrath: solo se enciende con la
## onda de luz. Encendida ilumina la sala y activa sus objetivos (puertas).

var flame: CPUParticles2D


func _ready() -> void:
	super._ready()
	sprite.visible = false
	var stand := Polygon2D.new()
	stand.polygon = PackedVector2Array([Vector2(-2, 0), Vector2(2, 0), Vector2(2, -16), Vector2(-2, -16)])
	stand.color = Color("4a3a30")
	add_child(stand)
	var bowl := Polygon2D.new()
	bowl.polygon = PackedVector2Array([Vector2(-6, -16), Vector2(6, -16), Vector2(4, -21), Vector2(-4, -21)])
	bowl.color = Color("8a7a4a")
	add_child(bowl)
	flame = CPUParticles2D.new()
	flame.position = Vector2(0, -22)
	flame.amount = 22
	flame.lifetime = 0.5
	flame.direction = Vector2.UP
	flame.spread = 18.0
	flame.initial_velocity_min = 14.0
	flame.initial_velocity_max = 26.0
	flame.gravity = Vector2.ZERO
	flame.scale_amount_min = 1.5
	flame.scale_amount_max = 3.0
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.95, 0.6))
	g.set_color(1, Color(0.9, 0.25, 0.05, 0.0))
	flame.color_ramp = g
	flame.emitting = false
	add_child(flame)
	glow.color = Color(1.0, 0.6, 0.3)
	glow.energy = 0.0
	glow.position = Vector2(0, -22)


func set_on(v: bool) -> void:
	super.set_on(v)
	sprite.visible = false
	flame.emitting = on
	glow.color = Color(1.0, 0.65, 0.3)
	glow.energy = 1.6 if on else 0.0
	glow.texture_scale = 3.2 if on else 1.0
