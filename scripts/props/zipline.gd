extends Node2D
## Tirolina entre dos techos: Sai se agarra al tocar el cable en el aire y se
## desliza hasta el otro lado; saltar lo suelta antes. El origen es el cable
## en el primer poste y `end`, el otro extremo (siempre más abajo).

const CU := preload("res://scripts/castle/castle_util.gd")
const POST := preload("res://assets/sprites/roofs/post.png")
const PULLEY := preload("res://assets/sprites/roofs/pulley.png")
## De la mano de Sai al cable.
const HANG := 19.0
const START_SPEED := 90.0
const TOP_SPEED := 210.0

@export var end := Vector2(300, 120)

var rider: Node2D
var dist := 0.0
var speed := 0.0
var pulley: Sprite2D


func _ready() -> void:
	add_to_group("tirolinas")
	for at in [Vector2.ZERO, end]:
		var s := Sprite2D.new()
		s.texture = POST
		s.position = at + Vector2(0, POST.get_height() / 2.0 - 3.0)
		s.z_index = -1
		add_child(s)
	var line := Line2D.new()
	line.points = PackedVector2Array([Vector2.ZERO, end])
	line.width = 1.5
	line.default_color = Color("20182a")
	add_child(line)
	pulley = Sprite2D.new()
	pulley.texture = PULLEY
	pulley.offset = Vector2(0, 4)
	pulley.position = direction() * 14.0
	add_child(pulley)


func direction() -> Vector2:
	return end.normalized()


func _physics_process(delta: float) -> void:
	if rider:
		return
	# La polea vuelve sola al principio.
	pulley.position = pulley.position.move_toward(direction() * 14.0, 260.0 * delta)
	var p := CU.player(self)
	if p == null or not p.can_grab_vine():
		return
	var hand: Vector2 = p.global_position - Vector2(0, HANG) - global_position
	var along := hand.dot(direction())
	if along < 6.0 or along > end.length() - 40.0 or absf(hand.cross(direction())) > 9.0:
		return
	rider = p
	dist = along
	speed = START_SPEED
	p.grab_zip(self)
	CU.sfx(self, "res://assets/sounds/robot_resorte.wav", -8.0, 1.5)


## Mueve a Sai por el cable. Devuelve true al llegar al final.
func slide(who: Node2D, delta: float) -> bool:
	speed = minf(speed + 220.0 * delta, TOP_SPEED)
	dist += speed * delta
	var at := direction() * minf(dist, end.length() - 12.0)
	pulley.position = at
	who.global_position = global_position + at + Vector2(0, HANG)
	if Engine.get_physics_frames() % 5 == 0:
		Fx.hit_spark(get_parent(), position + at)
	return dist >= end.length() - 12.0


func release() -> void:
	rider = null
