extends SceneTree
## Genera scenes/props/lever.tscn (palanca dibujada con polígonos).
##   godot --headless --path . -s res://tools/build_lever.gd

func _initialize() -> void:
	var root := StaticBody2D.new()
	root.name = "Lever"
	root.set_script(load("res://scripts/props/lever.gd"))
	var cs := CollisionShape2D.new()
	cs.name = "CollisionShape2D"
	var r := RectangleShape2D.new()
	r.size = Vector2(14, 18)
	cs.shape = r
	cs.position = Vector2(0, -9)
	root.add_child(cs)
	var stick := Node2D.new()
	stick.name = "Stick"
	stick.position = Vector2(0, -4)
	root.add_child(stick)
	var rod := Polygon2D.new()
	rod.name = "Rod"
	rod.polygon = PackedVector2Array([Vector2(-1, 0), Vector2(1, 0), Vector2(1, -12), Vector2(-1, -12)])
	rod.color = Color("8a8f99")
	stick.add_child(rod)
	var knob := Polygon2D.new()
	knob.name = "Knob"
	knob.polygon = PackedVector2Array([Vector2(-3, -11), Vector2(3, -11), Vector2(3, -16), Vector2(-3, -16)])
	knob.color = Color("d83a3a")
	stick.add_child(knob)
	var base := Polygon2D.new()
	base.name = "Base"
	base.polygon = PackedVector2Array([Vector2(-7, 0), Vector2(7, 0), Vector2(6, -5), Vector2(-6, -5)])
	base.color = Color("5a4636")
	root.add_child(base)
	var plate := Polygon2D.new()
	plate.name = "Plate"
	plate.polygon = PackedVector2Array([Vector2(-4, -5), Vector2(4, -5), Vector2(3, -7), Vector2(-3, -7)])
	plate.color = Color("e0b84a")
	root.add_child(plate)
	for n in [cs, stick, rod, knob, base, plate]:
		n.owner = root
	var ps := PackedScene.new()
	ps.pack(root)
	print("lever: ", ResourceSaver.save(ps, "res://scenes/props/lever.tscn"))
	root.free()
	quit()
