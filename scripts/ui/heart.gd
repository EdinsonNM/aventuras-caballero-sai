extends Control
## Corazón pixel art dibujado por código (lleno o vacío; rojo o azul de escudo).

const PATTERN := [
	".##.##.",
	"#######",
	"#######",
	".#####.",
	"..###..",
	"...#...",
]
const PX := 4

var full := true:
	set(v):
		full = v
		queue_redraw()
var blue := false:
	set(v):
		blue = v
		queue_redraw()


func _init() -> void:
	custom_minimum_size = Vector2(PATTERN[0].length() * PX + PX * 2, PATTERN.size() * PX + PX * 2)
	pivot_offset = custom_minimum_size / 2


func _draw() -> void:
	var outline := Color(0.1, 0.05, 0.08)
	var fill := Color(0.95, 0.2, 0.3) if full else Color(0.25, 0.2, 0.25)
	var shine := Color(1, 0.75, 0.75) if full else Color(0.4, 0.35, 0.4)
	if blue and full:
		fill = Color(0.25, 0.6, 1.0)
		shine = Color(0.8, 0.95, 1.0)
	# Contorno: cada píxel lleno pinta un cuadrado mayor detrás.
	for y in PATTERN.size():
		for x in PATTERN[y].length():
			if PATTERN[y][x] == "#":
				draw_rect(Rect2(x * PX, y * PX, PX * 3, PX * 3), outline)
	for y in PATTERN.size():
		for x in PATTERN[y].length():
			if PATTERN[y][x] == "#":
				draw_rect(Rect2((x + 1) * PX, (y + 1) * PX, PX, PX), fill)
	draw_rect(Rect2(2 * PX, 2 * PX, PX, PX), shine)


func pop() -> void:
	var t := create_tween()
	scale = Vector2(1.5, 1.5)
	t.tween_property(self, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
