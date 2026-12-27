extends Node2D
## Pieza del pueblo (nivel 6): casa, puesto, torre del reloj, muelle... El
## origen va a los pies. Si `top` es mayor que 0 se puede pisar arriba, a esa
## altura; se atraviesa desde abajo y por delante se pasa caminando.

@export var texture: Texture2D
## Cuadros de animación del dibujo, uno debajo de otro (las casas que arden).
@export var frames := 1
## Altura donde se pisa, en píxeles sobre los pies (0 = solo adorno).
@export var top := 0.0
## Ancho de la parte que se pisa.
@export var width := 0.0
## Cuánto baja el dibujo por debajo de los pies (el muelle, hasta el agua).
@export var sink := 0.0
## Centro de la luz sobre los pies (0 = sin luz).
@export var glow_height := 0.0


const FPS := 9.0

var sprite: Sprite2D
var _t := 0.0


func _ready() -> void:
	sprite = Sprite2D.new()
	sprite.texture = texture
	sprite.vframes = frames
	sprite.position = Vector2(0, sink - texture.get_height() / frames / 2.0)
	add_child(sprite)
	# Cada casa empieza en un momento distinto: el fuego no va a la vez.
	_t = fposmod(position.x * 0.013, 1.0) * frames / FPS
	set_process(frames > 1)
	if top > 0.0 or sink > 0.0:
		var body := StaticBody2D.new()
		body.name = "Tejado"
		body.collision_layer = 1
		body.collision_mask = 0
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(width, 6)
		cs.shape = r
		cs.position = Vector2(0, 3.0 - top)
		cs.one_way_collision = true
		body.add_child(cs)
		add_child(body)
	if glow_height > 0.0:
		var l := preload("res://scripts/props/cave_util.gd").light(Color(1.0, 0.8, 0.45), 2.0, 0.55)
		l.position = Vector2(0, -glow_height)
		add_child(l)


func _process(delta: float) -> void:
	_t += delta
	sprite.frame = int(_t * FPS) % frames
