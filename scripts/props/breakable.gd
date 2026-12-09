extends StaticBody2D
## Caja de madera o bloque de piedra agrietado que se rompe con la espada,
## con un pisotón (solo cajas) o con una explosión. Puede soltar algo.

const COIN := preload("res://scenes/coin.tscn")
const POTION := preload("res://scenes/health_potion.tscn")
const SHIELD := preload("res://scenes/shield_potion.tscn")

@export var hp := 1
@export var stompable := true
@export var debris_color := Color(0.6, 0.4, 0.22)
## "" (nada), "coin", "coins" (3 monedas), "potion" o "shield" (escudo).
@export var drop := ""

var broken := false


func _ready() -> void:
	add_to_group("rompibles")
	collision_layer = 1 | 4
	collision_mask = 0
	if stompable:
		var top := Area2D.new()
		top.collision_layer = 0
		top.collision_mask = 2
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(14, 10)
		cs.shape = r
		cs.position = Vector2(0, -20)
		top.add_child(cs)
		add_child(top)
		top.body_entered.connect(_on_top)


func _on_top(body: Node) -> void:
	if broken or not body.is_in_group("jugador"):
		return
	if body.velocity.y > 100.0 and body.global_position.y < global_position.y - 12.0:
		body.bounce()
		take_damage(hp, body.global_position)


func take_damage(amount: int, _from_pos: Vector2) -> void:
	if broken:
		return
	hp -= amount
	Fx.flash($Sprite2D)
	Fx.hit_spark(get_parent(), global_position + Vector2(0, -8))
	if hp <= 0:
		break_apart()
	else:
		$Sprite2D.frame = mini($Sprite2D.frame + 1, $Sprite2D.hframes - 1) if $Sprite2D.hframes > 1 else 0


func break_apart() -> void:
	if broken:
		return
	broken = true
	$CollisionShape2D.set_deferred("disabled", true)
	var parent := get_parent()
	var pos := global_position + Vector2(0, -8)
	Fx.debris(parent, pos, debris_color)
	Fx.shake(1.5, 0.1)
	var snd := AudioStreamPlayer2D.new()
	snd.stream = preload("res://assets/sounds/tap.wav")
	snd.pitch_scale = 0.6
	snd.global_position = pos
	parent.add_child(snd)
	snd.play()
	snd.finished.connect(snd.queue_free)
	match drop:
		"coin":
			_spawn(COIN, pos)
		"coins":
			for i in 3:
				_spawn(COIN, pos + Vector2((i - 1) * 12, -4 * (i % 2)))
		"potion":
			_spawn(POTION, global_position)
		"shield":
			_spawn(SHIELD, global_position)
	queue_free()


func _spawn(scene: PackedScene, pos: Vector2) -> void:
	var n: Node2D = scene.instantiate()
	get_parent().call_deferred("add_child", n)
	n.set_deferred("global_position", pos)
