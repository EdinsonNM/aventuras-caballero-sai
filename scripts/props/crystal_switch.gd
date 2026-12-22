extends StaticBody2D
## Interruptor de cristal: solo se enciende con la onda de luz (ataque
## cargado). Al encenderse activa sus objetivos (puertas, plataformas).
## Con duration > 0 se vuelve a apagar pasado ese tiempo.

const U := preload("res://scripts/props/cave_util.gd")

signal toggled(on: bool)

@export var targets: Array[NodePath] = []
@export var duration := 0.0

var on := false
var timer := 0.0
var sprite: Sprite2D
var glow: PointLight2D
var hint_cd := 0.0


func _ready() -> void:
	add_to_group("interruptores")
	collision_layer = 4  # la onda de luz busca cuerpos en la capa 4
	collision_mask = 0
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(20, 16)
	cs.shape = r
	cs.position = Vector2(0, -8)
	add_child(cs)
	sprite = U.strip_sprite(U.PROPS, 44, 4, 0)
	add_child(sprite)
	glow = U.light(Color(0.75, 0.45, 1.0), 1.2, 0.5)
	glow.position = Vector2(0, -16)
	add_child(glow)


func take_light(_amount: int, _from: Vector2) -> void:
	set_on(true)


## Un golpe normal no basta: chispa y un tintineo.
func take_damage(_amount: int, _from: Vector2) -> void:
	if on or hint_cd > 0.0:
		return
	hint_cd = 0.5
	Fx.hit_spark(get_parent(), position + Vector2(0, -12))
	U.sfx(self, "res://assets/sounds/tap.wav", 1.6, -10.0)


func set_on(v: bool) -> void:
	if v == on:
		if v:
			timer = duration
		return
	on = v
	timer = duration
	sprite.frame = 1 if on else 0
	glow.color = Color(0.45, 0.9, 1.0) if on else Color(0.75, 0.45, 1.0)
	glow.energy = 1.4 if on else 0.5
	glow.texture_scale = 2.2 if on else 1.2
	if on:
		U.sfx(self, "res://assets/sounds/power_up.wav", 1.4, -8.0)
		Fx.puff(get_parent(), position + Vector2(0, -14), Color(0.55, 0.95, 1.0))
	for p in targets:
		var t := get_node_or_null(p)
		if t and t.has_method("set_active"):
			t.set_active(on)
	toggled.emit(on)


func _physics_process(delta: float) -> void:
	hint_cd = maxf(0.0, hint_cd - delta)
	if not on or duration <= 0.0:
		return
	timer -= delta
	# Parpadea al final para avisar.
	sprite.visible = timer > 1.2 or int(timer * 10.0) % 2 == 0
	if timer <= 0.0:
		sprite.visible = true
		set_on(false)
