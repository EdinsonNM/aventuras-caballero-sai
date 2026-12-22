extends EnemyBase
## Esqueleto de Morgrath: patrulla y, si Sai está delante, prepara y lanza
## un tajo con su espada oxidada.

@export var sight := 44.0

@onready var attack_box: Area2D = $AttackBox
var attack_t := -1.0
var _attack_box_x := 0.0


func _ready() -> void:
	super._ready()
	attack_box.collision_layer = 0
	attack_box.collision_mask = 2
	_attack_box_x = absf(attack_box.position.x)
	attack_box.monitoring = false
	set_direction(direction)


func set_direction(d: int) -> void:
	super.set_direction(d)
	if attack_box:
		attack_box.position.x = _attack_box_x * direction


func ai(delta: float) -> void:
	if attack_t >= 0.0:
		attack_t += delta
		velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
		if attack_t < 0.4:
			sprite.play("windup")
		elif attack_t < 0.65:
			if sprite.animation != "slash":
				sprite.play("slash")
				velocity.x = direction * 90.0
				attack_box.monitoring = true
			for b in attack_box.get_overlapping_bodies():
				if b.has_method("take_hit"):
					b.take_hit(1, global_position)
		else:
			attack_box.monitoring = false
			attack_t = -1.0
		return
	var p := get_player()
	if p and absf(p.global_position.y - global_position.y) < 20.0:
		var dx := p.global_position.x - global_position.x
		if absf(dx) < sight:
			face_towards(p.global_position.x)
			attack_t = 0.0
			return
	patrol()


func take_damage(amount: int, from_pos: Vector2) -> void:
	attack_t = -1.0
	if attack_box:
		attack_box.set_deferred("monitoring", false)
	super.take_damage(amount, from_pos)
