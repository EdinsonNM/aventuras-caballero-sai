extends "res://tools/build_enemies.gd"
## Slime azul gigante y su cría (dibujos: tools/make_blue_slime.gd).
##   godot --headless --path . res://tools/build_blue_slime.tscn


func _ready() -> void:
	const S := "res://scripts/enemies/big_slime.gd"
	_save(_build("slime_blue_small", S, _frames("slime_blue_small"), Vector2(14, 10), -9.0,
		{"max_hp": 1, "sight": 170.0, "hop_speed": 80.0, "hop_force": -180.0, "rest_time": 0.7}), "slime_blue_small")
	_save(_build("slime_blue", S, _frames("slime_blue"), Vector2(30, 22), -18.0,
		{"max_hp": 3, "splits_into": load(DIR + "slime_blue_small.tscn")}), "slime_blue")
	print("slime azul generado")
	get_tree().quit()


func _frames(file: String) -> SpriteFrames:
	var tex: Texture2D = load("res://assets/sprites/enemies/%s.png" % file)
	var c := Vector2i(tex.get_width() / 6, tex.get_height())
	var f := SpriteFrames.new()
	_add(f, "walk", tex, c, [[0, 0], [1, 0], [2, 0], [3, 0]], 6.0, true)
	_add(f, "jump", tex, c, [[4, 0]], 1.0, false)
	_add(f, "dead", tex, c, [[2, 0], [5, 0]], 10.0, false)
	return f
