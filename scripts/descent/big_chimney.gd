extends StaticBody2D
## La chimenea grande del final: Sai se mete por arriba, desaparece detrás de la
## pared de delante y termina la bajada. El origen es la esquina superior
## izquierda del dibujo.

const CU := preload("res://scripts/castle/castle_util.gd")
const BACK := preload("res://assets/sprites/factory/chimney_back.png")
const FRONT := preload("res://assets/sprites/factory/chimney.png")
const RIM_Y := 10.0
const RIM := 14.0
const DEPTH := 200.0

var inside := false


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	var size := FRONT.get_size()
	for s in [[BACK, 0], [FRONT, 7]]:
		var spr := Sprite2D.new()
		spr.texture = s[0]
		spr.centered = false
		spr.z_index = s[1]
		add_child(spr)
	_box(Rect2(3, RIM_Y, RIM, size.y))
	_box(Rect2(size.x - 3 - RIM, RIM_Y, RIM, size.y))
	_box(Rect2(3, RIM_Y + DEPTH, size.x - 6, 20))
	var mouth := Area2D.new()
	mouth.collision_layer = 0
	mouth.collision_mask = 2
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(size.x - 2.0 * RIM - 8.0, 60)
	cs.shape = r
	cs.position = Vector2(size.x / 2.0, RIM_Y + 52.0)
	mouth.add_child(cs)
	add_child(mouth)
	mouth.body_entered.connect(_on_body)
	var smoke := CPUParticles2D.new()
	smoke.amount = 14
	smoke.lifetime = 2.6
	smoke.preprocess = 2.6
	smoke.position = Vector2(size.x / 2.0, 10)
	smoke.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	smoke.emission_rect_extents = Vector2(20, 1)
	smoke.direction = Vector2.UP
	smoke.spread = 14.0
	smoke.gravity = Vector2(6, -6)
	smoke.initial_velocity_min = 14.0
	smoke.initial_velocity_max = 26.0
	smoke.scale_amount_min = 4.0
	smoke.scale_amount_max = 9.0
	var g := Gradient.new()
	g.set_color(0, Color(0.32, 0.26, 0.32, 0.55))
	g.set_color(1, Color(0.45, 0.38, 0.42, 0.0))
	smoke.color_ramp = g
	add_child(smoke)


func _box(at: Rect2) -> void:
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = at.size
	cs.shape = r
	cs.position = at.get_center()
	add_child(cs)


func _on_body(body: Node2D) -> void:
	if inside or not body.is_in_group("jugador") or body.state == body.State.DEAD:
		return
	inside = true
	# Ya no puede salir de un salto: sigue cayendo mientras se oscurece.
	body.auto_walk = 0.001
	CU.sfx(self, "res://assets/sounds/viento.wav", -4.0, 0.7)
	for k in 4:
		Fx.puff(get_parent(), position + Vector2(24 + k * 15, RIM_Y), Color(0.25, 0.2, 0.25, 0.9))
	await get_tree().create_timer(0.35, false).timeout
	await Fx.fade_black(self, 0.0, 1.0, 0.8).finished
	GameManager.complete_level()
