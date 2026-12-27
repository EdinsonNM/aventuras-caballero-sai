extends Node2D
## Agua de un canal del pueblo, con olitas. Solo es dibujo: quien cae se hunde
## hasta la killZone del nivel. El origen es la esquina superior izquierda.

@export var size := Vector2(96, 120)

const DEEP := Color(0.13, 0.3, 0.52, 0.82)
const BODY := Color(0.2, 0.46, 0.7, 0.72)
const FOAM := Color(0.75, 0.92, 1.0, 0.95)

var t := 0.0
var _step := -1


func _ready() -> void:
	# Por delante de Sai: al caer se ve cómo se hunde.
	z_index = 5


func _process(delta: float) -> void:
	t += delta
	var s := int(t * 5.0)
	if s != _step:
		_step = s
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(0, 24, size.x, size.y - 24), DEEP)
	for x in range(0, int(size.x), 2):
		var y := roundf(sin(x * 0.2 + _step * 0.5) * 1.5) + 2.0
		draw_rect(Rect2(x, y, 2, 24 - y), BODY)
		draw_rect(Rect2(x, y, 2, 1), FOAM)
	for i in int(size.x / 16.0):
		var x := fposmod(i * 37.0 + _step, size.x - 8.0)
		draw_rect(Rect2(floorf(x), 9 + i * 13 % 40, 6, 1), Color(FOAM, 0.4))
