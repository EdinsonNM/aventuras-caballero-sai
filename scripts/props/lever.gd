extends StaticBody2D
## Palanca: se activa con la espada o con la tecla de interactuar (E / Y)
## cuando Sai está al lado.

signal activated

var used := false
var _near := false

@onready var stick: Node2D = $Stick


func _ready() -> void:
	collision_layer = 4  # la espada la detecta; Sai la atraviesa
	collision_mask = 0
	stick.rotation = -0.7
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(40, 24)
	cs.shape = r
	cs.position = Vector2(0, -10)
	area.add_child(cs)
	add_child(area)
	area.body_entered.connect(func(b): if b.is_in_group("jugador"): _near = true)
	area.body_exited.connect(func(b): if b.is_in_group("jugador"): _near = false)


func _process(_delta: float) -> void:
	if _near and not used and Input.is_action_just_pressed("interact"):
		activate()


func take_damage(_amount: int, _from_pos: Vector2) -> void:
	activate()


func activate() -> void:
	if used:
		return
	used = true
	var t := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(stick, "rotation", 0.7, 0.25)
	Fx.hit_spark(get_parent(), global_position + Vector2(0, -12))
	var snd := AudioStreamPlayer2D.new()
	snd.stream = preload("res://assets/sounds/tap.wav")
	snd.pitch_scale = 0.8
	add_child(snd)
	snd.play()
	activated.emit()
