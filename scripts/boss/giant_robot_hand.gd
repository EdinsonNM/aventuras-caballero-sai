extends CharacterBody2D
## Puño del Robot Gigante. Flota junto a él y ataca cuando el jefe se lo pide:
##   slam():  sigue a Sai desde arriba (sombra en el suelo), se detiene, cae y
##            queda clavado un momento: ahí se le puede golpear sin peligro.
##   sweep(): baja a un extremo, echa chispas y sale disparado hacia el otro;
##            se esquiva saltando.
## Los golpes que recibe se los pasa al jefe.

const TEX := preload("res://assets/sprites/boss/giant_robot/fist.png")
const V := preload("res://scripts/boss/boss_voice.gd")
const HALF := 23.0
const TALL := 44.0
const HOVER_Y := -112.0

enum { REST, TRACK, HOLD, FALL, STUCK, BACK, WIND, SWEEP, LIMP }

var boss: Node2D
var home := Vector2.ZERO
var mode := REST
var timer := 0.0
var speed := 1.0
var bob := 0.0
var from := Vector2.ZERO
var sweep_dir := -1.0
var spr: Sprite2D
var shadow: Polygon2D
var hurt_t := 0.0


func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	z_index = 3
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(HALF * 2.0, TALL - 4.0)
	cs.shape = r
	cs.position = Vector2(0, -TALL / 2.0)
	add_child(cs)
	spr = Sprite2D.new()
	spr.texture = TEX
	spr.hframes = 2
	spr.position = Vector2(0, -22)
	add_child(spr)
	shadow = Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 20:
		pts.append(Vector2(cos(TAU * i / 20.0) * 26.0, sin(TAU * i / 20.0) * 3.0))
	shadow.polygon = pts
	shadow.visible = false
	shadow.z_index = 2
	boss.add_child.call_deferred(shadow)


func busy() -> bool:
	return mode != REST


## Los puños trabajan en coordenadas del jefe: y = 0 es el suelo.
func slam(rate := 1.0) -> void:
	speed = rate
	mode = TRACK
	timer = 1.0 / rate
	V.sfx(self, "robot_servo", -7.0)


func sweep(rate := 1.0, dir := -1.0) -> void:
	sweep_dir = dir
	speed = rate
	mode = WIND
	timer = 1.15 / rate
	from = position
	V.sfx(self, "robot_servo", -7.0, 0.8)


func go_home() -> void:
	mode = BACK
	timer = 0.55
	from = position
	shadow.visible = false


## El jefe ha caído: el puño se desploma.
func drop() -> void:
	mode = LIMP
	shadow.visible = false
	collision_layer = 0


func _physics_process(delta: float) -> void:
	timer -= delta
	bob += delta
	hurt_t = maxf(hurt_t - delta, 0.0)
	spr.frame = 1 if hurt_t > 0.0 else 0
	spr.position.x = 0.0
	match mode:
		REST:
			position = home + Vector2(0, sin(bob * 2.2 + home.x) * 4.0)
		TRACK:
			var goal: Vector2 = Vector2(boss.reach_x(boss.free_x(self, boss.player_x())), HOVER_Y)
			position = position.lerp(goal, 1.0 - exp(-7.0 * speed * delta))
			_show_shadow()
			if timer <= 0.0:
				mode = HOLD
				timer = 0.32 / speed
		HOLD:
			spr.position.x = randf_range(-1.2, 1.2)
			_show_shadow()
			if timer <= 0.0:
				mode = FALL
				velocity.y = 260.0
		FALL:
			velocity.y += 2600.0 * delta
			position.y = minf(position.y + velocity.y * delta, 0.0)
			_hit_player()
			if position.y >= 0.0:
				_land()
		STUCK:
			if timer <= 0.0:
				go_home()
		BACK:
			var t := clampf(1.0 - timer / 0.55, 0.0, 1.0)
			position = from.lerp(home, smoothstep(0.0, 1.0, t)) + Vector2(0, -26.0 * sin(t * PI))
			if t >= 1.0:
				mode = REST
				bob = 0.0
		WIND:
			var ready_x: float = boss.reach_x(-INF * sweep_dir)
			var k := clampf(1.0 - (timer - 0.6 / speed) / (0.55 / speed), 0.0, 1.0)
			position = from.lerp(Vector2(ready_x, 0), smoothstep(0.0, 1.0, k))
			if k >= 1.0:
				spr.position.x = randf_range(-1.5, 1.5)
				if randf() < 0.4:
					Fx.hit_spark(boss.get_parent(), boss.position + position + Vector2(-sweep_dir * 20, -8))
			if timer <= 0.0:
				mode = SWEEP
				V.sfx(self, "embestida", -2.0, 1.1)
		SWEEP:
			position.x += sweep_dir * 235.0 * speed * delta
			if randf() < 0.5:
				Fx.dust(boss.get_parent(), boss.position + position + Vector2(-sweep_dir * 20, 0), 2)
			_hit_player()
			var edge: float = boss.reach_x(INF * sweep_dir)
			if (position.x - edge) * sweep_dir >= 0.0:
				position.x = edge
				mode = STUCK
				timer = 0.9 / speed
				Fx.shake(4.0, 0.25)
				V.sfx(self, "choque_pared", -3.0)
		LIMP:
			velocity.y += 500.0 * delta
			position.y = minf(position.y + velocity.y * delta, 4.0)
			if position.y >= 4.0:
				velocity.y = 0.0


func _land() -> void:
	velocity = Vector2.ZERO
	mode = STUCK
	timer = 1.35 / speed
	shadow.visible = false
	Fx.shake(5.0, 0.25)
	V.sfx(self, "golpe_suelo", -2.0, 0.9)
	for i in 5:
		Fx.dust(boss.get_parent(), boss.position + position + Vector2(-24 + i * 12, 0), 3)
	boss.on_slam(position.x)


## Avisa en el suelo dónde va a caer: crece y enrojece.
func _show_shadow() -> void:
	shadow.visible = true
	shadow.position = Vector2(position.x, -1)
	var near := 1.0 if mode == HOLD else 1.0 - clampf(timer * speed, 0.0, 1.0)
	shadow.scale.x = 0.5 + 0.5 * near
	shadow.color = Color(0.9, 0.1, 0.1, 0.65) if mode == HOLD else Color(0.1, 0.05, 0.12, 0.25 + 0.3 * near)


func _hit_player() -> void:
	var p := get_tree().get_first_node_in_group("jugador") as Node2D
	if p == null:
		return
	var d := p.global_position - global_position
	# En el barrido la parte de arriba perdona: basta un salto normal.
	var top := 36.0 if mode == SWEEP else TALL + 5.0
	if absf(d.x) < HALF + 4.0 and d.y > -top and d.y < 6.0:
		p.take_hit(1, global_position)


func take_damage(amount: int, from_pos: Vector2) -> void:
	if boss.hit(amount, spr, from_pos):
		hurt_t = 0.12


func take_orb(amount: int) -> void:
	boss.take_orb(amount)
