extends Area2D
## Grúa de torre: tocar el brazo quita un corazón; el pilar queda al fondo y no
## hace daño. Con `swing` el brazo entra y sale. El origen es el punto del borde
## de la pantalla por el que asoma, en el centro del brazo.

const TEX := preload("res://assets/sprites/factory/crane.png")
const TOWER := preload("res://scripts/descent/crane_tower.gd")
const LAYER := 256
## Del borde de la pantalla al pilar, hacia fuera.
const MAST_AT := 10.0

## Hacia dónde apunta: 1 tiene el pilar a la izquierda, -1 a la derecha.
@export var side := 1
@export var length := 150.0
@export var swing := 0.0
@export var period := 3.6
## Altura en la que se apoya el pilar.
@export var ground := 3100.0

var t := 0.0
var spr: Sprite2D
var shape: CollisionShape2D
var tower: Node2D
## Acaba de golpear: no vuelve a hacerlo hasta que el globo termina de pasar.
var dead := false


func _ready() -> void:
	add_to_group("peligro_globo")
	add_to_group("gruas")
	collision_layer = LAYER
	collision_mask = 0
	z_index = 7
	tower = TOWER.new()
	tower.side = side
	tower.position.x = -side * MAST_AT
	tower.height = ground - position.y
	tower.z_as_relative = false
	tower.z_index = -3
	tower.modulate = Color(0.72, 0.66, 0.76)
	add_child(tower)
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
	var x := side * (reach() - TEX.get_width() / 2.0)
	spr.position.x = x
	shape.position.x = x
	var front := reach() + MAST_AT
	if swing != 0.0 or tower.front != front:
		tower.front = front
		tower.back = TEX.get_width() - front
		tower.queue_redraw()
