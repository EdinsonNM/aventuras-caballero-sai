extends Node2D
## Lo que sostiene a una grúa: el pilar hasta abajo, la cabina con el pico y el
## contrapeso. Solo es dibujo y va por detrás de todo. El origen es el punto del
## brazo por el que pasa el pilar; el brazo apunta hacia `side`.

const MAST := preload("res://assets/sprites/factory/crane_mast.png")
const CAB := preload("res://assets/sprites/factory/crane_cab.png")
const WEIGHT := preload("res://assets/sprites/factory/crane_weight.png")
const BASE := preload("res://assets/sprites/factory/crane_base.png")
const CABLE := Color("3e425c")

## Del brazo al suelo.
@export var height := 100.0
## Con zapata, si se ve dónde apoya.
@export var base := false
@export var side := 1
## De aquí a la punta y a la cola del brazo.
@export var front := 150.0
@export var back := 50.0


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


func _draw() -> void:
	var w := MAST.get_width()
	draw_texture_rect(MAST, Rect2(-w / 2.0, 0, w, height), true)
	if base:
		draw_texture(BASE, Vector2(-BASE.get_width() / 2.0, height - BASE.get_height() + 1.0))
	var top := Vector2(0, 10 - CAB.get_height())
	draw_line(top, Vector2(side * front, -9), CABLE, 1.5)
	draw_line(top, Vector2(-side * back, -9), CABLE, 1.5)
	draw_texture(WEIGHT, Vector2(-side * (back - 14.0) - WEIGHT.get_width() / 2.0, -6))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(side, 1))
	draw_texture(CAB, Vector2(-CAB.get_width() / 2.0, 8 - CAB.get_height()))
