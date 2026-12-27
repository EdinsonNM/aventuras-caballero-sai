extends "res://scripts/props/magic_orb.gd"
## Bola de fuego del Dragón Mecánico: un espadazo la apaga.

const TEX := preload("res://assets/sprites/boss/dragon/fire.png")

var spr: Sprite2D


func _init() -> void:
	color = Color(1.0, 0.55, 0.2)
	radius = 6.0
	life = 5.0


func _ready() -> void:
	super._ready()
	add_to_group("fuego_dragon")
	spr = Sprite2D.new()
	spr.texture = TEX
	spr.hframes = 4
	add_child(spr)


func _process(_delta: float) -> void:
	spr.frame = int(t * 14.0) % 4


func _draw() -> void:
	var back := -vel.normalized()
	for k in 4:
		draw_circle(back * (6.0 + k * 5.0) + Vector2(0, sin(t * 30.0 + k * 1.7) * 1.5), radius * (0.85 - k * 0.18), Color(color, 0.5 - k * 0.11))


func _on_body(body: Node) -> void:
	if body.is_in_group("jugador"):
		if body.has_method("take_hit"):
			# Diferido: el golpe apaga la espada y eso no se puede en plena señal.
			body.take_hit.call_deferred(damage, global_position)
		_pop()
	elif (body is StaticBody2D or body is TileMapLayer) and not _thin(body):
		_pop()


## Las tablas a las que uno se sube desde abajo no la paran: así no hay
## escondite debajo.
func _thin(body: Node) -> bool:
	return body.get_children().any(func(c): return c is CollisionShape2D and c.one_way_collision)


## La onda de luz también la apaga.
func reflect(_dir: Vector2) -> void:
	_pop()
