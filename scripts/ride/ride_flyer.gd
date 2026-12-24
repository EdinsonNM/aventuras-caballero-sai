extends EnemyBase
## Enemigo volador del camino a caballo. Aparece cuando Sai se acerca
## galopando y desaparece si queda atrás.
##   "cruza":  viene de frente ondulando a la altura de Sai.
##   "acecha": vuela delante de él un momento y luego se lanza en picado.

const SND_DIVE := preload("res://assets/sounds/castle/picado.wav")
const WAKE := 330.0
const LEFT_BEHIND := 170.0

@export_enum("cruza", "acecha") var pattern := "cruza"
@export var amplitude := 7.0
## Cuánto tiempo vuela delante de Sai antes de lanzarse.
@export var aim_time := 1.0
@export var dive_speed := 150.0

enum { ASLEEP, CROSS, FOLLOW, DIVE }
var mode := ASLEEP
var home := Vector2.ZERO
var timer := 0.0


func _ready() -> void:
	uses_gravity = false
	turns_at_edges = false
	super._ready()
	collision_mask = 0  # atraviesa el terreno: nunca se queda enganchado
	home = global_position
	visible = false
	hitbox.monitoring = false
	collision_layer = 0
	play_anim("walk")


func ai(delta: float) -> void:
	var p := get_player()
	if p == null:
		return
	var dx := global_position.x - p.global_position.x
	timer += delta
	match mode:
		ASLEEP:
			velocity = Vector2.ZERO
			if p.is_riding() and dx < WAKE and dx > 0.0:
				_wake()
		CROSS:
			velocity = Vector2(-speed, cos(timer * 5.0) * amplitude * 5.0)
		FOLLOW:
			var target := p.global_position + Vector2(125, -78 + sin(timer * 6.0) * 5.0)
			velocity = Vector2(p.velocity.x, 0) + (target - global_position) * 4.0
			if timer > aim_time and absf(target.x - global_position.x) < 25.0:
				mode = DIVE
				timer = 0.0
				play_anim("dive")
				Fx.flash(sprite, Color(3, 1.2, 1.2), 0.25)
				_dive_sound()
		DIVE:
			# Baja hacia Sai; cuando llega a su altura sigue recto.
			var to := p.global_position + Vector2(0, -20) - global_position
			velocity.x = p.velocity.x - dive_speed
			velocity.y = clampf(to.y * 3.0, -dive_speed, dive_speed) if to.x < -10.0 else 0.0
	if mode != ASLEEP and dx < -LEFT_BEHIND:
		queue_free()


func _check_player_contact() -> void:
	if mode != ASLEEP:
		super._check_player_contact()


func _wake() -> void:
	mode = CROSS if pattern == "cruza" else FOLLOW
	timer = 0.0
	visible = true
	hitbox.monitoring = true
	collision_layer = 4
	set_direction(-1)


func _dive_sound() -> void:
	var a := AudioStreamPlayer2D.new()
	a.stream = SND_DIVE
	a.volume_db = -5.0
	add_child(a)
	a.play()
	a.finished.connect(a.queue_free)
