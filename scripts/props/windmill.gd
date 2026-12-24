extends Node2D
## Molino de viento que cruza un hueco: sus cuatro aspas giran y en la punta
## de cada una hay una tabla, siempre horizontal, donde Sai puede subirse.
## El nodo va a la altura del suelo; el eje queda a `hub` píxeles por encima.

const TOWER := preload("res://assets/sprites/meadow/windmill.png")
const SAIL := preload("res://assets/sprites/meadow/sail.png")
const PLANK := preload("res://assets/sprites/meadow/plank.png")
const AXLE := preload("res://assets/sprites/meadow/axle.png")
const TOWER_AXIS := Vector2(32, 22)  # dónde está el eje en el dibujo

@export var radius := 58.0
@export var hub := 52.0
## Radianes por segundo; positivo = sube por la izquierda y baja por la derecha.
@export var speed := 0.7
@export var phase := 0.0

var angle := 0.0
var sails: Array = []
var planks: Array = []


func _ready() -> void:
	add_to_group("molinos")
	angle = phase
	var center := Vector2(0, -hub)
	var tower := Sprite2D.new()
	tower.texture = TOWER
	tower.centered = false
	tower.position = center - TOWER_AXIS
	tower.z_index = -1
	add_child(tower)
	for i in 4:
		var s := Sprite2D.new()
		s.texture = SAIL
		s.centered = false
		s.offset = Vector2(0, -10)
		s.position = center
		s.scale.x = radius / 58.0
		add_child(s)
		sails.append(s)
	var axle := Sprite2D.new()
	axle.texture = AXLE
	axle.position = center
	add_child(axle)
	for i in 4:
		planks.append(_plank())
	_place()


func _plank() -> AnimatableBody2D:
	var b := AnimatableBody2D.new()
	b.sync_to_physics = true
	b.collision_layer = 1
	b.collision_mask = 0
	b.z_index = 2
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(38, 6)
	cs.shape = r
	cs.position = Vector2(0, 3)
	cs.one_way_collision = true
	b.add_child(cs)
	var s := Sprite2D.new()
	s.texture = PLANK
	s.position = Vector2(0, 5)
	b.add_child(s)
	add_child(b)
	return b


func _physics_process(delta: float) -> void:
	angle = fposmod(angle + speed * delta, TAU)
	_place()


func _place() -> void:
	for i in 4:
		var a := angle + i * TAU / 4.0
		(sails[i] as Sprite2D).rotation = a
		(planks[i] as Node2D).position = Vector2(0, -hub) + Vector2.from_angle(a) * radius
