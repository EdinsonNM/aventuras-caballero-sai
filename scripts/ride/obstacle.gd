extends Area2D
## Obstáculo del camino a caballo: hay que saltarlo. Si el caballo choca, Sai
## pierde un corazón y el obstáculo se rompe, así nunca corta el paso.

const KINDS := ["tronco", "roca", "espinas", "valla"]
const SIZES := {"tronco": Vector2(18, 11), "roca": Vector2(18, 12), "espinas": Vector2(20, 9), "valla": Vector2(18, 12)}
const COLORS := {"tronco": Color("88583a"), "roca": Color("807c96"), "espinas": Color("6c3c82"), "valla": Color("88583a")}

@export_enum("tronco", "roca", "espinas", "valla") var kind := "tronco"

var broken := false


func _ready() -> void:
	add_to_group("obstaculos")
	collision_layer = 0
	collision_mask = 2
	z_index = 3
	var s := Sprite2D.new()
	s.texture = preload("res://assets/sprites/ride/obstacles.png")
	s.hframes = KINDS.size()
	s.frame = KINDS.find(kind)
	s.position = Vector2(0, -11)
	add_child(s)
	# Más pequeño que el dibujo: rozarlo al saltar no cuenta.
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = SIZES[kind]
	cs.shape = r
	cs.position = Vector2(0, -r.size.y / 2.0)
	add_child(cs)
	body_entered.connect(_on_body_entered)


func _on_body_entered(b: Node) -> void:
	if broken or not b.is_in_group("jugador"):
		return
	broken = true
	b.take_hit.call_deferred(1, global_position)
	Fx.debris(get_parent(), global_position + Vector2(0, -8), COLORS[kind])
	queue_free()
