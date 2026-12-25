extends Node2D
## El caballero mensajero del otro reino: cuando Sai se acerca lo saluda y le
## va diciendo sus frases, una detrás de otra.

const VILLAGER := preload("res://scenes/villager.tscn")

@export var lines: PackedStringArray = []
@export var near := 90.0
@export var line_time := 3.2

var man: Node2D
var talking := false
var said := 0
var _wait := 0.0


func _ready() -> void:
	man = VILLAGER.instantiate()
	man.kind = "messenger"
	man.bubble_height = 36.0
	add_child(man)
	man.spr.flip_h = true


func _process(delta: float) -> void:
	var sai := get_tree().get_first_node_in_group("jugador") as Node2D
	if sai == null:
		return
	man.spr.flip_h = sai.global_position.x < global_position.x
	var close := sai.global_position.distance_to(global_position) < near
	if close and not talking:
		talking = true
		_wait = 0.0
		said = 0
		man.spr.play("wave")
	elif not close and talking:
		talking = false
		man.hush()
		man.spr.play("idle")
	if talking and not lines.is_empty():
		_wait -= delta
		if _wait <= 0.0:
			man.say(lines[mini(said, lines.size() - 1)])
			said += 1
			_wait = line_time
