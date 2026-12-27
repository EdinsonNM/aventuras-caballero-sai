extends "res://scripts/props/magic_orb.gd"
## Bala del Tanque Gigante. Un espadazo (o la onda de luz) se la DEVUELVE: es
## la única forma de hacerle daño.

const V := preload("res://scripts/boss/boss_voice.gd")

var boss: Node2D


func _init() -> void:
	color = Color(1.0, 0.45, 0.16)
	radius = 7.0
	life = 6.0


func _ready() -> void:
	super._ready()
	add_to_group("disparos_tanque")


func _draw() -> void:
	var back := -vel.normalized()
	var col := Color(0.6, 0.92, 1.0) if reflected else color
	for k in 4:
		var wob := sin(t * 30.0 + k * 1.7) * 1.5
		draw_circle(back * (6.0 + k * 5.0) + Vector2(0, wob), radius * (0.85 - k * 0.18), Color(col, 0.55 - k * 0.12))
	draw_circle(Vector2.ZERO, radius + 1.0, Color("16121f"))
	draw_circle(Vector2.ZERO, radius, col)
	draw_circle(Vector2(1, 1), radius * 0.62, col.darkened(0.25))
	draw_circle(Vector2(-2, -2), radius * 0.35, Color(1, 1, 1, 0.9))


func _on_body(body: Node) -> void:
	if not reflected and body.is_in_group("jugador") and body.has_method("take_hit"):
		# Diferido: el golpe apaga la espada y eso no se puede en plena señal.
		body.take_hit.call_deferred(damage, global_position)
		_pop()
		return
	if reflected and body == boss:
		boss.take_orb.call_deferred(1)
		_pop()
		return
	# Los andamios no la paran; el suelo sí.
	if not reflected and body is TileMapLayer:
		_pop()


func cut() -> void:
	reflect(Vector2.LEFT)


func reflect(_dir: Vector2) -> void:
	if reflected or not is_instance_valid(boss) or boss.dead:
		return
	super.reflect(_dir)
	collision_mask = 4  # ya no lo para nada hasta llegar al tanque
	vel = (boss.weak_point() - global_position).normalized() * 330.0
	Fx.hitstop(0.04)
	V.sfx(self, "res://assets/sounds/escudo_golpe.wav", -3.0, 1.4)
