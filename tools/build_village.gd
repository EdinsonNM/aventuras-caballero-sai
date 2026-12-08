extends Node
## Genera scenes/props/village_house.tscn y scenes/villager.tscn a partir de
## los sprites de assets/sprites/village/.
##   godot --headless --path . res://tools/build_village.tscn



func _ready() -> void:
	_villager()
	_house()
	get_tree().quit()


func _house() -> void:
	var tex: Texture2D = load("res://assets/sprites/village/house.png")
	var root := Node2D.new()
	root.name = "VillageHouse"
	root.set_script(load("res://scripts/props/village_house.gd"))
	var spr := Sprite2D.new()
	spr.name = "Sprite2D"
	spr.texture = tex
	spr.hframes = 2
	spr.offset = Vector2(0, -tex.get_height() / 2.0 + 2)
	spr.z_index = -1
	root.add_child(spr)
	var h := float(tex.get_height())
	var fire := _particles("Fire", Vector2(0, -h * 0.78), Vector2(tex.get_width() / 2.0 * 0.32, 3), 36, 0.7,
		Vector2(0, -60), 8.0, 22.0, 2.0, 3.5, [Color(1, 0.95, 0.4), Color(1, 0.55, 0.1), Color(0.8, 0.15, 0.05, 0)])
	root.add_child(fire)
	var smoke := _particles("Smoke", Vector2(0, -h * 0.95), Vector2(10, 2), 14, 1.8,
		Vector2(6, -20), 6.0, 14.0, 3.0, 5.0, [Color(0.35, 0.33, 0.32, 0.7), Color(0.5, 0.5, 0.5, 0.4), Color(0.6, 0.6, 0.6, 0)])
	root.add_child(smoke)
	var door := Marker2D.new()
	door.name = "Door"
	door.position = Vector2(roundf(-0.2 * tex.get_width() / 2.0), 0)
	root.add_child(door)
	for n in [spr, fire, smoke, door]:
		n.owner = root
	_save(root, "res://scenes/props/village_house.tscn")


func _particles(n: String, pos: Vector2, extents: Vector2, amount: int, life: float, grav: Vector2,
		vmin: float, vmax: float, smin: float, smax: float, colors: Array) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.name = n
	p.position = pos
	p.amount = amount
	p.lifetime = life
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = extents
	p.direction = Vector2(0, -1)
	p.spread = 20.0
	p.gravity = grav
	p.initial_velocity_min = vmin
	p.initial_velocity_max = vmax
	p.scale_amount_min = smin
	p.scale_amount_max = smax
	var g := Gradient.new()
	g.set_color(0, colors[0])
	g.set_color(1, colors[2])
	g.add_point(0.45, colors[1])
	p.color_ramp = g
	p.z_index = 1
	return p


func _villager() -> void:
	var tex: Texture2D = load("res://assets/sprites/village/villager.png")
	var cw := tex.get_width() / 4
	var ch := tex.get_height()
	var f := SpriteFrames.new()
	f.remove_animation("default")
	for a in [["idle", [0], 1.0], ["walk", [1, 0, 2, 0], 8.0], ["wave", [3, 0], 3.0]]:
		f.add_animation(a[0])
		f.set_animation_speed(a[0], a[2])
		f.set_animation_loop(a[0], true)
		for i in a[1]:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * cw, 0, cw, ch)
			f.add_frame(a[0], at)
	var root := Node2D.new()
	root.name = "Villager"
	root.set_script(load("res://scripts/villager.gd"))
	var spr := AnimatedSprite2D.new()
	spr.name = "AnimatedSprite2D"
	spr.sprite_frames = f
	spr.animation = &"idle"
	spr.position = Vector2(0, -ch / 2.0 + 2)
	root.add_child(spr)
	spr.owner = root
	_save(root, "res://scenes/villager.tscn")


func _save(root: Node, path: String) -> void:
	var ps := PackedScene.new()
	ps.pack(root)
	print(path, ": ", ResourceSaver.save(ps, path))
	root.free()
