extends Node2D
## Globo en el que Sai baja a la fábrica: uno de los del pueblo, como los de la
## pelea con el dragón; Sai va colgado de la cuerda. El origen es donde va Sai.
## Él lo trata como al caballo (seat, stumble, run_away); quien lo mueve es
## descent.gd, o balloon_exit.gd al salir de los techos.

const CU := preload("res://scripts/castle/castle_util.gd")
const TEX := preload("res://assets/sprites/roofs/balloon.png")
## De Sai al globo, y la punta de la cuerda que cuelga por debajo.
const ROPE := 32.0
const TAIL := 12.0
## Centro de la tela.
const BAG := Vector2(0, -68)
## Capa de las cosas que solo chocan con el globo (las grúas).
const CRANE_LAYER := 256

## Sai puede pelear en él (falso mientras despega solo).
var steerable := false
## Frenando: la tela se hincha.
var braking := false
var tilt := 0.0
var hull: Area2D
var art: Node2D
var bag: Sprite2D
var rope: Line2D
var knot: Polygon2D
var t := 0.0
var shake_t := 0.0
## Ya sin Sai: se va hacia arriba.
var loose := false


func _ready() -> void:
	art = Node2D.new()
	add_child(art)
	rope = Line2D.new()
	rope.default_color = Color("e8c89a")
	rope.width = 2.5
	art.add_child(rope)
	bag = Sprite2D.new()
	bag.texture = TEX
	# Crece desde abajo al frenar.
	bag.offset = Vector2(0, -TEX.get_height() / 2.0)
	bag.position = Vector2(0, -ROPE)
	art.add_child(bag)
	knot = Polygon2D.new()
	knot.polygon = PackedVector2Array([Vector2(-3, -3), Vector2(3, -3), Vector2(4, 2), Vector2(0, 5), Vector2(-4, 2)])
	knot.color = Color("d6463a")
	art.add_child(knot)
	_sway()
	hull = Area2D.new()
	hull.collision_layer = 0
	hull.collision_mask = 4 | CRANE_LAYER
	add_child(hull)
	# Más pequeño que el dibujo: rozar la tela no cuenta.
	var c := CircleShape2D.new()
	c.radius = 16.0
	_shape(c, BAG)
	var r := RectangleShape2D.new()
	r.size = Vector2(14, 20)
	_shape(r, Vector2.ZERO)


func _shape(shape: Shape2D, at: Vector2) -> void:
	var cs := CollisionShape2D.new()
	cs.shape = shape
	cs.position = at
	hull.add_child(cs)


## La cuerda está tensa hasta Sai; lo que sobra ondea.
func _sway() -> void:
	var end := Vector2(sin(t * 3.0) * 2.5, TAIL)
	rope.points = [Vector2(0, -ROPE - 2), Vector2.ZERO, Vector2(end.x * 0.3, TAIL * 0.5), end]
	knot.position = end


func _process(delta: float) -> void:
	t += delta
	shake_t = maxf(shake_t - delta, 0.0)
	_sway()
	bag.scale = bag.scale.lerp(Vector2(1.14, 1.08) if braking else Vector2.ONE, minf(1.0, 7.0 * delta))
	var wobble := sin(shake_t * 26.0) * 0.16 * shake_t
	art.rotation = lerpf(art.rotation, tilt + sin(t * 1.3) * 0.03, minf(1.0, 6.0 * delta)) + wobble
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
	braking = false
	loose = true


## Revienta: la tela se deshace y la cuerda cae.
func pop() -> void:
	steerable = false
	hull.queue_free()
	CU.sfx(get_parent(), "res://assets/sounds/explosion.wav", -2.0)
	var at := position + BAG
	Fx.explosion(get_parent(), at, 42.0)
	for c in [Color("d64630"), Color("f0d8b0"), Color("ffd66e")]:
		Fx.debris(get_parent(), at, c)
	bag.hide()
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "position", position + Vector2(-40, 250), 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "modulate:a", 0.0, 1.0).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(queue_free)
