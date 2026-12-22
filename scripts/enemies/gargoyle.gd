extends EnemyBase
## Gárgola de piedra: duerme quieta como estatua en lo alto. Cuando Sai pasa
## cerca despierta, sube un poco y se lanza en picado hacia donde estaba;
## luego vuelve a subir y repite. Dormida, la espada rebota en la piedra.

const SND_DIVE := preload("res://assets/sounds/castle/picado.wav")

@export var wake_range := 90.0
@export var dive_speed := 170.0

enum { PERCH, RISE, AIM, DIVE, RETURN }
var mode := PERCH
var home := Vector2.ZERO
var timer := 0.0
var target := Vector2.ZERO


func _ready() -> void:
	uses_gravity = false
	turns_at_edges = false
	super._ready()
	home = global_position
	play_anim("perch")


func ai(delta: float) -> void:
	var p := get_player()
	timer += delta
	match mode:
		PERCH:
			velocity = Vector2.ZERO
			play_anim("perch")
			if p and p.global_position.distance_to(global_position) < wake_range:
				_go(RISE)
				Fx.dust(get_parent(), global_position, 6)
		RISE:
			play_anim("walk")
			velocity = Vector2(0, -60)
			if timer > 0.5:
				_go(AIM)
		AIM:
			play_anim("walk")
			velocity = velocity * 0.85
			if p:
				face_towards(p.global_position.x)
			if timer > 0.45 and p:
				target = p.global_position + Vector2(0, -4)
				_go(DIVE)
				var a := AudioStreamPlayer2D.new()
				a.stream = SND_DIVE
				a.volume_db = -4.0
				add_child(a)
				a.play()
				a.finished.connect(a.queue_free)
		DIVE:
			play_anim("dive")
			velocity = (target - global_position).normalized() * dive_speed
			if global_position.distance_to(target) < 6.0 or timer > 1.4 or is_on_floor() or is_on_wall():
				_go(RETURN)
		RETURN:
			play_anim("walk")
			var up := home + Vector2(sin(timer) * 20.0, 0)
			velocity = (up - global_position).normalized() * 70.0
			if global_position.distance_to(up) < 8.0 or timer > 2.5:
				_go(AIM)


func _go(m: int) -> void:
	mode = m
	timer = 0.0


func take_damage(amount: int, from_pos: Vector2) -> void:
	if mode == PERCH and amount <= 1:
		Fx.hit_spark(get_parent(), global_position + Vector2(0, -10))
		_go(RISE)  # la despierta
		return
	super.take_damage(amount, from_pos)
	if not dead:
		_go(RETURN)
