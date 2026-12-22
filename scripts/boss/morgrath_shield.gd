extends Node2D
## Escudo oscuro de la forma final de Morgrath: burbuja morada que pulsa.
## Parpadea al parar la espada y se rompe con un orbe devuelto.

var t := 0.0
var flash_t := 0.0
var big := false


func set_big(v: bool) -> void:
	big = v


func flash() -> void:
	flash_t = 1.0


func shatter() -> void:
	visible = false
	for i in 12:
		var a := TAU * i / 12.0
		Fx.debris(get_parent().get_parent(), global_position + Vector2(cos(a), sin(a)) * _r() + Vector2(0, -_r()), Color(0.75, 0.4, 1.0))


func _r() -> float:
	return 44.0 if big else 30.0


func _process(delta: float) -> void:
	t += delta
	flash_t = maxf(0.0, flash_t - delta * 3.0)
	queue_redraw()


func _draw() -> void:
	var r := _r() * (1.0 + 0.03 * sin(t * 4.0))
	var c := Vector2(0, -r * 0.95)
	var a := 0.55 + 0.2 * sin(t * 4.0) + flash_t * 0.4
	draw_circle(c, r, Color(0.45, 0.15, 0.7, 0.12 + flash_t * 0.2))
	draw_arc(c, r, 0.0, TAU, 48, Color(0.8, 0.45, 1.0, a), 2.0, true)
	draw_arc(c, r, t * 1.5, t * 1.5 + 0.9, 10, Color(1, 0.85, 1, a), 2.5, true)
