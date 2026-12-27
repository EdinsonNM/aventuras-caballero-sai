extends Node2D
## Casa de aldea atacada por un grupo de enemigos. Mientras Sai está lejos,
## los enemigos golpean la casa; al acercarse, pelean con él. Cuando caen
## todos, se apaga el fuego y sale un aldeano a dar las gracias y monedas.

signal rescued

const VILLAGER := preload("res://scenes/villager.tscn")
const ENEMIES := {
	"slime_green": preload("res://scenes/enemies/slime_green.tscn"),
	"slime_purple": preload("res://scenes/enemies/slime_purple.tscn"),
	"zombie": preload("res://scenes/enemies/zombie.tscn"),
	"zombie_female": preload("res://scenes/enemies/zombie_female.tscn"),
	"skeleton": preload("res://scenes/enemies/skeleton.tscn"),
	"wolf": preload("res://scenes/enemies/wolf.tscn"),
	"sword_robot": preload("res://scenes/enemies/sword_robot.tscn"),
	"wheel_robot": preload("res://scenes/enemies/wheel_robot.tscn"),
}
## Enemigos según la zona del nivel (x hasta la que vale cada grupo).
const MIX := [
	{"to": 4000.0, "kinds": ["slime_green", "slime_green", "slime_purple"]},
	{"to": 8000.0, "kinds": ["slime_green", "slime_purple", "zombie", "zombie"]},
	{"to": 11800.0, "kinds": ["zombie", "zombie_female", "skeleton"]},
	{"to": INF, "kinds": ["skeleton", "zombie_female", "skeleton"]},
]
## Distancia a la que los enemigos dejan la casa y van a por Sai.
@export var engage_distance := 150.0

## Quién vive en cada casa: familia (padre, madre y 1-2 hijas), señora sola
## o viejito. Se elige al azar y se guarda en GameManager.level_flags.
const RESIDENTS := {
	"familia": {"speaker": "man", "others": ["woman", "girl"], "coins": 10, "lines": [
		"¡Gracias por salvar a nuestra familia!",
		"¡Nuestras hijas están a salvo gracias a ti!",
		"¡Toda la familia te lo agradece, Sai!",
	]},
	"senora": {"speaker": "lady", "others": [], "coins": 8, "lines": [
		"¡Ay, qué susto! Gracias, caballero.",
		"¡Eres muy valiente, Sai! Toma esto.",
		"¡Mi casita está a salvo! Gracias.",
	]},
	"viejito": {"speaker": "oldman", "others": [], "coins": 8, "lines": [
		"En mis tiempos... ¡gracias, joven caballero!",
		"Estos huesos ya no pelean. ¡Gracias, Sai!",
		"¡Toma, muchacho, te lo has ganado!",
	]},
}

## Separación entre aldeanos en la fila (px).
const SPACING := 20.0

@export var house_id := 0
## Si no está vacío, reemplaza la mezcla de enemigos por zona (otros niveles).
@export var enemy_kinds: Array[String] = []
@export var enemy_count := 4

var enemies: Array = []
var saved := false
var engaged := false
var _bump := 0.8

@onready var sprite: Sprite2D = $Sprite2D
@onready var fire: CPUParticles2D = $Fire
@onready var smoke: CPUParticles2D = $Smoke
@onready var door: Marker2D = $Door


func _ready() -> void:
	_clear_yard.call_deferred()
	if GameManager.level_flags.get(flag_key(), false):
		_set_saved_look()
		_spawn_villager(false)
		return
	sprite.frame = 1
	_spawn_enemies()


## Los enemigos sueltos del nivel no deben quedarse junto a la casa: taparían
## a los aldeanos cuando salgan.
func _clear_yard(puff := false) -> void:
	var group := get_tree().current_scene.get_node_or_null("enemigos") if get_tree().current_scene else null
	if group == null:
		group = owner.get_node_or_null("enemigos") if owner else null
	if group == null:
		var p := get_parent()
		while p and group == null:
			group = p.get_node_or_null("enemigos")
			p = p.get_parent()
	if group == null:
		return
	for e in group.get_children():
		if e is Node2D:
			var d: Vector2 = (e as Node2D).global_position - global_position
			if absf(d.x) < 360.0 and absf(d.y) < 160.0:
				if puff:
					Fx.puff(get_parent(), (e as Node2D).global_position - get_parent().global_position + Vector2(0, -8), Color(0.85, 0.85, 0.85))
				e.queue_free()


func flag_key() -> String:
	return "casa_salvada_%d" % house_id


func _spawn_enemies() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = house_id * 7919 + 13
	var kinds: Array = MIX[MIX.size() - 1].kinds
	for m in MIX:
		if global_position.x < m.to:
			kinds = m.kinds
			break
	if not enemy_kinds.is_empty():
		kinds = enemy_kinds
	var n := enemy_count + (1 if global_position.x > 8000.0 else 0)
	for i in n:
		var kind: String = kinds[rng.randi() % kinds.size()]
		var e: Node2D = ENEMIES[kind].instantiate()
		var side := -1 if i % 2 == 0 else 1
		e.position = Vector2(side * (16 + (i / 2) * 15 + rng.randf_range(0, 4)), 0)
		e.set("start_direction", -side)
		add_child(e)
		e.set_physics_process(false)
		e.died.connect(_on_enemy_died)
		enemies.append(e)


func _alive() -> Array:
	return enemies.filter(func(e): return is_instance_valid(e) and not e.dead)


func _process(delta: float) -> void:
	if saved:
		return
	var alive := _alive()
	if alive.is_empty():
		_rescue()
		return
	if not engaged:
		var sai := get_tree().get_first_node_in_group("jugador") as Node2D
		if sai and sai.global_position.distance_to(global_position) < engage_distance:
			engage()
			return
		_bump -= delta
		if _bump <= 0.0:
			_bump = randf_range(0.35, 0.8)
			_hit_house(alive.pick_random())


## Los enemigos dejan la casa y van a por Sai.
func engage() -> void:
	engaged = true
	for e in _alive():
		e.set_physics_process(true)


func _hit_house(e: Node2D) -> void:
	e.face_towards(global_position.x)
	var spr: AnimatedSprite2D = e.get_node("AnimatedSprite2D")
	if spr.sprite_frames.has_animation("attack"):
		spr.play("attack")
	elif spr.sprite_frames.has_animation("slash"):
		spr.play("slash")
	var dir := signf(global_position.x - e.global_position.x)
	var x0 := e.position.x
	var t := e.create_tween()
	t.tween_property(e, "position:x", x0 + dir * 5.0, 0.08)
	t.tween_property(e, "position:x", x0, 0.18)
	t.tween_callback(func(): if spr.sprite_frames.has_animation("walk"): spr.play("walk"))
	Fx.hit_spark(self, door.global_position + Vector2(-dir * 6.0, randf_range(-14, -4)))
	var s := create_tween()
	s.tween_property(sprite, "position:x", 1.0, 0.04)
	s.tween_property(sprite, "position:x", 0.0, 0.08)


func _on_enemy_died() -> void:
	if not engaged:
		engage()


func _rescue() -> void:
	saved = true
	GameManager.level_flags[flag_key()] = true
	fire.emitting = false
	smoke.emitting = false
	Fx.puff(self, Vector2(0, -36), Color(0.85, 0.85, 0.85))
	_clear_yard(true)
	sprite.frame = 0
	rescued.emit()
	await get_tree().create_timer(0.6, false).timeout
	_spawn_villager(true)


func resident_type() -> String:
	var key := "casa_tipo_%d" % house_id
	if not GameManager.level_flags.has(key):
		GameManager.level_flags[key] = RESIDENTS.keys().pick_random()
	return GameManager.level_flags[key]


func _set_saved_look() -> void:
	saved = true
	sprite.frame = 0
	fire.emitting = false
	smoke.emitting = false


func _spawn_villager(thank: bool) -> void:
	var r: Dictionary = RESIDENTS[resident_type()]
	var kinds: Array = [r.speaker] + r.others
	# Familia: a veces con dos hijas.
	if resident_type() == "familia" and (house_id % 2 == 1):
		kinds.append("girl")
	# Salen por la puerta y se ponen en fila hacia el lado de Sai, separados
	# para que no se tapen entre ellos.
	var sai := get_tree().get_first_node_in_group("jugador") as Node2D
	var door_x := global_position.x + door.position.x
	var dir := -1.0
	if sai and sai.global_position.x > global_position.x:
		dir = 1.0
	var lead_x := door_x + dir * 34.0
	if sai and absf(sai.global_position.x - door_x) < 60.0:
		lead_x = door_x + dir * 20.0
	var people := []
	var xs := []
	for i in kinds.size():
		var v: Node2D = VILLAGER.instantiate()
		v.name = "Aldeano%d" % i
		v.set("kind", kinds[i])
		var x := lead_x - dir * SPACING * i
		xs.append(x)
		v.position = (door.position + Vector2(-dir * 4.0 * i, 0)) if thank else Vector2(x - global_position.x, 0)
		add_child(v)
		people.append(v)
	if not thank:
		return
	var gmin: float = xs.min() - 12.0
	var gmax: float = xs.max() + 12.0
	for i in range(1, people.size()):
		_follow_later(people[i], xs[i], 0.35 * i)
	people[0].thank(xs[0], r.lines.pick_random(), r.coins, gmin, gmax)


func _follow_later(v: Node2D, x: float, delay: float) -> void:
	await get_tree().create_timer(delay, false).timeout
	if is_instance_valid(v):
		v.walk_to(x)


func residents() -> Array:
	return get_children().filter(func(c): return c.name.begins_with("Aldeano"))
