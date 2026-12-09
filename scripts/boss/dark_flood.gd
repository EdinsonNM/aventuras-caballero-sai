extends Area2D
## Inundación oscura de Morgrath (fase 2 y 3): cubre el suelo del salón.
## Estado 0 = nada, 1 = aviso (burbujea), 2 = activa (hace daño).

var width := 300.0
var state := 0
var t := 0.0


func set_state(s: int) -> void:
	state = s
	set_deferred("monitoring", s == 2)
	queue_redraw()


func _process(delta: float) -> void:
	t += delta
	if state > 0:
		queue_redraw()


func _draw() -> void:
	if state == 0:
		return
	var h := 16.0 if state == 2 else 4.0
	var col := Color(0.4, 0.1, 0.6, 0.75) if state == 2 else Color(0.6, 1.0, 0.5, 0.25 + 0.2 * sin(t * 18.0))
	var pts := PackedVector2Array()
	var steps := int(width / 8.0)
	for i in steps + 1:
		var x := -width / 2.0 + i * 8.0
		pts.append(Vector2(x, 8.0 - h + sin(t * 5.0 + i * 0.7) * (2.0 if state == 2 else 0.5)))
	pts.append(Vector2(width / 2.0, 8.0))
	pts.append(Vector2(-width / 2.0, 8.0))
	draw_colored_polygon(pts, col)
	if state == 2:
		for i in range(0, steps, 3):
			var x := -width / 2.0 + i * 8.0 + fmod(t * 20.0 + i * 13.0, 8.0)
			draw_circle(Vector2(x, 8.0 - h + 3.0 + fmod(t * 9.0 + i, 6.0)), 1.5, Color(0.8, 0.5, 1.0, 0.8))
