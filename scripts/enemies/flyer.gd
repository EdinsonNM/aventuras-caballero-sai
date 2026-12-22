extends EnemyBase
## Murciélago: flota oscilando y se lanza contra Sai si se acerca.

@export var amplitude := 10.0
@export var patrol_range := 48.0
@export var sight := 90.0
@export var swoop_speed := 70.0

var home := Vector2.ZERO
var t := 0.0


func _ready() -> void:
	uses_gravity = false
	turns_at_edges = false
	super._ready()
	home = global_position
	t = randf() * TAU


func ai(delta: float) -> void:
	t += delta
	play_anim("walk")
	var p := get_player()
	var target: Vector2
	if p and p.global_position.distance_to(global_position) < sight and p.global_position.distance_to(home) < sight * 1.6:
		target = p.global_position + Vector2(0, -6)
		velocity = (target - global_position).normalized() * swoop_speed
		face_towards(target.x)
		return
	# Patrulla en ocho alrededor de su casa.
	target = home + Vector2(sin(t * 0.8) * patrol_range, sin(t * 2.4) * amplitude)
	velocity = (target - global_position) * 3.0
	set_direction(1 if velocity.x >= 0.0 else -1)
