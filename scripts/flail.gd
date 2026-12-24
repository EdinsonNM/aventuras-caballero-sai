extends Node2D
## Cadena y bola del mangual durante un golpe: la bola sube por detrás de Sai,
## pasa por encima y sale disparada hacia delante hasta su alcance. Solo es el
## dibujo; el daño lo lleva Sai, como con la espada.

const BALL := preload("res://assets/sprites/merchant/flail_ball.png")
## Punta del mango en cada parte del golpe (ver with_flail en draw_merchant.py).
const TIP_UP := Vector2(6.5, -8)
const TIP_OUT := Vector2(12, -1.5)
const LINK := 3.0
## Partes del golpe: hasta aquí coge impulso, sale, y luego vuelve.
const WINDUP := 0.25
const OUT := 0.5

var facing := 1
var time := 0.46
## Hasta dónde llega el borde de la bola, desde el centro de Sai.
var reach := 48.0

var _t := 0.0
var _trail: Array[Vector2] = []


func _ready() -> void:
	z_index = 6
	scale.x = facing


func _physics_process(delta: float) -> void:
	_t += delta
	_trail.push_front(_ball())
	if _trail.size() > 5:
		_trail.pop_back()
	queue_redraw()


func _tip() -> Vector2:
	return TIP_UP if _t / time < WINDUP else TIP_OUT


func _ball() -> Vector2:
	var k := _t / time
	if k < WINDUP:
		# De detrás de la espalda a lo alto.
		var a := lerpf(-PI * 1.05, -PI * 0.45, k / WINDUP)
		return TIP_UP + Vector2(cos(a), sin(a)) * 11.0
	var far := Vector2(maxf(reach - 4.0, 6.0), -1.0)
	if k < OUT:
		var q := (k - WINDUP) / (OUT - WINDUP)
		q = 1.0 - (1.0 - q) * (1.0 - q)
		var from := TIP_UP + Vector2(2, -11)
		return from.lerp(far, q) + Vector2(0, -7.0 * sin(q * PI))
	# Vuelve colgando.
	var b := (k - OUT) / (1.0 - OUT)
	return far.lerp(TIP_OUT + Vector2(1, 6), b * b) + Vector2(0, 5.0 * sin(b * PI))


func _draw() -> void:
	for i in range(1, _trail.size()):
		draw_line(_trail[i - 1], _trail[i], Color(1, 1, 1, 0.45 - 0.08 * i), 5.0 - i)
	var ball := _ball()
	var tip := _tip()
	var n := maxi(int(tip.distance_to(ball) / LINK), 1)
	for i in n:
		var p := tip.lerp(ball, float(i) / n).round()
		draw_rect(Rect2(p - Vector2(1.5, 1.5), Vector2(3, 3)), Color(0.05, 0.03, 0.06))
		draw_rect(Rect2(p - Vector2(0.5, 0.5), Vector2(1.5, 1.5)), Color(0.89, 0.92, 0.96) if i % 2 == 0 else Color(0.59, 0.63, 0.71))
	draw_texture(BALL, ball - BALL.get_size() / 2.0)
