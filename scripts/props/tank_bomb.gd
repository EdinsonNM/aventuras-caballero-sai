extends Area2D
## Bomba del Tanque Gigante: vuela hasta la marca, se queda en el suelo con la
## mecha encendida y explota. Un espadazo (o la onda de luz) antes de que
## explote la manda de vuelta contra el tanque.

const TEX := preload("res://assets/sprites/boss/giant_tank/bomb.png")
const V := preload("res://scripts/boss/boss_voice.gd")
const BLAST := 27.0
const REST_Y := 9.0
const BACK_TIME := 0.5

enum { FLY, GROUND, BACK }
var mode := FLY
var boss: Node2D
## Puntos globales de salida y de caída.
var from := Vector2.ZERO
var target := Vector2.ZERO
var fly_time := 1.0
var fuse := 1.7
var damage := 2
var t := 0.0
var spr: Sprite2D
var mark: Polygon2D


func _ready() -> void:
	add_to_group("disparos_tanque")
	add_to_group("bombas")
	collision_layer = 64  # ORB_LAYER de sai.gd: la espada las busca ahí.
	collision_mask = 0
	z_index = 5
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 8.0
	cs.shape = c
	add_child(cs)
	spr = Sprite2D.new()
	spr.texture = TEX
	spr.hframes = 2
	add_child(spr)
	# Marca roja: hasta dónde llega la explosión.
	mark = Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 20:
		pts.append(Vector2(cos(TAU * i / 20.0) * BLAST, sin(TAU * i / 20.0) * 3.0))
	mark.polygon = pts
	mark.color = Color(0.95, 0.15, 0.1, 0.55)
	mark.top_level = true
	mark.z_index = 2
	add_child(mark)
	mark.global_position = target + Vector2(0, -1)
	global_position = from


func _physics_process(delta: float) -> void:
	t += delta
	match mode:
		FLY:
			_arc(from, target - Vector2(0, REST_Y), t / fly_time, 60.0)
			spr.rotation += 7.0 * delta
			if t >= fly_time:
				mode = GROUND
				t = 0.0
				spr.rotation = 0.0
				Fx.dust(get_parent(), position + Vector2(0, REST_Y), 5)
				V.sfx(self, "golpe_suelo", -14.0, 1.5)
		GROUND:
			# Parpadea cada vez más rápido.
			var hot := sin(t * (10.0 + 18.0 * t / fuse)) > 0.0
			spr.frame = 1 if hot else 0
			spr.scale = Vector2.ONE * (1.0 + 0.15 * t / fuse)
			if t >= fuse:
				_explode()
				return
		BACK:
			spr.rotation -= 16.0 * delta
			if not is_instance_valid(boss) or boss.dead:
				queue_free()
				return
			_arc(from, boss.weak_point(), t / BACK_TIME, 34.0)
			if t >= BACK_TIME:
				boss.take_orb(damage)
				_boom()
			return
	mark.modulate.a = 0.6 + 0.4 * sin(t * 14.0)
	for w in get_tree().get_nodes_in_group("luz_temporal"):
		if w.get("dir") != null and w.global_position.distance_to(global_position) < 20.0:
			cut()
			return


func _arc(a: Vector2, b: Vector2, k: float, top: float) -> void:
	k = clampf(k, 0.0, 1.0)
	global_position = a.lerp(b, k) - Vector2(0, sin(k * PI) * top)


## Espadazo de Sai (lo llama sai.gd).
func cut() -> void:
	if mode == BACK or not is_instance_valid(boss) or boss.dead:
		return
	mode = BACK
	t = 0.0
	from = global_position
	mark.visible = false
	spr.frame = 0
	spr.modulate = Color(0.75, 1.1, 1.4)
	Fx.hit_spark(get_parent(), global_position)
	Fx.hitstop(0.04)
	V.sfx(self, "res://assets/sounds/escudo_golpe.wav", -3.0, 1.2)


func _explode() -> void:
	var p := get_tree().get_first_node_in_group("jugador") as Node2D
	if p:
		var d := p.global_position - target
		if absf(d.x) < BLAST and d.y > -36.0:
			p.take_hit(1, target)
	_boom()


func _boom() -> void:
	if is_queued_for_deletion():
		return
	Fx.explosion(get_parent(), position, 26.0, false)
	V.sfx(self, "res://assets/sounds/explosion.wav", -9.0, 1.1)
	queue_free()
