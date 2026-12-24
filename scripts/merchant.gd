extends Node2D
## Comerciante con su puesto. Al acercarse Sai lo saluda; con E (o Y en el
## mando) se abre la tienda.

const VILLAGER := preload("res://scenes/villager.tscn")
const BACK := preload("res://assets/sprites/merchant/stall_back.png")
const FRONT := preload("res://assets/sprites/merchant/stall_front.png")
const Shop := preload("res://scripts/ui/shop_menu.gd")
const NEAR := Vector2(84, 40)

var near := false
var shop: CanvasLayer
var man: Node2D


func _ready() -> void:
	_add_layer(BACK, 2)
	man = VILLAGER.instantiate()
	man.kind = "merchant"
	# Subido a un cajón, para que asome por encima del mostrador.
	man.position.y = -7.0
	man.bubble_height = 51.0
	add_child(man)
	_add_layer(FRONT, 4)
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = NEAR
	cs.shape = r
	cs.position = Vector2(0, -NEAR.y / 2.0)
	area.add_child(cs)
	add_child(area)
	area.body_entered.connect(_on_near.bind(true))
	area.body_exited.connect(_on_near.bind(false))
	shop = Shop.new()
	add_child(shop)
	shop.closed.connect(_on_shop_closed)


func _add_layer(tex: Texture2D, z: int) -> void:
	var s := Sprite2D.new()
	s.texture = tex
	s.position = Vector2(0, -tex.get_height() / 2.0 + 1)
	s.z_index = z
	add_child(s)


func _on_near(body: Node2D, inside: bool) -> void:
	if not body.is_in_group("jugador"):
		return
	near = inside
	if near:
		man.spr.play("wave")
		man.say("¡Hola, Sai! Pulsa E para comprar.")
	else:
		man.spr.play("idle")
		man.hush()


func _unhandled_input(event: InputEvent) -> void:
	if near and not get_tree().paused and event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		man.hush()
		shop.open()


func _on_shop_closed() -> void:
	if near:
		man.say("¡Vuelve cuando quieras!")
