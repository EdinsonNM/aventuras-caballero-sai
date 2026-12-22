extends EnemyBase
## Lobo sombrío: patrulla y, si ve a Sai a su altura, se agacha un instante
## y embiste en línea recta. Después descansa un momento.

@export var sight := 170.0
@export var charge_speed := 190.0
@export var windup_time := 0.45
@export var charge_time := 1.0
@export var rest_time := 0.8

enum { PATROL, WINDUP, CHARGE, REST }
var mode := PATROL
var timer := 0.0


func ai(delta: float) -> void:
	timer -= delta
	match mode:
		PATROL:
			var p := get_player()
			if p and absf(p.global_position.y - global_position.y) < 24.0 and absf(p.global_position.x - global_position.x) < sight:
				face_towards(p.global_position.x)
				mode = WINDUP
				timer = windup_time
				velocity.x = 0.0
				play_anim("windup")
				return
			patrol()
		WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			if timer <= 0.0:
				mode = CHARGE
				timer = charge_time
				play_anim("lunge")
				Fx.dust(get_parent(), global_position, 5)
		CHARGE:
			if should_turn():
				_rest()
				return
			velocity.x = direction * charge_speed
			if timer < charge_time - 0.25:
				play_anim("run")
			if timer <= 0.0:
				_rest()
		REST:
			velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
			play_anim("idle")
			if timer <= 0.0:
				mode = PATROL


func _rest() -> void:
	mode = REST
	timer = rest_time
	velocity.x = 0.0


func take_damage(amount: int, from_pos: Vector2) -> void:
	super.take_damage(amount, from_pos)
	if not dead and mode == WINDUP:
		_rest()
