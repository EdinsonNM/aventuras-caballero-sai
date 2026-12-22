extends Node2D
## Casas de aldeanos atacadas. "spots" son los sitios posibles (suelo plano
## del nivel, los calcula tools/place_houses.gd). Al entrar al nivel se eligen
## al azar `count` de ellos; la elección se guarda en GameManager.level_flags
## para que no cambie al reaparecer en un checkpoint.

const HOUSE := preload("res://scenes/props/village_house.tscn")
const FLAG := "casas_elegidas"

@export var spots: Array[Vector2] = []
@export var count := 3
## Enemigos que atacan las casas (vacío = la mezcla por zona del nivel 1).
@export var enemy_kinds: Array[String] = []


func _ready() -> void:
	var chosen = GameManager.level_flags.get(FLAG)
	if chosen == null:
		var idx := range(spots.size())
		idx.shuffle()
		chosen = idx.slice(0, mini(count, idx.size()))
		chosen.sort()
		GameManager.level_flags[FLAG] = chosen
	for i in chosen:
		var h: Node2D = HOUSE.instantiate()
		h.name = "Casa%d" % i
		h.set("house_id", i)
		h.set("enemy_kinds", enemy_kinds)
		h.position = spots[i]
		add_child(h)
