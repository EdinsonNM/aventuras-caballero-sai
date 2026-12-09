extends StaticBody2D
## Puerta de cristal sellada: se abre cuando un interruptor la activa.

const U := preload("res://scripts/props/cave_util.gd")

@export var open := false

var sprite: Sprite2D
var shape: CollisionShape2D
var glow: PointLight2D


func _ready() -> void:
	add_to_group("puertas")
	collision_layer = 1
	collision_mask = 0
	shape = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(30, 48)
	shape.shape = r
	shape.position = Vector2(0, -24)
	add_child(shape)
	sprite = U.strip_sprite(U.GEYSER_DOOR, 50, 6, 4)
	sprite.z_index = -1
	add_child(sprite)
	glow = U.light(Color(0.8, 0.4, 1.0), 1.0, 0.45)
	glow.position = Vector2(0, -40)
	add_child(glow)
	_apply(false)


func set_active(v: bool) -> void:
	if v == open:
		return
	open = v
	_apply(true)


func _apply(animate: bool) -> void:
	sprite.frame = 5 if open else 4
	shape.set_deferred("disabled", open)
	glow.energy = 1.3 if open else 0.45
	glow.texture_scale = 2.0 if open else 1.0
	if animate:
		U.sfx(self, "res://assets/sounds/explosion.wav", 1.6 if open else 1.2, -14.0)
		Fx.shake(1.5, 0.2)
		Fx.dust(get_parent(), position, 10)
