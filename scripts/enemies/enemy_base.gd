class_name EnemyBase
extends CharacterBody2D
## Base común de los enemigos: física con gravedad, patrulla que gira en
## paredes y bordes, vida, daño con parpadeo y retroceso, muerte animada y
## daño por contacto a Sai (o pisotón si Sai cae encima).

signal died

@export var max_hp := 1
@export var speed := 30.0
@export var contact_damage := 1
@export var uses_gravity := true
@export var turns_at_edges := true
@export var stompable := true
## true si el dibujo original mira a la derecha.
@export var sprite_faces_right := true
@export var start_direction := -1

var hp := 1
var direction := -1
var dead := false
var hurt_time := 0.0
var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity")

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var wall_ray: RayCast2D = get_node_or_null("WallRay")
@onready var floor_ray: RayCast2D = get_node_or_null("FloorRay")
@onready var hitbox: Area2D = $Hitbox

var _wall_ray_x := 0.0
var _floor_ray_x := 0.0


func _ready() -> void:
	add_to_group("enemigos")
	hp = max_hp
	collision_layer = 4
	collision_mask = 1
	hitbox.collision_layer = 0
	hitbox.collision_mask = 2
	if wall_ray:
		_wall_ray_x = absf(wall_ray.target_position.x)
	if floor_ray:
		_floor_ray_x = absf(floor_ray.position.x)
	set_direction(start_direction)
	if sprite.sprite_frames.has_animation("dead"):
		sprite.sprite_frames.set_animation_loop("dead", false)


func _physics_process(delta: float) -> void:
	if uses_gravity and not is_on_floor():
		velocity.y = minf(velocity.y + gravity * delta, 400.0)
	if dead:
		velocity.x = move_toward(velocity.x, 0.0, 300.0 * delta)
		move_and_slide()
		return
	if hurt_time > 0.0:
		hurt_time -= delta
		velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
	else:
		ai(delta)
	move_and_slide()
	_check_player_contact()


## Comportamiento por defecto: patrullar. Los enemigos lo sobrescriben.
func ai(_delta: float) -> void:
	patrol()


func patrol(move_speed := speed) -> void:
	if is_on_floor() or not uses_gravity:
		if should_turn():
			set_direction(-direction)
	velocity.x = direction * move_speed
	play_anim("walk")


func should_turn() -> bool:
	if is_on_wall() and signf(get_wall_normal().x) == -direction:
		return true
	if wall_ray and wall_ray.is_colliding():
		return true
	if turns_at_edges and floor_ray and is_on_floor() and not floor_ray.is_colliding():
		return true
	return false


func set_direction(d: int) -> void:
	direction = 1 if d >= 0 else -1
	sprite.flip_h = (direction < 0) == sprite_faces_right
	if wall_ray:
		wall_ray.target_position.x = _wall_ray_x * direction
	if floor_ray:
		floor_ray.position.x = _floor_ray_x * direction


func face_towards(x: float) -> void:
	set_direction(1 if x > global_position.x else -1)


func play_anim(anim: String) -> void:
	if sprite.sprite_frames.has_animation(anim):
		if sprite.animation != anim:
			sprite.play(anim)
	elif sprite.animation != "default":
		sprite.play("default")


func get_player() -> Node2D:
	return get_tree().get_first_node_in_group("jugador") as Node2D


# ====== COMBATE ======

func _check_player_contact() -> void:
	for body in hitbox.get_overlapping_bodies():
		if not body.is_in_group("jugador") or not body.has_method("take_hit"):
			continue
		# Pisotón: Sai cae encima del enemigo.
		if stompable and body.velocity.y > 40.0 and body.global_position.y < global_position.y - 6.0:
			take_damage(1, body.global_position)
			body.bounce()
			continue
		body.take_hit(contact_damage, global_position)


func take_damage(amount: int, from_pos: Vector2) -> void:
	if dead:
		return
	hp -= amount
	var push := signf(global_position.x - from_pos.x)
	if push == 0.0:
		push = -direction
	velocity.x = push * 140.0
	if uses_gravity and is_on_floor():
		velocity.y = -90.0
	hurt_time = 0.25
	Fx.flash(sprite)
	Fx.hit_spark(get_parent(), global_position + Vector2(0, -8))
	if hp <= 0:
		die()


func die() -> void:
	if dead:
		return
	dead = true
	died.emit()
	collision_layer = 0
	hitbox.set_deferred("monitoring", false)
	Fx.puff(get_parent(), global_position + Vector2(0, -6), Color(1, 1, 1))
	if sprite.sprite_frames.has_animation("dead"):
		sprite.play("dead")
		await sprite.animation_finished
		var t := create_tween()
		t.tween_property(sprite, "modulate:a", 0.0, 0.4)
		await t.finished
	else:
		var t := create_tween().set_parallel()
		t.tween_property(sprite, "scale", Vector2(sprite.scale.x * 1.4, sprite.scale.y * 0.3), 0.2)
		t.tween_property(sprite, "modulate:a", 0.0, 0.3)
		await t.finished
	queue_free()
