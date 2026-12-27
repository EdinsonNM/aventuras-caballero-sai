extends EnemyBase
## Tanque manejado por un robot. El tanque no se puede romper: la espada, las
## flechas y la onda de luz rebotan. Hay que vencer al robot que va asomado
## arriba (tank_driver.gd): con cada golpe se esconde un momento y cierra la
## escotilla. Sin piloto, el tanque explota y suelta monedas.
## Avanza hacia Sai, avisa y dispara balas de cañón que ruedan por el suelo.
## Sai se puede subir encima.

const DRIVER := preload("res://scripts/enemies/tank_driver.gd")
const BALL := preload("res://scripts/castle/cannonball.gd")
const COIN := preload("res://scenes/coin.tscn")
const CU := preload("res://scripts/castle/castle_util.gd")
const SND := {
	"aim": "res://assets/sounds/robot_carga.wav",
	"shot": "res://assets/sounds/castle/canon.wav",
	"clank": "res://assets/sounds/castle/escudo_bloquea.wav",
	"hit": "res://assets/sounds/boss/robot_golpe.wav",
	"boom": "res://assets/sounds/explosion.wav",
}
const MUZZLE := Vector2(48, -18)
## Altura del techo del tanque, donde Sai se puede subir.
const ROOF := 32.0
const AIM_TIME := 0.75
const RECOIL_TIME := 0.25
const COINS := 8

@export var sight := 190.0
@export var rest := 2.0
@export var ball_speed := 125.0
## Cuánto se aleja de su sitio.
@export var leash := 48.0
## Lo que tarda en girarse cuando Sai pasa a su espalda.
@export var turn_time := 0.8

var driver: DRIVER
var home_x := 0.0
var cd := 1.0
var aim_t := -1.0
var recoil_t := 0.0
var _behind := 0.0
var _blocked := false


func _ready() -> void:
	# Antes que super: set_direction() coloca al piloto.
	driver = DRIVER.new()
	driver.name = "Piloto"
	add_child(driver)
	super._ready()
	home_x = global_position.x
	driver.hurt.connect(_on_driver_hurt)
	driver.defeated.connect(die)
	add_child(_roof())


## Techo del tanque: se atraviesa desde abajo y lleva a Sai encima.
func _roof() -> AnimatableBody2D:
	var b := AnimatableBody2D.new()
	b.name = "Techo"
	b.sync_to_physics = false
	b.collision_layer = 1
	b.collision_mask = 0
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(48, 6)
	cs.shape = r
	cs.position = Vector2(0, 3.0 - ROOF)
	cs.one_way_collision = true
	b.add_child(cs)
	add_collision_exception_with(b)
	for ray in [wall_ray, floor_ray]:
		ray.add_exception(b)
	return b


func set_direction(d: int) -> void:
	super.set_direction(d)
	# El dibujo está centrado en el casco, no en el cuadro: el cañón sobresale.
	sprite.position.x = 8.0 * direction
	if driver:
		driver.face(direction)


func should_turn() -> bool:
	var away := global_position.x - home_x
	return super.should_turn() or (absf(away) > leash and signf(away) == direction)


func ai(delta: float) -> void:
	cd = maxf(cd - delta, 0.0)
	velocity.x = 0.0
	if recoil_t > 0.0:
		recoil_t -= delta
		return
	if aim_t >= 0.0:
		play_anim("charge")
		aim_t -= delta
		if aim_t < 0.0:
			_shoot()
		return
	var p := get_player()
	var to := p.global_position - global_position if p else Vector2(INF, INF)
	if absf(to.x) > sight or absf(to.y) > 110.0:
		_behind = 0.0
		patrol()
		return
	_behind = _behind + delta if signf(to.x) == -direction and absf(to.x) > 20.0 else 0.0
	if _behind >= turn_time:
		_behind = 0.0
		set_direction(-direction)
	if cd <= 0.0 and _behind == 0.0 and absf(to.x) > 40.0:
		aim_t = AIM_TIME
		CU.sfx(self, SND.aim, -8.0, 0.7)
	elif absf(to.x) > 60.0 and _behind == 0.0 and not should_turn():
		velocity.x = direction * speed
		play_anim("walk")
	else:
		play_anim("idle")


func _shoot() -> void:
	cd = rest
	recoil_t = RECOIL_TIME
	play_anim("shoot")
	var at := global_position + Vector2(MUZZLE.x * direction, MUZZLE.y)
	var b := Area2D.new()
	b.set_script(BALL)
	b.dir = direction
	b.speed = ball_speed
	b.reach = sight + 60.0
	get_parent().add_child(b)
	b.global_position = at
	CU.sfx(self, SND.shot, -4.0)
	Fx.puff(get_parent(), at, Color(1.0, 0.6, 0.35))


## Golpear el tanque no sirve de nada (el piloto recibe los suyos aparte).
func take_damage(_amount: int, _from_pos: Vector2) -> void:
	if dead or _blocked:
		return
	_blocked = true
	_clank.call_deferred()


## Si el mismo golpe alcanzó también al piloto, no suena a chapa.
func _clank() -> void:
	_blocked = false
	if dead or driver.just_hit():
		return
	CU.sfx(self, SND.clank, -6.0, 0.8)
	Fx.hit_spark(get_parent(), global_position + Vector2(direction * 20, -20))
	Fx.flash(sprite, Color(1.6, 1.6, 1.8), 0.08)


func _on_driver_hurt() -> void:
	# Sin nadie al mando se corta el disparo.
	aim_t = -1.0
	cd = maxf(cd, 1.0)
	CU.sfx(self, SND.hit, -4.0)


## Las orugas hacen daño; subirse encima, no. Caer sobre el piloto lo golpea.
func _check_player_contact() -> void:
	var p := get_player() as CharacterBody2D
	if p and p.velocity.y > 40.0 and driver.stomped_by(p):
		driver.take_damage(1, p.global_position)
		p.bounce()
		return
	for body in hitbox.get_overlapping_bodies():
		if body.is_in_group("jugador") and body.has_method("take_hit"):
			body.take_hit(contact_damage, global_position)


func die() -> void:
	if dead:
		return
	dead = true
	died.emit()
	collision_layer = 0
	hitbox.set_deferred("monitoring", false)
	play_anim("dead")
	# Chispas y humo antes de explotar: da tiempo a bajarse.
	for k in 6:
		Fx.puff(get_parent(), global_position + Vector2(randf_range(-28, 28), randf_range(-34, -10)), Color(0.35, 0.3, 0.35))
		await get_tree().create_timer(0.13, false).timeout
	CU.sfx(get_parent(), SND.boom, -2.0, 0.8)
	for k in 5:
		Fx.puff(get_parent(), global_position + Vector2(k * 14 - 28, -10 - k % 2 * 14), Color(1.0, 0.55, 0.25))
		Fx.debris(get_parent(), global_position + Vector2(k * 14 - 28, -16), Color("68805a") if k % 2 else Color("626c8c"))
	for k in COINS:
		_drop_coin((k - (COINS - 1) / 2.0) * 11.0)
	queue_free()


func _drop_coin(dx: float) -> void:
	var c: Node2D = COIN.instantiate()
	get_parent().add_child.call_deferred(c)
	c.position = position + Vector2(dx, -26)
	var t := c.create_tween()
	t.tween_property(c, "position:y", position.y - 44.0, 0.2).set_ease(Tween.EASE_OUT)
	t.tween_property(c, "position:y", position.y - 10.0, 0.3).set_ease(Tween.EASE_IN)
