extends Node2D
## Rueda del Tanque Gigante que se estira con un brazo: sube desde la oruga,
## se pone encima de una marca (aviso) y cae de arriba abajo. Atraviesa los
## andamios sin romperlos.

const WHEEL := preload("res://assets/sprites/boss/giant_tank/wheel.png")
const SEGMENT := preload("res://assets/sprites/boss/giant_tank/segment.png")
const V := preload("res://scripts/boss/boss_voice.gd")
const LINKS := 22
const RADIUS := 15.0
const TOP := -182.0
const HALF := 19.0

enum { REST, RISE, HOLD, FALL, STUCK, BACK }
var mode := REST
var boss: Node2D
## Dónde va montada, visto desde el tanque (mirando a la derecha).
var slot := Vector2.ZERO
var t := 0.0
var rate := 1.0
var target_x := 0.0
var at := Vector2.ZERO  # global
var from := Vector2.ZERO
var wheel: Sprite2D
var links: Array[Sprite2D] = []
var mark: Polygon2D
var hole: Polygon2D


func _ready() -> void:
	z_index = 5
	hole = Polygon2D.new()
	hole.polygon = _oval(13.0, 13.0)
	hole.color = Color("16121f")
	hole.z_index = -2
	add_child(hole)
	mark = Polygon2D.new()
	mark.polygon = _oval(HALF, 3.0)
	mark.color = Color(0.95, 0.15, 0.1, 0.6)
	mark.z_index = -2
	add_child(mark)
	for k in LINKS:
		var s := Sprite2D.new()
		s.texture = SEGMENT
		add_child(s)
		links.append(s)
	wheel = Sprite2D.new()
	wheel.texture = WHEEL
	add_child(wheel)
	visible = false


func _oval(w: float, h: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 20:
		pts.append(Vector2(cos(TAU * i / 20.0) * w, sin(TAU * i / 20.0) * h))
	return pts


func busy() -> bool:
	return mode != REST


func home() -> Vector2:
	return boss.global_position + boss.side(slot)


func strike(x: float, speed: float) -> void:
	if busy():
		return
	target_x = x
	rate = speed
	from = home()
	at = from
	visible = true
	_set_mode(RISE)
	V.sfx(self, "robot_servo", -5.0, 1.2)


func stop() -> void:
	mode = REST
	visible = false


func _set_mode(m: int) -> void:
	mode = m
	t = 0.0


func _physics_process(delta: float) -> void:
	if mode == REST:
		return
	t += delta * rate
	var floor_y: float = boss.global_position.y
	var up := Vector2(target_x, floor_y + TOP)
	match mode:
		RISE:
			var k := smoothstep(0.0, 1.0, t / 0.55)
			at = Vector2(lerpf(from.x, up.x, k * k), lerpf(from.y, up.y, sqrt(k)))
			if t >= 0.55:
				_set_mode(HOLD)
		HOLD:
			at = up + Vector2(randf_range(-1.0, 1.0), 0)
			if t >= 0.6:
				_set_mode(FALL)
				V.sfx(self, "robot_misil", -9.0, 0.7)
		FALL:
			at.y += 620.0 * rate * delta
			_hit()
			if at.y >= floor_y - RADIUS:
				at.y = floor_y - RADIUS
				_set_mode(STUCK)
				Fx.shake(4.0, 0.2)
				Fx.dust(boss.get_parent(), at + Vector2(0, RADIUS) - boss.get_parent().global_position, 8)
				V.sfx(self, "golpe_suelo", -4.0, 1.1)
		STUCK:
			if t < 0.1:
				_hit()
			if t >= 0.5:
				from = at
				_set_mode(BACK)
		BACK:
			var k := smoothstep(0.0, 1.0, t / 0.6)
			at = from.lerp(home(), k) - Vector2(0, sin(k * PI) * 70.0)
			if t >= 0.6:
				stop()
	_draw_arm(floor_y)


func _hit() -> void:
	var p := get_tree().get_first_node_in_group("jugador") as Node2D
	if p == null:
		return
	var d := p.global_position - at
	if absf(d.x) < HALF and d.y > -18.0 and d.y < RADIUS + 8.0:
		p.take_hit(1, at)


func _draw_arm(floor_y: float) -> void:
	var a := home()
	hole.global_position = a
	mark.global_position = Vector2(target_x, floor_y - 1.0)
	mark.visible = mode in [RISE, HOLD, FALL]
	mark.modulate.a = 0.6 + 0.4 * sin(t * 26.0)
	wheel.global_position = at
	wheel.rotation += 0.35 if mode in [RISE, HOLD, FALL] else -0.15
	# Codo por arriba: el brazo hace un arco desde la oruga.
	var elbow := Vector2(a.x, minf(at.y, a.y) - 30.0)
	for k in LINKS:
		var q := (k + 0.5) / LINKS
		links[k].global_position = a.lerp(elbow, q).lerp(elbow.lerp(at, q), q).round()
		links[k].visible = links[k].global_position.distance_to(at) > 10.0
