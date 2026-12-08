extends Node
## Genera las escenas de enemigos en scenes/enemies/ a partir de las tiras
## de sprites. Volver a ejecutar si cambian los sprites:
##   godot --headless --path . res://tools/build_enemies.tscn

const DIR := "res://scenes/enemies/"


func _ready() -> void:
	var slime_green: Texture2D = load("res://assets/sprites/slime_green.png")
	var slime_purple: Texture2D = load("res://assets/sprites/slime_purple.png")
	var zombie: Texture2D = load("res://assets/sprites/zombie.png")
	var zf: Texture2D = load("res://assets/sprites/enemies/zombie_female.png")
	var bat: Texture2D = load("res://assets/sprites/enemies/bat.png")
	var skel: Texture2D = load("res://assets/sprites/enemies/skeleton.png")

	# Slime verde: el más básico, patrulla.
	var f := SpriteFrames.new()
	_add(f, "walk", slime_green, Vector2i(24, 24), [[0, 1], [1, 1], [2, 1], [3, 1]], 8.0, true)
	_add(f, "dead", slime_green, Vector2i(24, 24), [[3, 0], [2, 0], [1, 0], [0, 0]], 10.0, false)
	_save(_build("slime_green", "res://scripts/enemies/enemy_base.gd", f, Vector2(12, 9), -12.0,
		{"max_hp": 1, "speed": 25.0}), "slime_green")

	# Slime morado: salta hacia Sai.
	f = SpriteFrames.new()
	_add(f, "walk", slime_purple, Vector2i(24, 24), [[0, 1], [1, 1], [2, 1], [3, 1]], 8.0, true)
	_add(f, "jump", slime_purple, Vector2i(24, 24), [[2, 2]], 1.0, false)
	_add(f, "dead", slime_purple, Vector2i(24, 24), [[3, 0], [2, 0], [1, 0], [0, 0]], 10.0, false)
	_save(_build("slime_purple", "res://scripts/enemies/hopper.gd", f, Vector2(12, 9), -12.0,
		{"max_hp": 2}), "slime_purple")

	# Zombie verde (pixel art original del juego): patrulla y persigue.
	f = SpriteFrames.new()
	_add(f, "walk", zombie, Vector2i(48, 30), [[0, 3], [1, 3], [2, 3], [3, 3], [4, 3], [0, 4]], 8.0, true)
	_add(f, "idle", zombie, Vector2i(48, 30), [[0, 3]], 1.0, true)
	var z := _build("zombie", "res://scripts/enemies/chaser.gd", f, Vector2(9, 16), -8.0,
		{"max_hp": 2, "speed": 18.0, "chase_speed": 38.0})
	(z.get_node("AnimatedSprite2D") as AnimatedSprite2D).scale = Vector2(0.75, 0.75)
	_save(z, "zombie")

	# Zombie femenino: persigue y ataca.
	f = SpriteFrames.new()
	var cell := Vector2i(44, 34)
	_add(f, "idle", zf, cell, _row(0, 15), 12.0, true)
	_add(f, "walk", zf, cell, _row(15, 10), 12.0, true)
	_add(f, "attack", zf, cell, _row(25, 8), 14.0, false)
	_add(f, "dead", zf, cell, _row(33, 12), 16.0, false)
	_save(_build("zombie_female", "res://scripts/enemies/chaser.gd", f, Vector2(10, 26), -16.0,
		{"max_hp": 3, "speed": 20.0, "chase_speed": 45.0, "attack_range": 20.0}), "zombie_female")

	# Murciélago (ChatGPT): vuela.
	f = SpriteFrames.new()
	_add(f, "walk", bat, Vector2i(23, 18), [[0, 0], [1, 0], [2, 0], [1, 0]], 10.0, true)
	var b := _build("bat", "res://scripts/enemies/flyer.gd", f, Vector2(10, 8), -9.0,
		{"max_hp": 1, "stompable": true})
	b.get_node("FloorRay").free()
	_save(b, "bat")

	# Esqueleto de Morgrath (ChatGPT): patrulla y ataca con espada.
	f = SpriteFrames.new()
	var sc := Vector2i(37, 30)
	_add(f, "walk", skel, sc, [[0, 0], [1, 0], [2, 0], [3, 0]], 7.0, true)
	_add(f, "windup", skel, sc, [[4, 0]], 1.0, false)
	_add(f, "slash", skel, sc, [[5, 0]], 1.0, false)
	var s := _build("skeleton", "res://scripts/enemies/skeleton.gd", f, Vector2(10, 24), -14.0,
		{"max_hp": 3, "speed": 22.0})
	var box := Area2D.new()
	box.name = "AttackBox"
	box.position = Vector2(14, -10)
	var bs := CollisionShape2D.new()
	bs.name = "CollisionShape2D"
	var r := RectangleShape2D.new()
	r.size = Vector2(16, 18)
	bs.shape = r
	box.add_child(bs)
	s.add_child(box)
	box.owner = s
	bs.owner = s
	_save(s, "skeleton")
	# Bosque Marchito (ChatGPT): lobo, araña y fuego fatuo.
	var wolf: Texture2D = load("res://assets/sprites/enemies/wolf.png")
	var spider: Texture2D = load("res://assets/sprites/enemies/spider.png")
	var wisp: Texture2D = load("res://assets/sprites/enemies/wisp.png")
	f = SpriteFrames.new()
	var wc := Vector2i(39, 20)
	_add(f, "idle", wolf, wc, [[0, 0]], 1.0, true)
	_add(f, "walk", wolf, wc, [[1, 0], [2, 0], [3, 0], [2, 0]], 7.0, true)
	_add(f, "run", wolf, wc, [[1, 0], [2, 0], [3, 0]], 14.0, true)
	_add(f, "windup", wolf, wc, [[4, 0]], 1.0, false)
	_add(f, "lunge", wolf, wc, [[5, 0]], 1.0, false)
	_save(_build("wolf", "res://scripts/enemies/wolf.gd", f, Vector2(22, 12), -10.0,
		{"max_hp": 3, "speed": 26.0}), "wolf")

	f = SpriteFrames.new()
	var sc2 := Vector2i(28, 22)
	_add(f, "idle", spider, sc2, [[0, 0], [2, 0]], 3.0, true)
	_add(f, "walk", spider, sc2, [[1, 0], [2, 0]], 6.0, true)
	_add(f, "attack", spider, sc2, [[3, 0]], 1.0, false)
	var sp := _build("spider", "res://scripts/enemies/spider.gd", f, Vector2(14, 12), -11.0,
		{"max_hp": 2})
	sp.get_node("FloorRay").free()
	_save(sp, "spider")

	f = SpriteFrames.new()
	_add(f, "walk", wisp, Vector2i(13, 15), [[0, 0], [1, 0], [2, 0], [3, 0]], 8.0, true)
	var wi := _build("wisp", "res://scripts/enemies/wisp.gd", f, Vector2(10, 10), -7.0,
		{"max_hp": 1})
	wi.get_node("FloorRay").free()
	_save(wi, "wisp")
	# Cuevas Púrpura (ChatGPT): gólem de cristal, gusano de roca y bicho de cristal.
	var golem: Texture2D = load("res://assets/sprites/enemies/golem.png")
	var worm: Texture2D = load("res://assets/sprites/enemies/worm.png")
	var bug: Texture2D = load("res://assets/sprites/enemies/crystal_bug.png")
	f = SpriteFrames.new()
	var gc := Vector2i(44, 30)
	_add(f, "idle", golem, gc, [[0, 0]], 1.0, true)
	_add(f, "walk", golem, gc, [[1, 0], [2, 0], [3, 0], [2, 0]], 5.0, true)
	_add(f, "windup", golem, gc, [[4, 0]], 1.0, false)
	_add(f, "smash", golem, gc, [[5, 0]], 1.0, false)
	_save(_build("golem", "res://scripts/enemies/golem.gd", f, Vector2(22, 26), -15.0,
		{"max_hp": 4, "speed": 14.0, "stompable": false}), "golem")

	f = SpriteFrames.new()
	var wmc := Vector2i(50, 26)
	_add(f, "hidden", worm, wmc, [[0, 0]], 1.0, true)
	_add(f, "rise", worm, wmc, [[1, 0], [2, 0]], 6.0, false)
	_add(f, "bite", worm, wmc, [[2, 0], [3, 0]], 5.0, true)
	_add(f, "sink", worm, wmc, [[1, 0], [0, 0]], 6.0, false)
	_add(f, "walk", worm, wmc, [[0, 0]], 1.0, true)
	var wm := _build("worm", "res://scripts/enemies/worm.gd", f, Vector2(16, 22), -13.0,
		{"max_hp": 2, "speed": 0.0})
	wm.get_node("FloorRay").free()
	_save(wm, "worm")

	f = SpriteFrames.new()
	var bc := Vector2i(24, 16)
	_add(f, "walk", bug, bc, [[0, 0], [1, 0]], 6.0, true)
	_add(f, "curl", bug, bc, [[2, 0]], 1.0, false)
	_add(f, "ball", bug, bc, [[3, 0]], 1.0, true)
	_save(_build("crystal_bug", "res://scripts/enemies/crystal_bug.gd", f, Vector2(14, 11), -8.0,
		{"max_hp": 2, "speed": 20.0}), "crystal_bug")
	print("enemigos generados")
	get_tree().quit()


func _row(start: int, count: int) -> Array:
	var out := []
	for i in count:
		out.append([start + i, 0])
	return out


func _add(f: SpriteFrames, anim: String, tex: Texture2D, cell: Vector2i, frames: Array, fps: float, loop: bool) -> void:
	if not f.has_animation(anim):
		f.add_animation(anim)
	f.set_animation_speed(anim, fps)
	f.set_animation_loop(anim, loop)
	for c in frames:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(c[0] * cell.x, c[1] * cell.y, cell.x, cell.y)
		f.add_frame(anim, at)


## Cuerpo con origen en los pies. size = caja de colisión; sprite_y = posición
## vertical del sprite para que sus pies queden en y = 0.
func _build(node_name: String, script_path: String, frames: SpriteFrames, size: Vector2, sprite_y: float, props: Dictionary) -> CharacterBody2D:
	if frames.has_animation("default"):
		frames.remove_animation("default")
	var root := CharacterBody2D.new()
	root.name = node_name
	root.set_script(load(script_path))
	root.floor_snap_length = 4.0
	for k in props:
		root.set(k, props[k])

	var col := CollisionShape2D.new()
	col.name = "CollisionShape2D"
	var rect := RectangleShape2D.new()
	rect.size = size
	col.shape = rect
	col.position = Vector2(0, -size.y / 2)
	root.add_child(col)

	var spr := AnimatedSprite2D.new()
	spr.name = "AnimatedSprite2D"
	spr.sprite_frames = frames
	spr.animation = &"walk"
	spr.autoplay = "walk"
	spr.position = Vector2(0, sprite_y)
	root.add_child(spr)

	var wall := RayCast2D.new()
	wall.name = "WallRay"
	wall.position = Vector2(0, -size.y / 2)
	wall.target_position = Vector2(size.x / 2 + 3, 0)
	root.add_child(wall)

	var floor_ray := RayCast2D.new()
	floor_ray.name = "FloorRay"
	floor_ray.position = Vector2(size.x / 2 + 2, -2)
	floor_ray.target_position = Vector2(0, 10)
	root.add_child(floor_ray)

	var hit := Area2D.new()
	hit.name = "Hitbox"
	var hs := CollisionShape2D.new()
	hs.name = "CollisionShape2D"
	var hr := RectangleShape2D.new()
	hr.size = size - Vector2(2, 2)
	hs.shape = hr
	hs.position = col.position
	hit.add_child(hs)
	root.add_child(hit)

	for n in [col, spr, wall, floor_ray, hit]:
		n.owner = root
	hs.owner = root
	return root


func _save(root: Node, file: String) -> void:
	var ps := PackedScene.new()
	ps.pack(root)
	var err := ResourceSaver.save(ps, DIR + file + ".tscn")
	if err != OK:
		push_error("No se pudo guardar %s: %d" % [file, err])
	root.free()
