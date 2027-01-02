extends "res://scripts/descent/air_foe.gd"
## Robot colgado de un globo: se pone al otro lado de Sai, a su altura, carga
## el cañón y dispara bolas rojas (se rompen de un espadazo; la onda de luz las
## devuelve). Aguanta dos golpes de espada; al cabo de un rato se va.

const TEX := preload("res://assets/sprites/enemies/robot.png")
const BALLOON := preload("res://assets/sprites/factory/dark_balloon.png")
const ORB := preload("res://scripts/props/magic_orb.gd")
const KEEP := 120.0
const SPEED := 52.0
const REST := 2.0
const CHARGE := 0.6
const STAY := 8.0
const BALL_SPEED := 110.0

@export var side := 1

## Respecto al borde izquierdo de la pantalla y a la altura de Sai.
var rel := Vector2(0, 150)
var cd := 1.6
var hurt_t := 0.0
var bot: Sprite2D
var bag: Sprite2D


func build() -> void:
	hp = 3
	bag = add_sprite(BALLOON, Vector2(0, -36))
	bag.scale = Vector2(1.3, 1.3)
	bot = add_sprite(TEX, Vector2.ZERO, 9)
	add_shape(Vector2(22, 26), Vector2(0, 2))


func act(delta: float) -> void:
	var at: Vector2 = descent.balloon.position
	if t <= delta:
		rel.x = at.x - descent.left() + side * KEEP
		rel.y = position.y - descent.seat_y
	hurt_t -= delta
	position.x = descent.left() + rel.x
	# Cambia de lado solo si Sai lo rebasa.
	if (position.x - at.x) * side < -24.0:
		side = -side
	var want := clampf(at.x - descent.left() + side * KEEP, 30.0, descent.width - 30.0)
	if hurt_t <= 0.0:
		rel.x = move_toward(rel.x, want, SPEED * delta)
	rel.y = move_toward(rel.y, sin(t * 1.6) * 12.0, 75.0 * delta)
	position = Vector2(descent.left() + rel.x, descent.seat_y + rel.y)
	bot.flip_h = at.x < position.x
	bag.rotation = sin(t * 2.0) * 0.06
	cd -= delta
	if hurt_t > 0.0:
		bot.frame = 7
	elif cd < CHARGE and absf(rel.y) < 40.0:
		bot.frame = 4 + int(t * 12.0) % 2
		if cd <= 0.0:
			_shoot(at)
	else:
		bot.frame = 6 if cd > REST + CHARGE - 0.15 else 0
		cd = maxf(cd, CHARGE)
	if t > STAY:
		leave()


func _shoot(at: Vector2) -> void:
	cd = REST + CHARGE
	var way := -1.0 if bot.flip_h else 1.0
	var o := Area2D.new()
	o.set_script(ORB)
	o.color = Color(1.0, 0.16, 0.14)
	o.speed = BALL_SPEED
	get_parent().add_child(o)
	o.global_position = position + Vector2(way * 16, 2)
	o.launch(at - o.global_position)
	# La bola va con la pantalla, para que vaya derecha hacia Sai.
	o.vel += descent.drift()
	CU.sfx(self, "res://assets/sounds/robot_disparo.wav", -5.0)
	Fx.puff(get_parent(), o.global_position, Color(1.0, 0.6, 0.4))


func take_damage(amount: int, from_pos: Vector2) -> void:
	hurt_t = 0.35
	cd = maxf(cd, 1.0)
	rel.x += signf(position.x - from_pos.x) * 6.0
	super.take_damage(amount, from_pos)


## Chocar con él cuesta un corazón, pero no lo derriba.
func crash() -> void:
	take_damage(1, descent.balloon.position)


## El robot cae y su globo se escapa.
func die() -> void:
	dead = true
	collision_layer = 0
	CU.sfx(get_parent(), "res://assets/sounds/explosion.wav", -8.0, 1.1)
	Fx.explosion(get_parent(), position, 20.0, false)
	bot.frame = 8
	var tw := create_tween().set_parallel()
	tw.tween_property(bot, "position", Vector2(30, 260), 1.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(bot, "rotation", 4.0, 1.1)
	tw.tween_property(bag, "position:y", -260.0, 1.3)
	tw.chain().tween_callback(queue_free)
