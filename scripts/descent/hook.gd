extends "res://scripts/props/vine.gd"
## Gancho de grúa: una cadena de la que Sai se cuelga y se balancea, como en
## las lianas. El origen es lo alto de la cadena.

const HOOK := preload("res://assets/sprites/factory/hook.png")
const GIRDER := preload("res://assets/sprites/factory/crane.png")

var hook: Sprite2D


func _ready() -> void:
	super._ready()
	line.default_color = Color("969eb4")
	line.width = 2.0
	for l in leaves:
		l.queue_free()
	leaves.clear()
	# El brazo del que cuelga.
	var g := Sprite2D.new()
	g.texture = GIRDER
	g.position = Vector2(-60, -12)
	g.z_index = -1
	add_child(g)
	hook = Sprite2D.new()
	hook.texture = HOOK
	add_child(hook)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	hook.position = Vector2(sin(angle), cos(angle)) * length
	hook.rotation = -angle
