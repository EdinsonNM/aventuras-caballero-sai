extends StaticBody2D
## Barril explosivo: al golpearlo se enciende la mecha y explota. Daña a
## enemigos y a Sai en un radio, rompe bloques y enciende otros barriles.

@export var radius := 44.0
@export var fuse := 1.1

var lit := false
var exploded := false


func _ready() -> void:
	add_to_group("barriles")
	collision_layer = 1 | 4
	collision_mask = 0


func take_damage(_amount: int, _from_pos: Vector2) -> void:
	ignite(fuse)


func ignite(time: float) -> void:
	if lit:
		return
	lit = true
	var spr: Sprite2D = $Sprite2D
	spr.frame = 1
	var t := create_tween().set_loops(int(time / 0.12) + 1)
	t.tween_property(spr, "self_modulate", Color(2.5, 1.6, 1.2), 0.06)
	t.tween_property(spr, "self_modulate", Color.WHITE, 0.06)
	await get_tree().create_timer(time, false).timeout
	explode()


func explode() -> void:
	if exploded:
		return
	exploded = true
	var parent := get_parent()
	var center := global_position + Vector2(0, -8)
	Fx.explosion(parent, center, radius)
	var snd := AudioStreamPlayer2D.new()
	snd.stream = preload("res://assets/sounds/explosion.wav")
	snd.global_position = center
	parent.add_child(snd)
	snd.play()
	snd.finished.connect(snd.queue_free)
	for e in get_tree().get_nodes_in_group("enemigos"):
		if is_instance_valid(e) and e.global_position.distance_to(center) < radius + 8.0 and e.has_method("take_damage"):
			e.take_damage(3, center)
	for b in get_tree().get_nodes_in_group("rompibles"):
		if is_instance_valid(b) and b.global_position.distance_to(center) < radius + 8.0:
			b.take_damage(99, center)
	for b in get_tree().get_nodes_in_group("barriles"):
		if b != self and is_instance_valid(b) and b.global_position.distance_to(center) < radius + 8.0:
			b.ignite(0.15)
	for p in get_tree().get_nodes_in_group("jugador"):
		if p.global_position.distance_to(center) < radius and p.has_method("take_hit"):
			p.take_hit(1, center)
	queue_free()
