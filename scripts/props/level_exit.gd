extends Area2D
## Salida de un nivel sin fragmento: al llegar aquí Sai termina el nivel.
## Con locked, solo después de vencer al jefe (la abre boss_arena.gd).

@export var size := Vector2(24, 160)

@export var locked := false
## Sai sigue caminando solo mientras la pantalla se oscurece, y entra igual en
## el nivel siguiente (level.gd): los dos se ven como un mismo camino.
@export var walk_through := false

## Segundos que camina antes de que empiece a oscurecer.
@export var walk_time := 0.6

const WALK := 0.7
const FADE_TIME := 0.7

var reached := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	cs.shape = r
	cs.position = Vector2(0, -size.y / 2.0)
	add_child(cs)
	body_entered.connect(_on_body)


func _on_body(body: Node2D) -> void:
	if locked or reached or not body.is_in_group("jugador") or body.state == body.State.DEAD:
		return
	reached = true
	if walk_through:
		body.auto_walk = WALK
		await get_tree().create_timer(walk_time, false).timeout
		await Fx.fade_black(self, 0.0, 1.0, FADE_TIME).finished
		GameManager.walking_in = true
	GameManager.complete_level()


func open() -> void:
	locked = false
	for b in get_overlapping_bodies():
		_on_body(b)
