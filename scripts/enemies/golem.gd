extends EnemyBase
## Gólem de cristal: lento y duro. Por delante su coraza de cristal para la
## espada; hay que golpearle por la espalda o con la onda de luz. Si Sai se
## acerca de frente, levanta los puños y golpea el suelo.

@export var reach := 44.0
@export var windup_time := 0.6
@export var turn_delay := 0.9

enum { PATROL, WINDUP, SMASH, REST }
var mode := PATROL
var timer := 0.0
var turn_timer := 0.0


func ai(delta: float) -> void:
	timer -= delta
	var p := get_player()
	match mode:
		PATROL:
			if p and absf(p.global_position.y - global_position.y) < 30.0:
				var dx := p.global_position.x - global_position.x
				if absf(dx) < 140.0 and signf(dx) != direction:
					# Se gira despacio: da tiempo a ponerse a su espalda.
					turn_timer += delta
					if turn_timer > turn_delay:
						turn_timer = 0.0
						set_direction(-direction)
				else:
					turn_timer = 0.0
				if absf(dx) < reach and signf(dx) == direction:
					mode = WINDUP
					timer = windup_time
					velocity.x = 0.0
					play_anim("windup")
					return
			patrol()
		WINDUP:
			velocity.x = 0.0
			if timer <= 0.0:
				mode = SMASH
				timer = 0.45
				play_anim("smash")
				Fx.shake(3.0, 0.2)
				Fx.dust(get_parent(), global_position + Vector2(direction * 16, 0), 8)
				if p and absf(p.global_position.y - global_position.y) < 30.0:
					var dx2 := p.global_position.x - global_position.x
					if signf(dx2) == direction and absf(dx2) < reach + 6.0 and p.has_method("take_hit"):
						p.take_hit(1, global_position)
		SMASH:
			velocity.x = 0.0
			if timer <= 0.0:
				mode = REST
				timer = 0.7
				play_anim("idle")
		REST:
			velocity.x = 0.0
			if timer <= 0.0:
				mode = PATROL


## Golpe de espada: rebota si viene de frente.
func take_damage(amount: int, from_pos: Vector2) -> void:
	if dead:
		return
	if signf(from_pos.x - global_position.x) == direction:
		Fx.hit_spark(get_parent(), global_position + Vector2(direction * 12, -16))
		Fx.flash(sprite)
		return
	super.take_damage(amount, from_pos)
	velocity.x *= 0.3


## La onda de luz atraviesa el cristal.
func take_light(amount: int, from_pos: Vector2) -> void:
	super.take_damage(amount, from_pos)
	velocity.x *= 0.3
