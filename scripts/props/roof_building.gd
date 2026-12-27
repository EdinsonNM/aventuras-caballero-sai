extends StaticBody2D
## Edificio de los techos (nivel 7). El origen es la esquina superior izquierda
## de lo que se pisa. Es macizo: si Sai no llega al borde puede apoyarse en la
## pared y subir con el salto de pared.

@export var texture: Texture2D
## Ancho de lo que se pisa.
@export var width := 96.0
@export var depth := 440.0
## Dibujo delante del suelo: lo que sobresale el alero por cada lado.
@export var eaves := 6.0


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(width, depth)
	cs.shape = r
	cs.position = Vector2(width, depth) / 2.0
	add_child(cs)
	if texture:
		var s := Sprite2D.new()
		s.texture = texture
		s.centered = false
		s.position = Vector2(-eaves, -1)
		add_child(s)
