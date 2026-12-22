extends EnemyBase
## Slime azul: avanza a saltos hacia Sai cuando lo ve y no se tira a los
## huecos. El gigante, al caer vencido, se divide en dos crías.

@export var sight := 150.0
@export var hop_speed := 60.0
@export var hop_force := -210.0
@export var rest_time := 1.2
## Cría en la que se divide (vacío = no se divide).
@export var splits_into: PackedScene

var rest := 0.6
## Tiempo en que una cría recién salida ni daña ni recibe daño.
var newborn := 0.0
var _airborne := false


func _physics_process(delta: float) -> void:
	if newborn > 0.0:
		newborn -= delta
	super(delta)


func ai(delta: float) -> void:
	if not is_on_floor():
		_airborne = true
		play_anim("jump")
		return
	if _airborne:
		_airborne = false
		Fx.dust(get_parent(), global_position, 8 if splits_into else 4)
		_squash(Vector2(1.25, 0.75))
	velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
	play_anim("walk")
	rest -= delta
	if rest > 0.0:
		return
	rest = rest_time
	var air_time := 2.0 * absf(hop_force) / gravity
	var hop := hop_speed * air_time
	var p := get_player()
	if p and p.global_position.distance_to(global_position) < sight:
		face_towards(p.global_position.x)
		# Salto justo hasta Sai: así lo alcanza aunque esté junto a un borde.
		hop = minf(hop, absf(p.global_position.x - global_position.x))
	elif should_turn() or not _floor_at(hop + _floor_ray_x):
		set_direction(-direction)
	if not _floor_at(hop):
		hop = 0.0
	velocity = Vector2(direction * hop / air_time, hop_force)
	_squash(Vector2(0.8, 1.2))


## ¿Hay suelo a esa distancia por delante?
func _floor_at(distance: float) -> bool:
	var from := global_position + Vector2(direction * distance, -8)
	var q := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 48), 1)
	return not get_world_2d().direct_space_state.intersect_ray(q).is_empty()


func _squash(s: Vector2) -> void:
	sprite.scale = s
	create_tween().tween_property(sprite, "scale", Vector2.ONE, 0.25)


func _check_player_contact() -> void:
	if newborn <= 0.0:
		super()


func take_damage(amount: int, from_pos: Vector2) -> void:
	if newborn > 0.0:
		return
	super(amount, from_pos)


func die() -> void:
	if dead:
		return
	if splits_into:
		_split.call_deferred()
	super()


func _split() -> void:
	for side in [-1, 1]:
		var baby: Node2D = splits_into.instantiate()
		baby.set("start_direction", side)
		get_parent().add_child(baby)
		baby.global_position = global_position + Vector2(side * 6, -4)
		baby.call("pop_out", side)


## Sale despedida del gigante.
func pop_out(side: int) -> void:
	newborn = 0.5
	hurt_time = 0.4
	velocity = Vector2(side * 110.0, -170.0)
