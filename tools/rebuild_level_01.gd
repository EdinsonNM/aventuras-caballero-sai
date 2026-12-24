extends Node
## Reorganiza level_01: quita la capa de fondo incompleta, añade el fondo
## parallax, ajusta cámara y zona de caída, y recoloca los enemigos sobre
## suelo real con dificultad progresiva.
##   godot --headless --path . res://tools/rebuild_level_01.tscn

const LEVEL := "res://scenes/levels/level_01.tscn"
const E := {
	"slime_green": preload("res://scenes/enemies/slime_green.tscn"),
	"slime_purple": preload("res://scenes/enemies/slime_purple.tscn"),
	"zombie": preload("res://scenes/enemies/zombie.tscn"),
	"zombie_female": preload("res://scenes/enemies/zombie_female.tscn"),
	"bat": preload("res://scenes/enemies/bat.tscn"),
	"skeleton": preload("res://scenes/enemies/skeleton.tscn"),
}
## Tramos del nivel: hasta x, separación mínima entre enemigos y pesos.
const ZONES := [
	{"to": 1600.0, "gap": 380.0, "mix": {"slime_green": 1}},
	{"to": 4200.0, "gap": 300.0, "mix": {"slime_green": 3, "zombie": 2}},
	{"to": 7200.0, "gap": 260.0, "mix": {"slime_green": 1, "zombie": 2, "slime_purple": 2, "bat": 2}},
	{"to": 10600.0, "gap": 240.0, "mix": {"zombie": 1, "slime_purple": 2, "bat": 2, "zombie_female": 2, "skeleton": 1}},
	{"to": 99999.0, "gap": 210.0, "mix": {"slime_purple": 1, "bat": 2, "zombie_female": 2, "skeleton": 3}},
]

var mid: TileMapLayer
var tilemap_origin := Vector2.ZERO


func _ready() -> void:
	var root: Node2D = load(LEVEL).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	var tilemap: Node2D = root.get_node("TileMap")
	tilemap_origin = tilemap.position
	mid = tilemap.get_node("mid")

	# 1. Capa de fondo incompleta fuera.
	var bg_layer := tilemap.get_node_or_null("background")
	if bg_layer:
		bg_layer.free()

	# 1b. Los bloques de colores (franjas de agua/lava del tileset) pintados
	# como relleno en "mid" no tienen colisión y parecen fondo sin terminar.
	var removed := 0
	for c in mid.get_used_cells():
		var a := mid.get_cell_atlas_coords(c)
		if a.x <= 4 and a.y >= 9 and not _solid(c):
			mid.erase_cell(c)
			removed += 1
	print("celdas de relleno quitadas: ", removed)

	# 2. Fuera enemigos viejos (estén donde estén).
	var old := []
	_collect_old_enemies(root, old)
	for n in old:
		n.free()
	var enemies: Node = root.get_node_or_null("enemigos")
	if enemies == null:
		enemies = Node2D.new()
		enemies.name = "enemigos"
		root.add_child(enemies)
		enemies.owner = root

	# 3. Límites del nivel.
	var used := mid.get_used_rect()
	var left := tilemap_origin.x + used.position.x * 16
	var right := tilemap_origin.x + used.end.x * 16
	var top := tilemap_origin.y + used.position.y * 16
	var bottom := tilemap_origin.y + used.end.y * 16
	print("nivel: x %d..%d  y %d..%d" % [left, right, top, bottom])

	var cam: Camera2D = root.get_node("sai/Camera2D")
	cam.limit_left = int(left)
	cam.limit_right = int(right)
	cam.limit_top = int(top - 96)
	cam.limit_bottom = int(bottom)
	cam.position_smoothing_speed = 6.0

	var kill: Node2D = root.get_node("killZone")
	kill.position = Vector2.ZERO
	(kill.get_node("CollisionShape2D") as Node2D).position = Vector2(0, bottom + 40)

	# 4. Fondo parallax.
	if root.get_node_or_null("Fondo") == null:
		var bg := CanvasLayer.new()
		bg.name = "Fondo"
		bg.set_script(load("res://scripts/parallax_bg.gd"))
		root.add_child(bg)
		bg.owner = root
		root.move_child(bg, 0)

	# 5. Enemigos sobre suelo real.
	var avoid: Array = [root.get_node("sai").global_position.x]
	for n in ["Checkpoint1", "Checkpoint2", "Fragment"]:
		var c := root.get_node_or_null(n)
		if c:
			avoid.append(c.position.x)
	var segs := _floor_segments()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var last_x := -INF
	var counts := {}
	for s in segs:
		var cx: float = (s.x0 + s.x1) * 0.5
		var zone: Dictionary = ZONES[0]
		for z in ZONES:
			if cx <= z.to:
				zone = z
				break
		if cx - last_x < zone.gap:
			continue
		if avoid.any(func(a): return absf(a - cx) < 140.0):
			continue
		var kind := _pick(zone, rng)
		var length: float = s.x1 - s.x0
		if kind in ["zombie_female", "skeleton", "zombie"] and length < 64.0:
			kind = "slime_purple" if zone.mix.has("slime_purple") else "slime_green"
		var pos := Vector2(cx, s.y)
		if kind == "bat":
			if s.headroom < 5:
				kind = "slime_green" if zone.mix.has("slime_green") else "slime_purple"
			else:
				pos.y -= 44.0
		var e: Node2D = E[kind].instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		e.name = "%s_%d" % [kind, counts.get(kind, 0) + 1]
		counts[kind] = counts.get(kind, 0) + 1
		e.position = pos
		if kind != "bat":
			e.set("start_direction", -1 if rng.randf() < 0.5 else 1)
		enemies.add_child(e)
		e.owner = root
		last_x = cx
	preload("res://tools/blue_slimes.gd").build(root, LEVEL)
	preload("res://tools/merchants.gd").build(root, LEVEL)
	preload("res://tools/shield_guards.gd").build(root, LEVEL)
	print("enemigos: ", counts)

	var ps := PackedScene.new()
	ps.pack(root)
	var err := ResourceSaver.save(ps, LEVEL)
	print("guardado: ", err)
	root.free()
	get_tree().quit()


func _collect_old_enemies(n: Node, out: Array) -> void:
	for c in n.get_children():
		var f := c.scene_file_path
		if f.ends_with("/slime.tscn") or f.ends_with("/zombie.tscn") or c.get_parent().name == "enemigos":
			out.append(c)
		else:
			_collect_old_enemies(c, out)


## Saca enemigos de una "bolsa" por zona para que la mezcla sea pareja.
var bags := {}


func _pick(zone: Dictionary, rng: RandomNumberGenerator) -> String:
	var bag: Array = bags.get(zone.to, [])
	if bag.is_empty():
		for k in zone.mix:
			for i in zone.mix[k]:
				bag.append(k)
		for i in range(bag.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var tmp = bag[i]
			bag[i] = bag[j]
			bag[j] = tmp
		bags[zone.to] = bag
	return bag.pop_back()


func _solid(c: Vector2i) -> bool:
	var td := mid.get_cell_tile_data(c)
	return td != null and td.get_collision_polygons_count(0) > 0


func _top_of(c: Vector2i) -> float:
	var td := mid.get_cell_tile_data(c)
	var min_y := 8.0
	for p in td.get_collision_polygon_points(0, 0):
		min_y = minf(min_y, p.y)
	return tilemap_origin.y + c.y * 16 + 8 + min_y


## Tramos de suelo con al menos 2 celdas libres encima y 4 de largo.
func _floor_segments() -> Array:
	var used := mid.get_used_rect()
	var segs := []
	for y in range(used.position.y, used.end.y):
		var run_start := -1
		for x in range(used.position.x, used.end.x + 1):
			var ok := x < used.end.x and _solid(Vector2i(x, y)) and not _solid(Vector2i(x, y - 1)) and not _solid(Vector2i(x, y - 2))
			if ok and run_start < 0:
				run_start = x
			elif not ok and run_start >= 0:
				if x - run_start >= 4:
					var head := 2
					var mx := (run_start + x) / 2
					while head < 8 and not _solid(Vector2i(mx, y - head - 1)):
						head += 1
					segs.append({
						"x0": tilemap_origin.x + run_start * 16 + 8.0,
						"x1": tilemap_origin.x + x * 16 - 8.0,
						"y": _top_of(Vector2i(mx, y)),
						"headroom": head,
					})
				run_start = -1
	segs.sort_custom(func(a, b): return a.x0 < b.x0)
	return segs
