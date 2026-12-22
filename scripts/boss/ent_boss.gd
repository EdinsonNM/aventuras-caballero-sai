extends CharacterBody2D
## Ent corrupto, el árbol maldito de Morgrath (jefe del Bosque Marchito).
## Fase 1: golpe de rama a quien se acerque y raíces bajo los pies de Sai.
## Fase 2 (mitad de vida): se enfurece, ataca más rápido, lanza más raíces
## y llama a dos fuegos fatuos.

signal hp_changed(hp: int, max_hp: int)
signal phase_changed(phase: int)
signal defeated

const SHEET_A := preload("res://assets/sprites/boss/ent_a.png")
const SHEET_B := preload("res://assets/sprites/boss/ent_b.png")
const ROOT := preload("res://scripts/props/root_spike.gd")
const WISP := preload("res://scenes/enemies/wisp.tscn")

@export var max_hp := 24
@export var slam_reach := 110.0

enum { SLEEP, IDLE, WINDUP, SLAM, ROOTS, ROAR, DEAD }
var mode := SLEEP
var hp := 24
var phase := 1
var timer := 0.0
var dead := false
var roots_left := 0
var root_timer := 0.0
var flash_t := 0.0

var sprite: AnimatedSprite2D
var slam_box: Area2D
var hitbox: Area2D


const V := preload("res://scripts/boss/boss_voice.gd")
const WHO := "Ent Corrupto"
const COLOR := Color(0.75, 1.0, 0.55)
const TAUNTS := ["¡Raíces, atrapadlo!", "Este bosque es de Morgrath.", "¡Vuelve a tu pradera, caballero!", "Mis raíces lo sienten todo..."]
var taunt_cd := 4.0
var hurt_cd := 0.0


func _taunt() -> void:
	if taunt_cd <= 0.0 and randf() < 0.4:
		taunt_cd = 7.0
		V.say(self, WHO, TAUNTS.pick_random(), COLOR, 1.6, false)


func _ready() -> void:
	add_to_group("jefes")
	hp = max_hp
	collision_layer = 4
	collision_mask = 0
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(30, 56)
	cs.shape = r
	cs.position = Vector2(0, -28)
	add_child(cs)
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = _frames()
	sprite.centered = true
	add_child(sprite)
	_play("idle")
	hitbox = Area2D.new()
	hitbox.collision_layer = 0
	hitbox.collision_mask = 2
	var hs := CollisionShape2D.new()
	var hr := RectangleShape2D.new()
	hr.size = Vector2(26, 50)
	hs.shape = hr
	hs.position = Vector2(0, -26)
	hitbox.add_child(hs)
	add_child(hitbox)
	slam_box = Area2D.new()
	slam_box.collision_layer = 0
	slam_box.collision_mask = 2
	var ss := CollisionShape2D.new()
	var sr := RectangleShape2D.new()
	sr.size = Vector2(slam_reach - 14.0, 26)
	ss.shape = sr
	ss.position = Vector2(-14.0 - sr.size.x / 2.0, -13)
	slam_box.add_child(ss)
	slam_box.monitoring = false
	add_child(slam_box)


func _frames() -> SpriteFrames:
	var f := SpriteFrames.new()
	f.remove_animation("default")
	var a := Vector2i(SHEET_A.get_width() / 6, SHEET_A.get_height())
	var b := Vector2i(SHEET_B.get_width() / 4, SHEET_B.get_height())
	_add(f, "idle", SHEET_A, a, [0, 1], 2.5, true)
	_add(f, "windup", SHEET_A, a, [2], 1.0, false)
	_add(f, "slam", SHEET_A, a, [3], 1.0, false)
	_add(f, "roots", SHEET_A, a, [4], 1.0, false)
	_add(f, "hurt", SHEET_A, a, [5], 1.0, false)
	_add(f, "idle2", SHEET_B, b, [0], 1.0, true)
	_add(f, "windup2", SHEET_B, b, [1], 1.0, false)
	_add(f, "slam2", SHEET_B, b, [2], 1.0, false)
	_add(f, "dead", SHEET_B, b, [3], 1.0, false)
	return f


func _add(f: SpriteFrames, anim: String, tex: Texture2D, cell: Vector2i, cols: Array, fps: float, loop: bool) -> void:
	f.add_animation(anim)
	f.set_animation_speed(anim, fps)
	f.set_animation_loop(anim, loop)
	for c in cols:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(c * cell.x, 0, cell.x, cell.y)
		f.add_frame(anim, at)


## Cambia de animación y coloca el dibujo con el tronco sobre el origen y
## las raíces en el suelo (las dos hojas tienen cuadros de distinto ancho).
func _play(anim: String) -> void:
	if phase == 2 and anim in ["idle", "windup", "slam"]:
		anim += "2"
	var tex := sprite.sprite_frames.get_frame_texture(anim, 0)
	var w := tex.get_width()
	var h := tex.get_height()
	# El tronco está a ~40 px del borde derecho del cuadro.
	sprite.position = Vector2(w / 2.0 - 40.0, -h / 2.0 + 1.0)
	sprite.play(anim)


func awaken() -> void:
	if mode != SLEEP:
		return
	mode = ROAR
	timer = 2.8  # pausa breve para que hable
	Fx.shake(4.0, 0.6)
	hp_changed.emit(hp, max_hp)
	V.sfx(self, "rugido_ent", -2.0)
	V.say(self, WHO, "No deberías estar aquí, caballero... Morgrath me dio este bosque.", COLOR, 1.4)


func _physics_process(delta: float) -> void:
	if dead:
		return
	timer -= delta
	taunt_cd -= delta
	hurt_cd -= delta
	_contact()
	_tick_roots(delta)
	if flash_t > 0.0:
		flash_t -= delta
	match mode:
		SLEEP:
			return
		ROAR:
			if timer <= 0.0:
				_idle()
		IDLE:
			if timer <= 0.0:
				_choose()
		WINDUP:
			if int(timer * 10.0) % 2 == 0:
				sprite.position.x += randf_range(-0.6, 0.6)
			if timer <= 0.0:
				_slam()
		SLAM:
			if timer > 0.25:
				for b in slam_box.get_overlapping_bodies():
					if b.is_in_group("jugador") and b.has_method("take_hit"):
						b.take_hit(1, global_position)
			if timer <= 0.0:
				slam_box.monitoring = false
				_idle()
		ROOTS:
			if timer <= 0.0 and roots_left <= 0:
				_idle()


func _idle() -> void:
	mode = IDLE
	timer = 1.3 if phase == 1 else 0.8
	_play("idle")


func _choose() -> void:
	var p := _player()
	if p == null:
		_idle()
		return
	var dx := global_position.x - p.global_position.x
	if dx > -10.0 and dx < slam_reach and absf(p.global_position.y - global_position.y) < 40.0:
		mode = WINDUP
		timer = 0.9 if phase == 1 else 0.6
		_play("windup")
		V.sfx(self, "crujido_madera", -3.0)
	else:
		mode = ROOTS
		timer = 1.6 if phase == 1 else 1.3
		roots_left = 3 if phase == 1 else 5
		root_timer = 0.3
		_play("roots")
		V.sfx(self, "crujido_madera", -5.0, 0.8)
		_taunt()


func _slam() -> void:
	mode = SLAM
	timer = 0.6
	_play("slam")
	slam_box.monitoring = true
	Fx.shake(4.0, 0.25)
	V.sfx(self, "golpe_suelo", -1.0)
	for i in 6:
		Fx.dust(get_parent(), position + Vector2(-20 - i * 14, 0), 3)
	if phase == 2:
		_spawn_root(global_position.x - slam_reach - 10.0)
		_spawn_root(global_position.x - slam_reach - 40.0)


func _tick_roots(delta: float) -> void:
	if roots_left <= 0:
		return
	root_timer -= delta
	if root_timer > 0.0:
		return
	roots_left -= 1
	root_timer = 0.45 if phase == 1 else 0.3
	var p := _player()
	if p:
		_spawn_root(p.global_position.x + (randf_range(-12, 12) if phase == 2 else 0.0))


func _spawn_root(x: float) -> void:
	var r := Area2D.new()
	r.set_script(ROOT)
	r.one_shot = true
	r.warn_time = 0.6 if phase == 1 else 0.45
	r.up_time = 0.7
	var y := _ground_at(x)
	V.sfx(self, "raices", -6.0)
	get_parent().add_child(r)
	r.global_position = Vector2(x, y)


func _ground_at(x: float) -> float:
	var space := get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(Vector2(x, global_position.y - 60), Vector2(x, global_position.y + 80))
	q.collision_mask = 1
	var hit := space.intersect_ray(q)
	return hit.position.y if hit else global_position.y


func _contact() -> void:
	for b in hitbox.get_overlapping_bodies():
		if b.is_in_group("jugador") and b.has_method("take_hit"):
			b.take_hit(1, global_position)
			# Rebota si cayó encima.
			if b.global_position.y < global_position.y - 40.0:
				b.velocity.y = -260.0


func take_damage(amount: int, _from_pos: Vector2) -> void:
	if dead or mode == SLEEP:
		return
	hp = maxi(0, hp - amount)
	hp_changed.emit(hp, max_hp)
	Fx.flash(sprite, Color(3, 2.2, 2.2), 0.12)
	if hurt_cd <= 0.0:
		hurt_cd = 0.25
		V.sfx(self, "jefe_dolor", -5.0, 0.8)
	Fx.hit_spark(get_parent(), position + Vector2(randf_range(-8, 8), -30))
	if hp <= 0:
		_die()
	elif phase == 1 and hp <= max_hp / 2:
		_enrage()
	elif mode == IDLE:
		_play("hurt")
		timer = maxf(timer, 0.35)
		get_tree().create_timer(0.3, false).timeout.connect(func():
			if mode == IDLE and not dead:
				_play("idle"))


func _enrage() -> void:
	phase = 2
	phase_changed.emit(2)
	mode = ROAR
	timer = 1.2
	roots_left = 0
	slam_box.monitoring = false
	_play("idle")
	Fx.shake(5.0, 0.7)
	Fx.explosion(get_parent(), position + Vector2(0, -30), 30.0, false)
	V.sfx(self, "cambio_fase", -2.0, 0.8)
	V.say(self, WHO, "¡Me has enfadado! ¡Las raíces de Morgrath te tragarán!", COLOR, 1.4)
	for k in [-1, 1]:
		var w: Node2D = WISP.instantiate()
		w.position = position + Vector2(-60 + k * 30, -50)
		get_parent().add_child.call_deferred(w)


func _die() -> void:
	dead = true
	mode = DEAD
	roots_left = 0
	slam_box.monitoring = false
	collision_layer = 0
	hitbox.set_deferred("monitoring", false)
	sprite.play("dead")
	_play("dead")
	Fx.shake(6.0, 0.9)
	V.sfx(self, "jefe_cae", -2.0, 0.85)
	V.say(self, WHO, "Morgrath... me ha... abandonado...", COLOR, 2.0)
	for i in 5:
		get_tree().create_timer(0.15 * i, false).timeout.connect(func():
			Fx.puff(get_parent(), position + Vector2(randf_range(-30, 20), randf_range(-50, -5)), Color(0.75, 0.5, 0.9)))
	# Los fuegos fatuos se apagan con él.
	for e in get_tree().get_nodes_in_group("enemigos"):
		if e.has_method("die") and e.get_script() and str(e.get_script().resource_path).ends_with("wisp.gd"):
			e.die()
	await get_tree().create_timer(1.2, false).timeout
	defeated.emit()


func _player() -> Node2D:
	return get_tree().get_first_node_in_group("jugador") as Node2D
