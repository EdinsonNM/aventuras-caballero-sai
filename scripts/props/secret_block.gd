extends "res://scripts/props/breakable.gd"
## Bloque que tapa la entrada de un cuarto secreto: se dibuja con el mismo
## tile del terreno que sustituye y solo lo delatan unas grietas finas.
## Los del suelo se rompen con el ataque en el aire (saltar y golpear).

signal broke

@export var atlas: Texture2D
## Tile del terreno que imita.
@export var tile := Vector2i.ZERO
## Píxeles que el suelo queda por debajo del borde del tile.
@export var top_inset := 0.0
## Está en el suelo: la onda de luz que pasa por encima no lo rompe.
@export var in_floor := false


func _ready() -> void:
	z_index = 1
	var s := Sprite2D.new()
	s.name = "Sprite2D"
	var tex := AtlasTexture.new()
	tex.atlas = atlas
	tex.region = Rect2(Vector2(tile) * 16.0, Vector2(16, 16))
	s.texture = tex
	s.position = Vector2(0, -8)
	add_child(s)
	for pts in [
		[Vector2(-4, -6), Vector2(-1, -2), Vector2(-3, 1), Vector2(1, 5)],
		[Vector2(-1, -2), Vector2(4, -3), Vector2(6, 0)],
	]:
		var crack := Line2D.new()
		crack.points = PackedVector2Array(pts)
		crack.width = 1.0
		crack.default_color = Color(0.03, 0.02, 0.05, 0.6)
		s.add_child(crack)
	var cs := CollisionShape2D.new()
	cs.name = "CollisionShape2D"
	var r := RectangleShape2D.new()
	r.size = Vector2(16, 16.0 - top_inset)
	cs.shape = r
	cs.position = Vector2(0, -8.0 + top_inset / 2.0)
	add_child(cs)
	super()


func take_light(amount: int, from_pos: Vector2) -> void:
	if not in_floor:
		take_damage(amount, from_pos)


func break_apart() -> void:
	if broken:
		return
	super()
	broke.emit()
