extends StaticBody2D
## Jaula con un aldeano preso por Morgrath. Con tres golpes (o la onda de
## luz) se rompe: el aldeano sale, da las gracias y suelta monedas.

const CU := preload("res://scripts/castle/castle_util.gd")
const VILLAGER := preload("res://scenes/villager.tscn")
const LINES := [
	"¡Gracias, caballero! ¡Morgrath nos encerró aquí!",
	"¡Libre al fin! Ten, para tu viaje.",
	"¡Eres Sai! ¡Sabía que vendrías!",
	"¡Gracias! ¡Acaba con Morgrath, por favor!",
]

@export var kind := "man"
@export var line := 0
@export var coins := 3

var hp := 3
var broken := false
var prisoner: Node2D
var bars: Node2D


func _ready() -> void:
	add_to_group("jaulas")
	collision_layer = 4  # la espada y la onda la encuentran; Sai la atraviesa
	collision_mask = 0
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(22, 26)
	cs.shape = r
	cs.position = Vector2(0, -13)
	add_child(cs)
	prisoner = VILLAGER.instantiate()
	prisoner.set("kind", kind)
	add_child(prisoner)
	bars = Node2D.new()
	bars.z_index = 4
	add_child(bars)
	var frame := Color("3a3640")
	for p in [[-12, -28, 24, 3], [-12, -2, 24, 3], [-12, -28, 2, 28], [10, -28, 2, 28]]:
		var poly := Polygon2D.new()
		poly.polygon = PackedVector2Array([Vector2(p[0], p[1]), Vector2(p[0] + p[2], p[1]), Vector2(p[0] + p[2], p[1] + p[3]), Vector2(p[0], p[1] + p[3])])
		poly.color = frame
		bars.add_child(poly)
	for x in range(-8, 10, 4):
		var b := Polygon2D.new()
		b.polygon = PackedVector2Array([Vector2(x, -26), Vector2(x + 1, -26), Vector2(x + 1, -2), Vector2(x, -2)])
		b.color = Color("6a6676")
		bars.add_child(b)
	var hook := Polygon2D.new()
	hook.polygon = PackedVector2Array([Vector2(-1, -34), Vector2(1, -34), Vector2(1, -28), Vector2(-1, -28)])
	hook.color = frame
	bars.add_child(hook)


func take_damage(amount: int, _from: Vector2) -> void:
	if broken:
		return
	hp -= maxi(1, amount)
	Fx.hit_spark(get_parent(), global_position + Vector2(0, -14))
	Fx.flash(bars, Color(2, 2, 2), 0.1)
	CU.sfx(self, "res://assets/sounds/tap.wav", -6.0, 0.7)
	if hp <= 0:
		_break()


func _break() -> void:
	broken = true
	collision_layer = 0
	CU.sfx(self, "res://assets/sounds/castle/jaula_rota.wav", -3.0)
	Fx.debris(get_parent(), global_position + Vector2(0, -14), Color("6a6676"))
	var t := create_tween().set_parallel()
	t.tween_property(bars, "position:y", 20.0, 0.4)
	t.tween_property(bars, "modulate:a", 0.0, 0.4)
	await get_tree().create_timer(0.5, false).timeout
	CU.sfx(self, "res://assets/sounds/castle/gracias.wav", -6.0)
	var x := global_position.x
	if prisoner.has_method("thank"):
		prisoner.thank(x, LINES[line % LINES.size()], coins, x - 30.0, x + 30.0)
