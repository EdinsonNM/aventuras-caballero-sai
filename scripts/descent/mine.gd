extends "res://scripts/descent/air_foe.gd"
## Mina con globo: flota en su sitio o va de un lado a otro. Explota al tocarla;
## de un espadazo revienta sin peligro. La luz parpadea rápido de cerca.

const TEX := preload("res://assets/sprites/factory/mine.png")
const BALLOON := preload("res://assets/sprites/factory/dark_balloon.png")

## Cuánto se aleja de su sitio, a cada lado, y lo que tarda en ir y volver.
@export var travel := 0.0
@export var period := 4.0

var home := Vector2.ZERO
var bomb: Sprite2D


func build() -> void:
	home = position
	add_sprite(BALLOON, Vector2(0, -32))
	bomb = add_sprite(TEX, Vector2.ZERO, 2)
	add_shape(Vector2(18, 20))


func act(_delta: float) -> void:
	position = home + Vector2(sin(t * TAU / period) * travel, sin(t * 2.0) * 3.0)
	var near: bool = position.distance_to(descent.balloon.position) < 90.0
	bomb.frame = int(t * (9.0 if near else 2.5)) % 2
