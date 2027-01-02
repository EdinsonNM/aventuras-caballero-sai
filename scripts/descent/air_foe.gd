extends CharacterBody2D
## Base de los enemigos de la bajada en globo: esperan quietos hasta que Sai
## llega a su altura, flotan sin gravedad y mueren de un golpe o dos. Los mueve
## act(), que escribe cada uno.

const CU := preload("res://scripts/castle/castle_util.gd")

## Cuánto por debajo de Sai despiertan.
@export var wake := 150.0
@export var hp := 1

var descent: Node2D
var awake := false
var dead := false
var leaving := false
var t := 0.0


func _ready() -> void:
	for g in ["enemigos", "peligro_globo", "aire"]:
		add_to_group(g)
	collision_layer = 4
	collision_mask = 0
	z_index = 5
	build()


## Dibujo y forma.
func build() -> void:
	pass


func act(_delta: float) -> void:
	pass


func add_shape(size: Vector2, at := Vector2.ZERO) -> void:
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	cs.shape = r
	cs.position = at
	add_child(cs)


func add_sprite(tex: Texture2D, at := Vector2.ZERO, frames := 1) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.hframes = frames
	s.position = at
	add_child(s)
	return s


func _physics_process(delta: float) -> void:
	if dead:
		return
	if descent == null:
		descent = get_tree().get_first_node_in_group("bajada")
		if descent == null:
			return
	if leaving:
		position += (descent.drift() + Vector2(0, -150)) * delta
		if position.y < descent.seat_y - 220.0:
			queue_free()
		return
	if not awake:
		awake = position.y - descent.seat_y < wake
		if not awake:
			return
	t += delta
	act(delta)


## Se acabó la bajada: se van hacia arriba.
func leave() -> void:
	leaving = true
	collision_layer = 0


func take_damage(amount: int, _from_pos: Vector2) -> void:
	if dead:
		return
	hp -= amount
	Fx.flash(self)
	Fx.hit_spark(get_parent(), position)
	if hp <= 0:
		die()


## Chocó con el globo.
func crash() -> void:
	die()


func die() -> void:
	dead = true
	collision_layer = 0
	Fx.explosion(get_parent(), position, 22.0, false)
	CU.sfx(get_parent(), "res://assets/sounds/explosion.wav", -8.0, 1.1)
	queue_free()
