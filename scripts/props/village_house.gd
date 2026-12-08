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

@export var house_id := 0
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
	if GameManager.level_flags.get(flag_key(), false):
		_set_saved_look()
		_spawn_villager(false)
		return
	sprite.frame = 1
	_spawn_enemies()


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
	sprite.frame = 0
	rescued.emit()
	await get_tree().create_timer(0.6).timeout
	_spawn_villager(true)


func _set_saved_look() -> void:
	saved = true
	sprite.frame = 0
	fire.emitting = false
	smoke.emitting = false


func _spawn_villager(thank: bool) -> void:
	var v: Node2D = VILLAGER.instantiate()
	v.position = door.position
	v.set("home_x", global_position.x + door.position.x)
	add_child(v)
	if thank:
		v.thank()
