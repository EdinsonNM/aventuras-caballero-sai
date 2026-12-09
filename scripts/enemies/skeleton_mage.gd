extends EnemyBase
## Mago esqueleto: no se acerca. Si ve a Sai le lanza orbes verdes y, cuando
## lo golpean o tras unos hechizos, se teletransporta en humo morado.

const ORB := preload("res://scripts/props/magic_orb.gd")
const SND_CAST := preload("res://assets/sounds/castle/hechizo.wav")
const SND_TP := preload("res://assets/sounds/castle/teletransporte.wav")

@export var sight := 150.0
@export var cast_every := 2.2
@export var hop := 72.0  # distancia máxima del teletransporte

var home := Vector2.ZERO
var cd := 1.0
var cast_t := -1.0
var casts := 0
var tp_t := -1.0


func _ready() -> void:
	turns_at_edges = true
	super._ready()
	home = global_position


func ai(delta: float) -> void:
	velocity.x = 0.0
	if tp_t >= 0.0:
		tp_t += delta
		if tp_t > 0.35 and tp_t - delta <= 0.35:
			_jump_spot()
		if tp_t > 0.7:
			tp_t = -1.0
			sprite.modulate.a = 1.0
		return
	var p := get_player()
	if cast_t >= 0.0:
		cast_t += delta
		play_anim("cast")
		if cast_t >= 0.45:
			cast_t = -1.0
			if p:
				_shoot(p)
		return
	play_anim("walk")
	if p == null:
		return
	var d := p.global_position - global_position
	if absf(d.x) < sight and absf(d.y) < 90.0:
		face_towards(p.global_position.x)
		cd -= delta
		if cd <= 0.0:
			cd = cast_every
			cast_t = 0.0
			_sfx(SND_CAST)


func _shoot(p: Node2D) -> void:
	var o := Area2D.new()
	o.set_script(ORB)
	o.global_position = global_position + Vector2(direction * 10, -14)
	get_parent().add_child(o)
	o.launch(p.global_position + Vector2(0, -8) - o.global_position)
	casts += 1
	if casts % 3 == 0:
		teleport()


func teleport() -> void:
	if tp_t >= 0.0 or dead:
		return
	tp_t = 0.0
	play_anim("smoke")
	_sfx(SND_TP)
	Fx.puff(get_parent(), global_position + Vector2(0, -10), Color(0.7, 0.3, 0.9))
	var t := create_tween()
	t.tween_property(sprite, "modulate:a", 0.0, 0.3)
	t.tween_interval(0.1)
	t.tween_property(sprite, "modulate:a", 1.0, 0.25)


## Aparece en otro punto con suelo cerca de su casa.
func _jump_spot() -> void:
	var space := get_world_2d().direct_space_state
	for i in 8:
		var x := home.x + randf_range(-hop, hop)
		if absf(x - global_position.x) < 24.0:
			continue
		var q := PhysicsRayQueryParameters2D.create(Vector2(x, home.y - 40), Vector2(x, home.y + 40))
		q.collision_mask = 1
		var hit := space.intersect_ray(q)
		if hit:
			global_position = hit.position
			break
	Fx.puff(get_parent(), global_position + Vector2(0, -10), Color(0.7, 0.3, 0.9))


func take_damage(amount: int, from_pos: Vector2) -> void:
	cast_t = -1.0
	super.take_damage(amount, from_pos)
	if not dead:
		teleport()


func _sfx(s: AudioStream) -> void:
	var a := AudioStreamPlayer2D.new()
	a.stream = s
	a.volume_db = -6.0
	add_child(a)
	a.play()
	a.finished.connect(a.queue_free)
