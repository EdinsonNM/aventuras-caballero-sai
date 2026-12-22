extends CharacterBody2D
## Gólem Guardián, protector del tercer fragmento (jefe de las Cuevas Púrpura).
## Fase 1: golpe de puños a quien se acerque, lluvia de cristales sobre Sai y
## terremoto: avisa (el suelo brilla) y lanza ondas de cristal por el suelo
## que hay que saltar (1, 2 o 3 seguidas según la fase).
## Fase 2 (2/3 de vida): se agrieta, embiste de lado a lado y queda aturdido
## al chocar con la pared (momento para atacarle).
## Fase 3 (1/3 de vida): todo más rápido, más cristales y llama a dos bichos
## de cristal.

signal hp_changed(hp: int, max_hp: int)
signal phase_changed(phase: int)
signal defeated

const SHEET_A := preload("res://assets/sprites/boss/guardian_a.png")
const SHEET_B := preload("res://assets/sprites/boss/guardian_b.png")
const SHARD := preload("res://scripts/props/crystal_shard.gd")
const BUG := preload("res://scenes/enemies/crystal_bug.tscn")
const WAVE := preload("res://scripts/props/shockwave.gd")

@export var max_hp := 30
@export var slam_reach := 70.0
@export var charge_speed := 170.0
## Límites de la embestida (x global); los pone el nivel.
@export var arena_left := 0.0
@export var arena_right := 0.0
## Altura (y global) desde la que caen los cristales.
@export var ceiling_y := -200.0

enum { SLEEP, IDLE, WINDUP, SLAM, RAIN, CHARGE_WINDUP, CHARGE, STUN, ROAR, DEAD, QUAKE_WINDUP, QUAKE }
var mode := SLEEP
var hp := 30
var phase := 1
var timer := 0.0
var dead := false
var shards_left := 0
var shard_timer := 0.0
var charge_dir := -1.0
var facing := -1.0
var waves_left := 0
var wave_timer := 0.0
var warn: Polygon2D  # aviso en el suelo antes del terremoto

var sprite: AnimatedSprite2D
var slam_box: Area2D
var hitbox: Area2D


const V := preload("res://scripts/boss/boss_voice.gd")
const WHO := "Gólem Guardián"
const COLOR := Color(0.85, 0.6, 1.0)
const TAUNTS := ["¡Lluvia de cristal!", "Morgrath tiene planes para ti...", "Estas cuevas no perdonan.", "¡Aplastaré tu luz!"]
var taunt_cd := 4.0
var hurt_cd := 0.0


func _taunt(line := "") -> void:
	if taunt_cd <= 0.0 and (line != "" or randf() < 0.4):
		taunt_cd = 7.0
		V.say(self, WHO, line if line != "" else TAUNTS.pick_random(), COLOR, 1.6, false)


func _ready() -> void:
	add_to_group("jefes")
	hp = max_hp
	collision_layer = 4
	collision_mask = 1
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(44, 62)
	cs.shape = r
	cs.position = Vector2(0, -31)
	add_child(cs)
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = _frames()
	add_child(sprite)
	_play("idle")
	hitbox = Area2D.new()
	hitbox.collision_layer = 0
	hitbox.collision_mask = 2
	var hs := CollisionShape2D.new()
	var hr := RectangleShape2D.new()
	hr.size = Vector2(40, 56)
	hs.shape = hr
	hs.position = Vector2(0, -28)
	hitbox.add_child(hs)
	add_child(hitbox)
	slam_box = Area2D.new()
	slam_box.collision_layer = 0
	slam_box.collision_mask = 2
	var ss := CollisionShape2D.new()
	ss.name = "Shape"
	var sr := RectangleShape2D.new()
	sr.size = Vector2(slam_reach, 24)
	ss.shape = sr
	ss.position = Vector2(-slam_reach / 2.0 - 10.0, -12)
	slam_box.add_child(ss)
	slam_box.monitoring = false
	add_child(slam_box)
	if arena_left == 0.0 and arena_right == 0.0:
		arena_left = global_position.x - 320.0
		arena_right = global_position.x + 30.0


func _frames() -> SpriteFrames:
	var f := SpriteFrames.new()
	f.remove_animation("default")
	var a := Vector2i(SHEET_A.get_width() / 6, SHEET_A.get_height())
	var b := Vector2i(SHEET_B.get_width() / 4, SHEET_B.get_height())
	_add(f, "idle", SHEET_A, a, [0, 1], 2.0, true)
	_add(f, "windup", SHEET_A, a, [2], 1.0, false)
	_add(f, "slam", SHEET_A, a, [3], 1.0, false)
	_add(f, "summon", SHEET_A, a, [4], 1.0, false)
	_add(f, "hurt", SHEET_A, a, [5], 1.0, false)
	_add(f, "idle2", SHEET_B, b, [0], 1.0, true)
	_add(f, "charge", SHEET_B, b, [1], 1.0, false)
	_add(f, "stun", SHEET_B, b, [2], 1.0, false)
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


## Cambia de animación con los pies en el origen. En las fases 2 y 3 usa
## el cuerpo agrietado para estar quieto.
func _play(anim: String) -> void:
	if phase >= 2 and anim == "idle":
		anim = "idle2"
	var tex := sprite.sprite_frames.get_frame_texture(anim, 0)
	sprite.position = Vector2(0, -tex.get_height() / 2.0 + 1.0)
	# La embestida está dibujada mirando a la derecha.
	sprite.flip_h = anim == "charge" and charge_dir < 0.0
	sprite.play(anim)


func awaken() -> void:
	if mode != SLEEP:
		return
	mode = ROAR
	timer = 2.8  # pausa breve para que hable
	_play("summon")
	Fx.shake(4.0, 0.6)
	hp_changed.emit(hp, max_hp)
	V.sfx(self, "cambio_fase", -2.0, 0.7)
	V.say(self, WHO, "Nadie profana el santuario de cristal. Morgrath me ordenó guardarlo.", COLOR, 1.4)


func _physics_process(delta: float) -> void:
	if dead:
		return
	timer -= delta
	taunt_cd -= delta
	hurt_cd -= delta
	if warn and warn.visible and mode != QUAKE_WINDUP:
		warn.visible = false
	_contact()
	_tick_shards(delta)
	velocity = Vector2.ZERO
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
				sprite.position.x = randf_range(-0.8, 0.8)
			if timer <= 0.0:
				_slam()
		SLAM:
			if timer > 0.3:
				for b in slam_box.get_overlapping_bodies():
					if b.is_in_group("jugador") and b.has_method("take_hit"):
						b.take_hit(1, global_position)
			if timer <= 0.0:
				slam_box.monitoring = false
				_idle()
		RAIN:
			if timer <= 0.0 and shards_left <= 0:
				_idle()
		CHARGE_WINDUP:
			sprite.position.x = randf_range(-1.0, 1.0)
			if timer <= 0.0:
				mode = CHARGE
				timer = 3.0
				_play("charge")
				V.sfx(self, "embestida", -2.0)
		CHARGE:
			velocity.x = charge_dir * charge_speed * (1.25 if phase == 3 else 1.0)
			move_and_slide()
			if int(timer * 20.0) % 3 == 0:
				Fx.dust(get_parent(), position + Vector2(-charge_dir * 16, 0), 2)
			var hit_wall := is_on_wall() or (charge_dir < 0 and global_position.x <= arena_left) or (charge_dir > 0 and global_position.x >= arena_right)
			if hit_wall or timer <= 0.0:
				# Choca y queda aturdido.
				mode = STUN
				timer = 1.6 if phase == 2 else 1.2
				facing = -charge_dir
				_play("stun")
				Fx.shake(5.0, 0.4)
				V.sfx(self, "choque_pared", -1.0)
				for i in 3:
					_spawn_shard(global_position.x + randf_range(-90, 90))
		STUN:
			if timer <= 0.0:
				_idle()
		QUAKE_WINDUP:
			sprite.position.x = randf_range(-1.2, 1.2)
			if warn:
				warn.color.a = 0.25 + 0.45 * absf(sin(timer * 14.0))
			if timer <= 0.0:
				_quake_slam()
		QUAKE:
			wave_timer -= delta
			if waves_left > 0 and wave_timer <= 0.0:
				_quake_slam()
			elif waves_left <= 0 and timer <= 0.0:
				_idle()


func _idle() -> void:
	mode = IDLE
	timer = [1.2, 0.9, 0.6][phase - 1]
	_play("idle")


func _choose() -> void:
	var p := _player()
	if p == null:
		_idle()
		return
	var dx := p.global_position.x - global_position.x
	facing = signf(dx) if dx != 0.0 else facing
	var shape: CollisionShape2D = slam_box.get_node("Shape")
	shape.position.x = facing * (slam_reach / 2.0 + 10.0)
	if absf(dx) < slam_reach + 10.0 and absf(p.global_position.y - global_position.y) < 40.0:
		mode = WINDUP
		timer = 0.8 if phase == 1 else 0.55
		_play("windup")
		V.sfx(self, "cristales_vibran", -6.0, 0.6)
	elif randf() < [0.35, 0.3, 0.35][phase - 1]:
		_quake_windup()
	elif phase >= 2 and randf() < 0.55:
		mode = CHARGE_WINDUP
		timer = 0.7
		charge_dir = signf(dx)
		_play("idle")
		V.sfx(self, "cambio_fase", -6.0, 1.2)
		_taunt("¡Aparta!")
	else:
		mode = RAIN
		timer = 1.5
		shards_left = [4, 6, 8][phase - 1]
		shard_timer = 0.3
		_play("summon")
		V.sfx(self, "cristales_vibran", -4.0)
		_taunt()


func _slam() -> void:
	mode = SLAM
	timer = 0.6
	_play("slam")
	sprite.position.x = 0.0
	slam_box.monitoring = true
	Fx.shake(5.0, 0.3)
	V.sfx(self, "golpe_suelo", -1.0, 0.85)
	for i in 5:
		Fx.dust(get_parent(), position + Vector2(facing * (14 + i * 12), 0), 3)


## Terremoto: levanta los puños y el suelo de la arena brilla para avisar.
func _quake_windup() -> void:
	mode = QUAKE_WINDUP
	timer = 0.9 if phase == 1 else 0.75
	waves_left = phase  # 1, 2 o 3 ondas seguidas
	_play("windup")
	if warn == null:
		warn = Polygon2D.new()
		warn.top_level = true
		warn.z_index = 2
		var y := global_position.y
		warn.polygon = PackedVector2Array([Vector2(arena_left - 20, y - 2), Vector2(arena_right + 20, y - 2),
			Vector2(arena_right + 20, y + 1), Vector2(arena_left - 20, y + 1)])
		add_child(warn)
	warn.color = Color(1.0, 0.5, 1.0, 0.0)
	warn.visible = true
	V.sfx(self, "cristales_vibran", -3.0, 0.75)
	_taunt("¡Salta si puedes!")
	Fx.shake(1.5, timer)


func _quake_slam() -> void:
	mode = QUAKE
	waves_left -= 1
	wave_timer = 0.75 if phase == 2 else 0.6
	timer = 0.9
	sprite.position.x = 0.0
	_play("slam")
	if warn:
		warn.visible = false
	Fx.shake(6.0, 0.35)
	V.sfx(self, "terremoto", -1.0)
	V.sfx(self, "onda_cristal", -5.0)
	var speed: float = [150.0, 175.0, 200.0][phase - 1]
	for d in [-1.0, 1.0]:
		var w := Area2D.new()
		w.set_script(WAVE)
		w.dir = d
		w.speed = speed
		w.min_x = arena_left - 30.0
		w.max_x = arena_right + 30.0
		get_parent().add_child(w)
		w.global_position = global_position + Vector2(d * 26.0, 0)
	for i in 6:
		Fx.dust(get_parent(), position + Vector2(randf_range(-30, 30), 0), 3)


func _tick_shards(delta: float) -> void:
	if shards_left <= 0:
		return
	shard_timer -= delta
	if shard_timer > 0.0:
		return
	shards_left -= 1
	shard_timer = [0.42, 0.32, 0.24][phase - 1]
	var p := _player()
	if p:
		_spawn_shard(p.global_position.x + randf_range(-20, 20) * (phase - 1))


func _spawn_shard(x: float) -> void:
	var s := Area2D.new()
	s.set_script(SHARD)
	s.warn_time = 0.7 if phase == 1 else 0.5
	s.ground_y = _ground_at(x)
	get_parent().add_child(s)
	s.global_position = Vector2(x, ceiling_y)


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
			if b.global_position.y < global_position.y - 40.0:
				b.velocity.y = -260.0


func take_damage(amount: int, _from_pos: Vector2) -> void:
	if dead or mode in [SLEEP, ROAR]:
		return
	# Aturdido tras chocar recibe el doble.
	if mode == STUN:
		amount *= 2
	hp = maxi(0, hp - amount)
	hp_changed.emit(hp, max_hp)
	Fx.flash(sprite, Color(3, 2.2, 3.0), 0.12)
	if hurt_cd <= 0.0:
		hurt_cd = 0.25
		V.sfx(self, "jefe_dolor", -5.0, 0.7)
	Fx.hit_spark(get_parent(), position + Vector2(randf_range(-10, 10), -34))
	if hp <= 0:
		_die()
	elif phase == 1 and hp <= max_hp * 2 / 3:
		_next_phase(2)
	elif phase == 2 and hp <= max_hp / 3:
		_next_phase(3)
	elif mode == IDLE:
		_play("hurt")
		timer = maxf(timer, 0.3)
		get_tree().create_timer(0.25, false).timeout.connect(func():
			if mode == IDLE and not dead:
				_play("idle"))


func _next_phase(n: int) -> void:
	phase = n
	phase_changed.emit(n)
	mode = ROAR
	timer = 1.2
	shards_left = 0
	slam_box.monitoring = false
	_play("idle")
	if n == 3:
		sprite.self_modulate = Color(1.15, 0.85, 0.95)
	Fx.shake(5.0, 0.7)
	Fx.explosion(get_parent(), position + Vector2(0, -34), 30.0, false)
	V.sfx(self, "cambio_fase", -2.0, 0.75 if n == 2 else 0.9)
	V.say(self, WHO, "¡Me has agrietado! ¡Ahora sentirás mi fuerza!" if n == 2 else "¡Por Morgrath! ¡Las cuevas temblarán contigo!", COLOR, 1.4)
	if n == 3:
		for k in [-1, 1]:
			var bug: Node2D = BUG.instantiate()
			bug.position = position + Vector2(-90 + k * 40, -6)
			get_parent().add_child.call_deferred(bug)


func _die() -> void:
	dead = true
	mode = DEAD
	shards_left = 0
	waves_left = 0
	if warn:
		warn.visible = false
	for w in get_tree().get_nodes_in_group("ondas_choque"):
		w.queue_free()
	slam_box.monitoring = false
	collision_layer = 0
	hitbox.set_deferred("monitoring", false)
	sprite.self_modulate = Color.WHITE
	_play("stun")
	Fx.shake(6.0, 0.9)
	V.sfx(self, "jefe_cae", -2.0, 0.75)
	V.say(self, WHO, "Morgrath... me mintió... La luz... era buena...", COLOR, 2.0)
	for i in 6:
		get_tree().create_timer(0.15 * i, false).timeout.connect(func():
			Fx.puff(get_parent(), position + Vector2(randf_range(-30, 30), randf_range(-60, -5)), Color(0.8, 0.55, 1.0)))
	await get_tree().create_timer(0.7, false).timeout
	_play("dead")
	# Los bichos de cristal caen con él.
	for e in get_tree().get_nodes_in_group("enemigos"):
		if e.has_method("die") and e.get_script() and str(e.get_script().resource_path).ends_with("crystal_bug.gd"):
			e.die()
	await get_tree().create_timer(0.8, false).timeout
	defeated.emit()


func _player() -> Node2D:
	return get_tree().get_first_node_in_group("jugador") as Node2D
