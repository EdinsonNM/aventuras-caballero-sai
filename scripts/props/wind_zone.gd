extends Node2D
## Zona de viento de los techos: sopla a ráfagas y empuja a Sai, sobre todo en
## el aire. Antes de cada ráfaga avisa con unas rayas finas y el silbido; a
## favor sirve para saltar más lejos y en contra hay que esperar a que pare.
## El origen es la esquina superior izquierda.

const CU := preload("res://scripts/castle/castle_util.gd")
const VANE := preload("res://assets/sprites/roofs/vane.png")
const STREAKS := 46

@export var size := Vector2(400, 300)
## Empuje en px/s; negativo sopla hacia la izquierda.
@export var force := 80.0
@export var gust_time := 2.4
@export var calm_time := 1.6
@export var warn_time := 0.7
@export var offset := 0.0
## Pies de una veleta (local) que gira hacia donde sopla.
@export var vane_at := Vector2.INF

var t := 0.0
## 0 = calma, 1 = ráfaga entera.
var power := 0.0
var vane: Sprite2D
var _streaks := []


func _ready() -> void:
	add_to_group("viento")
	t = offset
	z_index = 7
	if vane_at != Vector2.INF:
		vane = Sprite2D.new()
		vane.texture = VANE
		vane.position = vane_at - Vector2(0, VANE.get_height() / 2.0 - 1.0)
		vane.z_index = -7
		add_child(vane)
	for i in STREAKS:
		_streaks.append(Vector3(randf() * size.x, randf() * size.y, randf_range(0.7, 1.3)))


func blowing() -> bool:
	return power > 0.5


func _physics_process(delta: float) -> void:
	var before := t
	t = fmod(t + delta, calm_time + gust_time)
	var on := t >= calm_time
	power = move_toward(power, 1.0 if on else 0.0, delta * 4.0)
	var p := CU.player(self)
	var inside: bool = p != null and Rect2(global_position, size).has_point(p.global_position)
	if before < calm_time - warn_time and t >= calm_time - warn_time and inside:
		CU.sfx(self, "res://assets/sounds/viento.wav", -5.0)
	if inside:
		p.wind += force * power


func _process(delta: float) -> void:
	var warn := t > calm_time - warn_time and t < calm_time
	if vane:
		var sway := sin(Time.get_ticks_msec() / 70.0) * 0.1 * power
		vane.flip_h = force < 0.0
		vane.rotation = sway
	var show_ := maxf(power, 0.35 if warn else 0.0)
	if show_ <= 0.0:
		if visible_streaks:
			visible_streaks = false
			queue_redraw()
		return
	visible_streaks = true
	for i in STREAKS:
		var s: Vector3 = _streaks[i]
		s.x = fposmod(s.x + signf(force) * 420.0 * s.z * delta, size.x)
		s.y = fposmod(s.y + 18.0 * delta, size.y)
		_streaks[i] = s
	queue_redraw()


var visible_streaks := false


func _draw() -> void:
	if not visible_streaks:
		return
	var a := maxf(power, 0.3)
	for s: Vector3 in _streaks:
		var length := (10.0 + 26.0 * power) * s.z
		var from := Vector2(s.x, s.y).floor()
		# Se apagan cerca de los bordes de la zona.
		var edge := clampf(minf(s.x, size.x - s.x) / 40.0, 0.0, 1.0)
		draw_line(from, from - Vector2(signf(force) * length, 0), Color(0.85, 0.93, 1.0, 0.5 * a * edge), 1.0)
