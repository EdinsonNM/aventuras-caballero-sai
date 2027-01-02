extends Node2D
## Globo en el que Sai baja a la fábrica. El origen es donde va Sai, dentro de
## la cesta. Sai lo trata como al caballo (seat, stumble, run_away); quien lo
## mueve es descent.gd, o balloon_exit.gd al salir de los techos.

const CU := preload("res://scripts/castle/castle_util.gd")
const TEX := preload("res://assets/sprites/factory/ride_balloon.png")
const BASKET := preload("res://assets/sprites/factory/basket.png")
const FLAME := preload("res://assets/sprites/factory/burner.png")
## Del origen a lo alto del dibujo.
const TOP := 82.0
## Capa de las cosas que solo chocan con el globo (las grúas).
const CRANE_LAYER := 256

## Sai puede pelear en él (falso mientras despega solo).
var steerable := false
## El quemador está encendido.
var burning := false
var tilt := 0.0
var hull: Area2D
var art: Node2D
var flame: Sprite2D
var t := 0.0
var shake_t := 0.0
## Ya sin Sai: se va hacia arriba.
var loose := false


func _ready() -> void:
	art = Node2D.new()
	add_child(art)
	flame = Sprite2D.new()
	flame.texture = FLAME
	flame.hframes = 2
	flame.position = Vector2(0, -24)
	flame.z_index = 3
	art.add_child(flame)
	var s := Sprite2D.new()
	s.texture = TEX
	s.position = Vector2(0, TEX.get_height() / 2.0 - TOP)
	s.z_index = 4
	art.add_child(s)
	var b := Sprite2D.new()
	b.texture = BASKET
	b.position = Vector2(0, 12)
	b.z_index = 6  # por delante de las piernas de Sai
	art.add_child(b)
	hull = Area2D.new()
	hull.collision_layer = 0
	hull.collision_mask = 4 | CRANE_LAYER
	add_child(hull)
	# Más pequeño que el dibujo: rozar la tela no cuenta.
	var c := CircleShape2D.new()
	c.radius = 23.0
	_shape(c, Vector2(0, -52))
	var r := RectangleShape2D.new()
	r.size = Vector2(28, 26)
	_shape(r, Vector2(0, 4))


func _shape(shape: Shape2D, at: Vector2) -> void:
	var cs := CollisionShape2D.new()
	cs.shape = shape
	cs.position = at
	hull.add_child(cs)


func _process(delta: float) -> void:
	t += delta
	shake_t = maxf(shake_t - delta, 0.0)
	flame.visible = burning
	flame.frame = int(t * 14.0) % 2
	var wobble := sin(shake_t * 26.0) * 0.16 * shake_t
	art.rotation = lerpf(art.rotation, tilt + sin(t * 1.3) * 0.025, minf(1.0, 6.0 * delta)) + wobble
	if loose:
		position.y -= 60.0 * delta


## Lo primero peligroso que toca el globo, o null.
func touching() -> Node2D:
	for n: Node2D in hull.get_overlapping_bodies() + hull.get_overlapping_areas():
		if n.is_in_group("peligro_globo") and not n.get("dead"):
			return n
	return null


# ====== LO QUE LE PIDE SAI ======

func seat() -> Vector2:
	return Vector2.ZERO


func stumble() -> void:
	shake_t = 1.0
	CU.sfx(self, "res://assets/sounds/castle/picado.wav", -8.0, 0.8)


func run_away() -> void:
	steerable = false
	burning = false
	loose = true


## Revienta: la tela se deshace y la cesta cae.
func pop() -> void:
	steerable = false
	hull.queue_free()
	CU.sfx(get_parent(), "res://assets/sounds/explosion.wav", -2.0)
	var at := position + Vector2(0, -52)
	Fx.explosion(get_parent(), at, 42.0)
	for c in [Color("d64630"), Color("f0d8b0"), Color("ffd66e")]:
		Fx.debris(get_parent(), at, c)
	var basket: Sprite2D = art.get_child(2)
	art.get_child(1).hide()
	flame.modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(basket, "position", basket.position + Vector2(-46, 260), 1.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(basket, "rotation", -5.0, 1.0)
	tw.chain().tween_callback(queue_free)
