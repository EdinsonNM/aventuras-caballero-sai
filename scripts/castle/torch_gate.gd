extends Node
## Abre la puerta del salón del trono cuando todas sus antorchas están
## encendidas con la onda de luz.

@export var torches: Array = []
@export var door: NodePath

var done := false


func _physics_process(_delta: float) -> void:
	if done:
		return
	for t in torches:
		var n := get_node_or_null(t)
		if n == null or not n.on:
			return
	done = true
	var d := get_node_or_null(door)
	if d and d.has_method("set_active"):
		d.set_active(true)
		Fx.shake(2.0, 0.3)
