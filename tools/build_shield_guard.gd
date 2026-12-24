extends "res://tools/build_enemies.gd"
## Guardia con escudo (dibujado con tools/art/draw_shield_guard.py).
##   godot --headless --path . res://tools/build_shield_guard.tscn


func _ready() -> void:
	var tex: Texture2D = load("res://assets/sprites/enemies/shield_guard.png")
	var c := Vector2i(48, 40)
	var f := SpriteFrames.new()
	_add(f, "walk", tex, c, [[0, 0], [1, 0], [2, 0], [3, 0]], 7.0, true)
	_add(f, "open", tex, c, [[0, 0]], 1.0, false)
	_add(f, "alert", tex, c, [[4, 0]], 1.0, false)
	_add(f, "guard", tex, c, [[5, 0], [6, 0]], 3.0, true)
	_add(f, "guard_up", tex, c, [[7, 0]], 1.0, false)
	_add(f, "windup", tex, c, [[8, 0]], 1.0, false)
	_add(f, "slash", tex, c, [[9, 0]], 1.0, false)
	# Cuando el mangual le rompe el escudo.
	_add(f, "bare_walk", tex, c, [[10, 0], [11, 0], [12, 0], [13, 0]], 7.0, true)
	_add(f, "bare_open", tex, c, [[10, 0]], 1.0, false)
	_add(f, "bare_windup", tex, c, [[14, 0]], 1.0, false)
	_add(f, "bare_slash", tex, c, [[15, 0]], 1.0, false)
	var g := _build("shield_guard", "res://scripts/enemies/shield_guard.gd", f, Vector2(10, 24), -19.0,
		{"max_hp": 3, "speed": 20.0, "sight": 90.0})
	var box := Area2D.new()
	box.name = "AttackBox"
	box.position = Vector2(14, -10)
	var bs := CollisionShape2D.new()
	bs.name = "CollisionShape2D"
	var r := RectangleShape2D.new()
	r.size = Vector2(18, 18)
	bs.shape = r
	box.add_child(bs)
	g.add_child(box)
	box.owner = g
	bs.owner = g
	_save(g, "shield_guard")
	print("guardia con escudo generado")
	get_tree().quit()
