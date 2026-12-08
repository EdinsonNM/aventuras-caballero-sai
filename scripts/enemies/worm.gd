extends EnemyBase
## Gusano de roca: espera bajo tierra (solo se ve un montoncito de piedras).
## Cuando Sai se acerca sale de golpe, muerde y vuelve a esconderse. Solo
## se le puede dañar cuando está fuera.

@export var sense := 64.0
@export var out_time := 1.3
@export var cooldown := 1.4

enum { HIDDEN, RISE, OUT, SINK }
var mode := HIDDEN
var timer := 0.0


func _ready() -> void:
	stompable = false
	turns_at_edges = false
	super._ready()
	_hide()


func ai(delta: float) -> void:
	timer -= delta
	velocity.x = 0.0
	var p := get_player()
	match mode:
		HIDDEN:
			if timer <= 0.0 and p and absf(p.global_position.x - global_position.x) < sense and absf(p.global_position.y - global_position.y) < 40.0:
				face_towards(p.global_position.x)
				mode = RISE
				timer = 0.35
				sprite.frame = 1
				play_anim("rise")
				Fx.dust(get_parent(), global_position, 6)
				Fx.shake(1.5, 0.15)
		RISE:
			if timer <= 0.0:
				mode = OUT
				timer = out_time
				collision_layer = 4
				hitbox.monitoring = true
				play_anim("bite")
		OUT:
			if p:
				face_towards(p.global_position.x)
			if timer <= 0.0:
				mode = SINK
				timer = 0.3
				play_anim("sink")
		SINK:
			if timer <= 0.0:
				_hide()


func _hide() -> void:
	mode = HIDDEN
	timer = cooldown
	collision_layer = 0
	hitbox.monitoring = false
	play_anim("hidden")


func _check_player_contact() -> void:
	if mode == OUT:
		super._check_player_contact()
