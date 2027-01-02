extends Area2D
## Brazo de grúa que sale de una pared; tocarlo quita un corazón. Con `swing`
## entra y sale. El origen es el punto de la pared, en el centro del brazo.

const TEX := preload("res://assets/sprites/factory/crane.png")
const LAYER := 256

## Hacia dónde apunta: 1 sale de la izquierda, -1 de la derecha.
@export var side := 1
@export var length := 150.0
@export var swing := 0.0
@export var period := 3.6

var t := 0.0
var spr: Sprite2D
var shape: CollisionShape2D
## Acaba de golpear: no vuelve a hacerlo hasta que el globo termina de pasar.
var dead := false


func _ready() -> void:
	add_to_group("peligro_globo")
	add_to_group("gruas")
	collision_layer = LAYER
	collision_mask = 0
	z_index = 7
	spr = Sprite2D.new()
	spr.texture = TEX
	spr.flip_h = side < 0
	add_child(spr)
	shape = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(TEX.get_width(), 16)
	shape.shape = r
	add_child(shape)
	_place()


func _physics_process(delta: float) -> void:
	t += delta
	_place()


func crash() -> void:
	dead = true
	get_tree().create_timer(3.0, false).timeout.connect(func(): dead = false)


## Cuánto asoma ahora mismo.
func reach() -> float:
	return length + sin(t * TAU / period) * swing


func _place() -> void:
	# El dibujo es de un largo fijo: lo que sobra queda fuera de la pantalla.
	var x := side * (reach() - TEX.get_width() / 2.0)
	spr.position.x = x
	shape.position.x = x
