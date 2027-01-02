extends "res://scripts/descent/air_foe.gd"
## Dron de choque: asoma por un lado a la altura de Sai, avisa con el ojo
## encendido y una raya roja y se lanza en línea recta. Un golpe a tiempo lo
## derriba; frenar también lo hace pasar por debajo.

const TEX := preload("res://assets/sprites/enemies/drone.png")
const SND_AIM := preload("res://assets/sounds/robot_resorte.wav")
const IN_TIME := 0.7
const AIM_TIME := 0.9
## Al final del aviso ya no corrige la altura.
const LOCK_TIME := 0.4
const SPEED := 235.0
const EDGE := 20.0

## Lado por el que entra: -1 izquierda, 1 derecha.
@export var side := 1
## Veces que cruza la pantalla antes de irse.
@export var passes := 1

enum { ENTER, AIM, RUSH }
var mode := ENTER
var mode_t := 0.0
## Altura respecto a Sai; con ella se mueve a la par de la pantalla.
var rel := 0.0
## Lo que le falta para llegar a su borde.
var rel_x := 0.0
var frozen_y := 0.0
var spr: Sprite2D
var ray: Line2D


func build() -> void:
	spr = add_sprite(TEX, Vector2.ZERO, 6)
	add_shape(Vector2(26, 16))
	ray = Line2D.new()
	ray.width = 1.5
	ray.default_color = Color(1, 0.2, 0.15, 0.6)
	ray.visible = false
	add_child(ray)
	hide()


func act(delta: float) -> void:
	mode_t += delta
	show()
	var edge: float = descent.left() + (EDGE if side < 0 else descent.width - EDGE)
	match mode:
		ENTER:
			if mode_t <= delta:
				rel = 30.0
				rel_x = side * 50.0
			rel = move_toward(rel, 0.0, 60.0 * delta)
			rel_x = move_toward(rel_x, 0.0, 90.0 * delta)
			position = Vector2(edge + rel_x, descent.seat_y + rel)
			spr.frame = int(t * 16.0) % 2
			if mode_t >= IN_TIME:
				_go(AIM)
				CU.sfx(self, SND_AIM.resource_path, -8.0, 1.5)
		AIM:
			spr.frame = 2 + int(mode_t * 16.0) % 2
			if mode_t < AIM_TIME - LOCK_TIME:
				frozen_y = descent.seat_y
			else:
				# Sigue bajando a la velocidad normal: si Sai frena, pasa de largo.
				frozen_y += descent.FALL_SPEED * delta
			position = Vector2(edge + randf_range(-0.8, 0.8), frozen_y)
			ray.visible = true
			ray.points = [Vector2(-side * 16, 0), Vector2(-side * 400, 0)]
			if mode_t >= AIM_TIME:
				_go(RUSH)
				ray.visible = false
				CU.sfx(self, "res://assets/sounds/castle/picado.wav", -6.0, 1.2)
		RUSH:
			position += (Vector2(-side * SPEED, 0) + descent.drift(descent.FALL_SPEED)) * delta
			spr.rotation = -side * 0.25
			if Engine.get_physics_frames() % 4 == 0:
				Fx.dust(get_parent(), position + Vector2(side * 16, 0), 1)
			if (position.x - descent.left()) * -side > (descent.width if side < 0 else 0.0) + 40.0:
				passes -= 1
				if passes <= 0:
					queue_free()
					return
				side = -side
				spr.rotation = 0.0
				_go(ENTER)


func _go(m: int) -> void:
	mode = m
	mode_t = 0.0
