extends "res://scripts/props/vine.gd"
## Gancho de grúa: una cadena de la que Sai se cuelga y se balancea, como en
## las lianas. El origen es lo alto de la cadena. El brazo se apoya en un pilar
## que llega hasta el techo.

const HOOK := preload("res://assets/sprites/factory/hook.png")
const GIRDER := preload("res://assets/sprites/factory/crane.png")
const TOWER := preload("res://scripts/descent/crane_tower.gd")
const ARM := Vector2(-60, -12)

## Dónde está el pilar, respecto a la cadena, y lo que baja hasta el techo.
@export var mast := Vector2(-120, 116)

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
	g.position = ARM
	g.z_index = -1
	add_child(g)
	var half := GIRDER.get_width() / 2.0
	var tower := TOWER.new()
	tower.position = Vector2(mast.x, ARM.y)
	tower.height = mast.y - ARM.y
	tower.base = true
	tower.front = ARM.x + half - mast.x
	tower.back = mast.x - ARM.x + half
	tower.z_index = -2
	add_child(tower)
	hook = Sprite2D.new()
	hook.texture = HOOK
	add_child(hook)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	hook.position = Vector2(sin(angle), cos(angle)) * length
	hook.rotation = -angle
