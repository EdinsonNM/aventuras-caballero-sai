extends EnemyBase
## Fuego fatuo: llama verde que flota y se acerca despacio a Sai. No se
## puede pisar (quema): hay que golpearlo con la espada.

@export var sight := 150.0
@export var drift_speed := 32.0
@export var leash := 220.0

var home := Vector2.ZERO
var t := 0.0


func _ready() -> void:
	uses_gravity = false
	turns_at_edges = false
	stompable = false
	super._ready()
	home = global_position
	t = randf() * TAU
	var light := PointLight2D.new()
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	light.texture = tex
	light.color = Color(0.55, 1.0, 0.4)
	light.energy = 0.9
	light.texture_scale = 1.2
	light.position = Vector2(0, -7)
	add_child(light)


func ai(delta: float) -> void:
	t += delta
	play_anim("walk")
	var bob := Vector2(sin(t * 1.3) * 10.0, sin(t * 3.1) * 4.0)
	var p := get_player()
	if p and p.global_position.distance_to(global_position) < sight and p.global_position.distance_to(home) < leash:
		var target := p.global_position + Vector2(0, -10) + bob * 0.3
		velocity = (target - global_position).normalized() * drift_speed
	else:
		velocity = (home + bob - global_position) * 2.0
	set_direction(1 if velocity.x >= 0.0 else -1)
