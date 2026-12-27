extends Node2D
## Andamio de la arena del Tanque Gigante. Se pisa por arriba y se atraviesa
## desde abajo; los bajos se rompen cuando el tanque los atropella.

@export var texture: Texture2D
## Altura donde se pisa y ancho.
@export var top := 60.0
@export var width := 56.0
## Falso en el más alto, que cuelga de cadenas y aguanta.
@export var breakable := true

var broken := false
var sprite: Sprite2D
var shape: CollisionShape2D


func _ready() -> void:
	add_to_group("andamios")
	sprite = Sprite2D.new()
	sprite.texture = texture
	# Los de postes se apoyan en el suelo; el de cadenas acaba en su tabla.
	var bottom := 0.0 if breakable else 10.0 - top
	sprite.position = Vector2(0, bottom - texture.get_height() / 2.0)
	add_child(sprite)
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	shape = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(width, 6)
	shape.shape = r
	shape.position = Vector2(0, 3.0 - top)
	shape.one_way_collision = true
	body.add_child(shape)
	add_child(body)


func smash() -> void:
	if broken or not breakable:
		return
	broken = true
	shape.set_deferred("disabled", true)
	sprite.visible = false
	for k in 5:
		Fx.debris(get_parent(), position + Vector2((k - 2) * 12.0, -14.0 * (k % 4 + 1)), Color(0.63, 0.42, 0.25))
	Fx.shake(3.0, 0.2)
	preload("res://scripts/boss/boss_voice.gd").sfx(self, "crujido_madera", -2.0, 1.2)
