extends "res://tools/build_enemies.gd"
## Enemigos del Castillo de Morgrath (ChatGPT): caballero oscuro con escudo,
## mago esqueleto que se teletransporta y gárgola que baja en picado.
##   godot --headless --path . res://tools/build_castle_enemies.tscn


func _ready() -> void:
	var dk: Texture2D = load("res://assets/sprites/enemies/dark_knight.png")
	var sm: Texture2D = load("res://assets/sprites/enemies/skeleton_mage.png")
	var ga: Texture2D = load("res://assets/sprites/enemies/gargoyle.png")
	var f := SpriteFrames.new()
	var c := Vector2i(dk.get_width() / 4, dk.get_height())
	_add(f, "walk", dk, c, [[0, 0], [1, 0], [2, 0], [1, 0]], 6.0, true)
	_add(f, "windup", dk, c, [[2, 0]], 1.0, false)
	_add(f, "slash", dk, c, [[3, 0]], 1.0, false)
	var k := _build("dark_knight", "res://scripts/enemies/dark_knight.gd", f, Vector2(12, 24), -c.y / 2.0 + 1.0,
		{"max_hp": 4, "speed": 20.0, "sprite_faces_right": false, "sight": 40.0})
	var box := Area2D.new()
	box.name = "AttackBox"
	box.position = Vector2(14, -10)
	var bs := CollisionShape2D.new()
	bs.name = "CollisionShape2D"
	var r := RectangleShape2D.new()
	r.size = Vector2(18, 18)
	bs.shape = r
	box.add_child(bs)
	k.add_child(box)
	box.owner = k
	bs.owner = k
	_save(k, "dark_knight")

	f = SpriteFrames.new()
	c = Vector2i(sm.get_width() / 4, sm.get_height())
	_add(f, "walk", sm, c, [[0, 0]], 1.0, true)
	_add(f, "cast", sm, c, [[1, 0]], 1.0, true)
	_add(f, "smoke", sm, c, [[2, 0]], 1.0, false)
	_add(f, "hurt", sm, c, [[3, 0]], 1.0, false)
	_save(_build("skeleton_mage", "res://scripts/enemies/skeleton_mage.gd", f, Vector2(10, 20), -c.y / 2.0 + 1.0,
		{"max_hp": 2, "speed": 0.0, "sprite_faces_right": false}), "skeleton_mage")

	f = SpriteFrames.new()
	c = Vector2i(ga.get_width() / 4, ga.get_height())
	_add(f, "walk", ga, c, [[0, 0], [1, 0]], 8.0, true)
	_add(f, "dive", ga, c, [[2, 0]], 1.0, true)
	_add(f, "perch", ga, c, [[3, 0]], 1.0, true)
	var g := _build("gargoyle", "res://scripts/enemies/gargoyle.gd", f, Vector2(16, 14), -c.y / 2.0 + 2.0,
		{"max_hp": 2, "sprite_faces_right": false})
	g.get_node("FloorRay").free()
	_save(g, "gargoyle")
	print("enemigos del castillo generados")
	get_tree().quit()
