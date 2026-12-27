extends AnimatableBody2D
## Robot que maneja el tanque (tank.gd), asomado por la escotilla. Es lo único
## que se puede golpear. Tras cada golpe se esconde un momento.

signal hurt
signal defeated

const TEX := preload("res://assets/sprites/enemies/tank_driver.png")
const LID := preload("res://assets/sprites/enemies/tank_lid.png")
## Escotilla: detrás del centro del tanque y en su techo.
const HATCH := Vector2(-8, -32)
const SHOW_Y := -13.0
const HIDE_Y := 8.0

var max_hp := 3
var hp := max_hp
var dead := false
## Lo que pasa escondido después de un golpe.
var hide_time := 1.3

var hidden_t := 0.0
var _hit_frame := -1
var _t := 0.0
var sprite: Sprite2D
var lid: Sprite2D
var shape: CollisionShape2D


func _init() -> void:
	sync_to_physics = false
	collision_layer = 4  # como los enemigos: espada, flechas y onda de luz
	collision_mask = 0
	# Recorta al robot por la escotilla mientras sube y baja.
	var window := Control.new()
	window.clip_contents = true
	window.position = Vector2(-16, -34)
	window.size = Vector2(32, 34)
	window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(window)
	sprite = Sprite2D.new()
	sprite.texture = TEX
	sprite.hframes = 4
	sprite.position = Vector2(16, 34 + SHOW_Y)
	window.add_child(sprite)
	lid = Sprite2D.new()
	lid.texture = LID
	lid.position = Vector2(0, -2)
	lid.visible = false
	add_child(lid)
	shape = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(16, 22)
	shape.shape = r
	shape.position = Vector2(0, -12)
	add_child(shape)


func face(direction: int) -> void:
	position = Vector2(HATCH.x * direction, HATCH.y)
	sprite.flip_h = direction < 0


func is_hidden() -> bool:
	return hidden_t > 0.0


func just_hit() -> bool:
	return _hit_frame >= 0 and Engine.get_physics_frames() - _hit_frame <= 1


## Sai le cae encima de la cabeza.
func stomped_by(p: Node2D) -> bool:
	if dead or is_hidden():
		return false
	var d := p.global_position - global_position
	return absf(d.x) < 15.0 and d.y < -18.0 and d.y > -36.0


func take_damage(amount: int, _from_pos: Vector2) -> void:
	if dead or is_hidden():
		return
	_hit_frame = Engine.get_physics_frames()
	hp -= amount
	Fx.flash(sprite)
	Fx.hit_spark(get_tree().current_scene if get_tree().current_scene else get_parent(), global_position + Vector2(0, -12))
	if hp <= 0:
		dead = true
		shape.set_deferred("disabled", true)
		_fly_off()
		defeated.emit()
		return
	hidden_t = hide_time
	shape.set_deferred("disabled", true)
	hurt.emit()


func _physics_process(delta: float) -> void:
	if dead:
		return
	_t += delta
	if hidden_t > 0.0:
		hidden_t -= delta
		if hidden_t <= 0.0:
			shape.set_deferred("disabled", false)
	# Un instante con cara de dolor, abajo, y vuelve a asomarse al final.
	var down := hidden_t > 0.0 and hidden_t < hide_time - 0.2
	sprite.frame = 2 if hidden_t > 0.0 else int(_t * 3.0) % 2
	sprite.position.y = move_toward(sprite.position.y, 34 + (HIDE_Y + 8.0 if down else SHOW_Y), 160.0 * delta)
	lid.visible = down and sprite.position.y > 34 + HIDE_Y


## Sale volando de la escotilla, apagado.
func _fly_off() -> void:
	var s := Sprite2D.new()
	s.texture = TEX
	s.hframes = 4
	s.frame = 3
	s.flip_h = sprite.flip_h
	s.z_index = 6
	var world := get_parent().get_parent()
	world.add_child(s)
	s.global_position = global_position + Vector2(0, SHOW_Y)
	sprite.visible = false
	var side := 1.0 if sprite.flip_h else -1.0
	var t := s.create_tween()
	t.tween_method(func(k: float):
		s.position += Vector2(side * 1.4, 0)
		s.offset.y = -90.0 * k + 150.0 * k * k
		s.rotation = side * k * 7.0, 0.0, 1.0, 0.9)
	t.parallel().tween_property(s, "modulate:a", 0.0, 0.25).set_delay(0.65)
	t.tween_callback(s.queue_free)
