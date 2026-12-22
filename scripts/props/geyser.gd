extends Area2D
## Géiser de cristal: borbotea, avisa y lanza a Sai muy alto.
## Con idle_time 0 sopla sin parar.

const U := preload("res://scripts/props/cave_util.gd")

@export var launch := -560.0
@export var idle_time := 1.6
@export var erupt_time := 1.2
@export var offset := 0.0
@export var height := 96.0

var t := 0.0
var sprite: Sprite2D
var jet: CPUParticles2D
var glow: PointLight2D
var erupting := false


func _ready() -> void:
	add_to_group("geiseres")
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(18, height)
	cs.shape = r
	cs.position = Vector2(0, -height / 2.0)
	add_child(cs)
	sprite = U.strip_sprite(U.GEYSER_DOOR, 50, 6, 0)
	add_child(sprite)
	jet = CPUParticles2D.new()
	jet.amount = 40
	jet.lifetime = 0.55
	var img := Image.create(3, 3, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 0.75, 1, 1))
	jet.texture = ImageTexture.create_from_image(img)
	jet.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	jet.emission_rect_extents = Vector2(4, 1)
	jet.position = Vector2(0, -20)
	jet.direction = Vector2(0, -1)
	jet.spread = 6.0
	jet.gravity = Vector2(0, 120)
	jet.initial_velocity_min = height * 1.6
	jet.initial_velocity_max = height * 2.0
	jet.scale_amount_min = 0.8
	jet.scale_amount_max = 1.8
	var g := Gradient.new()
	g.set_color(0, Color(1, 0.9, 1, 1))
	g.set_color(1, Color(0.8, 0.3, 1, 0))
	jet.color_ramp = g
	jet.emitting = false
	jet.z_index = 3
	add_child(jet)
	glow = U.light(Color(0.95, 0.5, 1.0), 1.4, 0.4)
	glow.position = Vector2(0, -16)
	add_child(glow)
	t = offset


func _physics_process(delta: float) -> void:
	var cycle := idle_time + erupt_time
	if idle_time <= 0.0:
		erupting = true
	else:
		t = fmod(t + delta, cycle)
		erupting = t >= idle_time
	var warn := not erupting and t > idle_time - 0.55
	var anim := int(Time.get_ticks_msec() / 90) % 2
	if erupting:
		sprite.frame = 2 + anim
	elif warn:
		sprite.frame = 1
	else:
		sprite.frame = 0
	if erupting != jet.emitting:
		jet.emitting = erupting
		if erupting:
			U.sfx(self, "res://assets/sounds/explosion.wav", 2.2, -18.0)
	glow.energy = 1.3 if erupting else (0.8 if warn else 0.4)
	if not erupting:
		return
	for body in get_overlapping_bodies():
		if body.is_in_group("jugador") and "velocity" in body:
			if body.velocity.y > launch * 0.6:
				body.velocity.y = launch
				body.set("used_double_jump", false)
				body.set("air_dash_used", false)
				Fx.puff(get_parent(), body.position + Vector2(0, 8), Color(1, 0.7, 1))
