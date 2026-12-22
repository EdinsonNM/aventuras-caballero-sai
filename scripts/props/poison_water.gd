extends Area2D
## Agua venenosa del pantano: quema a Sai al tocarla (le quita un corazón) y
## lo lanza hacia arriba para que pueda salir. Burbujea.

@export var size := Vector2(64, 12)
@export var damage := 1
@export var bounce := -340.0
## Color de las burbujas (verde en el pantano, violeta en el ácido de la cueva).
@export var bubble_color := Color(0.75, 1.0, 0.35, 0.9)

var cooldown := 0.0


func _ready() -> void:
	add_to_group("veneno")
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	cs.shape = r
	cs.position = Vector2(0, size.y / 2.0)
	add_child(cs)
	var bubbles := CPUParticles2D.new()
	bubbles.amount = maxi(4, int(size.x / 10.0))
	bubbles.lifetime = 1.1
	var img := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	img.fill(bubble_color)
	bubbles.texture = ImageTexture.create_from_image(img)
	bubbles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	bubbles.emission_rect_extents = Vector2(size.x / 2.0 - 2.0, 1)
	bubbles.position = Vector2(0, 4)
	bubbles.direction = Vector2(0, -1)
	bubbles.spread = 15.0
	bubbles.gravity = Vector2(0, -6)
	bubbles.initial_velocity_min = 6.0
	bubbles.initial_velocity_max = 14.0
	bubbles.scale_amount_min = 0.6
	bubbles.scale_amount_max = 1.3
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	bubbles.color_ramp = g
	bubbles.preprocess = 1.0
	bubbles.z_index = 2
	add_child(bubbles)


func _physics_process(delta: float) -> void:
	cooldown = maxf(0.0, cooldown - delta)
	for body in get_overlapping_bodies():
		if not body.is_in_group("jugador"):
			continue
		if cooldown <= 0.0 and body.has_method("take_hit"):
			cooldown = 0.6
			body.take_hit(damage, body.global_position + Vector2(0, 20))
			Fx.puff(get_parent(), get_parent().to_local(body.global_position) + Vector2(0, 6), bubble_color)
		if "velocity" in body and body.velocity.y > bounce * 0.5:
			body.velocity.y = bounce
