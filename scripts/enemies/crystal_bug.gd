extends EnemyBase
## Bicho de cristal: camina despacio; si ve a Sai a su altura se enrolla en
## una bola de cristal y rueda hacia él. Rodando pincha (no se puede pisar).

@export var sight := 110.0
@export var roll_speed := 150.0
@export var roll_time := 1.4

enum { WALK, CURL, ROLL, REST }
var mode := WALK
var timer := 0.0


func ai(delta: float) -> void:
	timer -= delta
	match mode:
		WALK:
			stompable = true
			sprite.rotation = 0.0
			var p := get_player()
			if p and absf(p.global_position.y - global_position.y) < 18.0 and absf(p.global_position.x - global_position.x) < sight:
				face_towards(p.global_position.x)
				mode = CURL
				timer = 0.35
				velocity.x = 0.0
				play_anim("curl")
				return
			patrol()
		CURL:
			velocity.x = 0.0
			if timer <= 0.0:
				mode = ROLL
				timer = roll_time
				stompable = false
				play_anim("ball")
		ROLL:
			velocity.x = direction * roll_speed
			sprite.rotation += direction * delta * 14.0
			if is_on_wall() or timer <= 0.0:
				mode = REST
				timer = 0.6
				sprite.rotation = 0.0
				play_anim("curl")
		REST:
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			if timer <= 0.0:
				mode = WALK
