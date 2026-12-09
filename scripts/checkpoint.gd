extends Area2D
## Bandera de checkpoint: al tocarla, Sai reaparece aquí si pierde una vida.

@onready var flag: Polygon2D = $Flag
var active := false


func _ready() -> void:
	if GameManager.checkpoint_position != null and GameManager.checkpoint_position.distance_to(global_position) < 1.0:
		_activate()


func _on_body_entered(body: Node) -> void:
	if active or not body.is_in_group("jugador"):
		return
	GameManager.set_checkpoint(global_position)
	_activate()
	$Sound.play()


func _activate() -> void:
	active = true
	flag.color = Color(0.3, 0.9, 0.4)
