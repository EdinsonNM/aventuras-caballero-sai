extends Node
## Construye el nivel 2, el Bosque Marchito, desde cero:
##   entrada al crepúsculo -> corazón del bosque (niebla, lianas, arañas) ->
##   pantano venenoso (troncos que caen) -> subida por salientes de piedra ->
##   claro del Ent corrupto (jefe) donde aparece el segundo fragmento.
##   godot --headless --path . res://tools/build_level_02.tscn

const LEVEL := "res://scenes/levels/level_02.tscn"
const TILESET_RES := "res://assets/sprites/forest/forest_tileset.tres"
const S := {
	"sai": preload("res://scenes/sai.tscn"),
	"hud": preload("res://scenes/ui/hud.tscn"),
	"kill": preload("res://scenes/kill_zone.tscn"),
	"checkpoint": preload("res://scenes/checkpoint.tscn"),
	"coin": preload("res://scenes/coin.tscn"),
	"potion": preload("res://scenes/health_potion.tscn"),
	"crate": preload("res://scenes/props/crate.tscn"),
	"stone": preload("res://scenes/props/stone_block.tscn"),
	"barrel": preload("res://scenes/props/barrel.tscn"),
	"wolf": preload("res://scenes/enemies/wolf.tscn"),
	"spider": preload("res://scenes/enemies/spider.tscn"),
	"wisp": preload("res://scenes/enemies/wisp.tscn"),
	"zombie": preload("res://scenes/enemies/zombie.tscn"),
	"zombie_female": preload("res://scenes/enemies/zombie_female.tscn"),
	"skeleton": preload("res://scenes/enemies/skeleton.tscn"),
	"bat": preload("res://scenes/enemies/bat.tscn"),
}
const GRASS := Vector2i(0, 0)
const DIRT := Vector2i(0, 1)
const STONE_TOP := Vector2i(8, 0)
const STONE := Vector2i(8, 1)
const WATER_TOP := Vector2i(12, 1)
const WATER := Vector2i(13, 1)
const EARTH := [Vector2i(12, 0), Vector2i(13, 0)]
const DECO := [Vector2i(7, 7), Vector2i(8, 7), Vector2i(8, 8), Vector2i(1, 5), Vector2i(1, 6), Vector2i(8, 5), Vector2i(7, 8)]
const BOTTOM_ROW := 8
const ARENA_ROW := -22

var mid: TileMapLayer
var deco: TileMapLayer
var root: Node2D
## Altura del suelo por columna (null = hueco).
var ground := {}
var pools := []  # [x0, x1, row]
var ledges := {}  # columna -> fila de los salientes de la subida
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.seed = 2027
	root = Node2D.new()
	root.name = "level_02"
	root.set_script(load("res://scripts/level.gd"))
	var grant: Array[String] = ["dash", "high_jump"]
	root.set("grant_abilities", grant)

	var bg := CanvasLayer.new()
	bg.name = "Fondo"
	bg.set_script(load("res://scripts/parallax_bg.gd"))
	bg.set("style", "bosque")
	bg.set("sky_top", Color("2b2140"))
	bg.set("sky_bottom", Color("b0647a"))
	_add(root, bg)

	var tm := Node2D.new()
	tm.name = "TileMap"
	_add(root, tm)
	var ts := _tileset()
	deco = TileMapLayer.new()
	deco.name = "deco"
	deco.tile_set = ts
	deco.z_index = 0
	_add(tm, deco)
	mid = TileMapLayer.new()
	mid.name = "mid"
	mid.tile_set = ts
	mid.z_index = 1
	_add(tm, mid)

	_layout()
	_paint()
	_place_things()
	preload("res://tools/secret_rooms.gd").build(root, LEVEL)
	preload("res://tools/blue_slimes.gd").build(root, LEVEL)
	preload("res://tools/merchants.gd").build(root, LEVEL)
	preload("res://tools/shield_guards.gd").build(root, LEVEL)

	var ps := PackedScene.new()
	ps.pack(root)
	print("guardado: ", ResourceSaver.save(ps, LEVEL))
	root.free()
	get_tree().quit()


func _tileset() -> TileSet:
	var lvl1: Node = load("res://scenes/levels/level_01.tscn").instantiate()
	var ts: TileSet = (lvl1.get_node("TileMap") as TileMap).tile_set.duplicate(true)
	lvl1.free()
	var src := ts.get_source(ts.get_source_id(0)) as TileSetAtlasSource
	src.texture = load("res://assets/sprites/forest/forest_tileset.png")
	# Tiles nuevos del bosque (los dibuja tools/make_forest_tileset.gd).
	var square := PackedVector2Array([Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)])
	for c in [Vector2i(12, 0), Vector2i(13, 0), Vector2i(12, 1), Vector2i(13, 1)]:
		if not src.has_tile(c):
			src.create_tile(c)
		if c.y == 0:
			var td := src.get_tile_data(c, 0)
			if td.get_collision_polygons_count(0) == 0:
				td.add_collision_polygon(0)
			td.set_collision_polygon_points(0, 0, square)
	ResourceSaver.save(ts, TILESET_RES)
	return load(TILESET_RES)


# ====== TRAZADO ======

func _flat(x0: int, x1: int, row: int) -> void:
	for x in range(x0, x1 + 1):
		ground[x] = row


func _pool(x0: int, x1: int, row: int) -> void:
	# Charca venenosa: el agua ocupa la fila del suelo y la siguiente, con
	# fondo de tierra debajo.
	for x in range(x0, x1 + 1):
		ground[x] = row + 2
	pools.append([x0, x1, row])


## Columnas de suelo, huecos y charcas. Fila 0 = suelo de la entrada.
func _layout() -> void:
	# --- Entrada (crepúsculo) ---
	_flat(-6, 19, 0)
	_flat(23, 40, 0)
	_flat(41, 55, -2)
	_flat(60, 100, -2)
	_flat(101, 120, 0)
	# 121..126 hueco con tronco que cae
	_flat(127, 160, 0)
	# --- Corazón del bosque ---
	# 161..167 hueco con liana
	_flat(168, 190, 0)
	_flat(191, 222, -3)
	# 223..229 hueco con liana
	_flat(230, 254, -3)
	# 255..270 troncos que caen
	_flat(271, 330, -1)
	# --- Pantano venenoso ---
	_pool(331, 336, -1)
	_flat(337, 342, -1)
	_pool(343, 351, -1)
	_flat(352, 357, -1)
	_pool(358, 363, -1)
	_flat(364, 368, -1)
	_pool(369, 379, -1)
	_flat(380, 390, -1)
	_pool(391, 399, -1)
	_flat(400, 448, -1)
	# --- Subida: salientes de piedra sobre el vacío ---
	# (se pintan aparte) 449..500
	# --- Claro del Ent ---
	_flat(501, 590, ARENA_ROW)


func _paint() -> void:
	for x in ground:
		var row: int = ground[x]
		var top := GRASS if row != ARENA_ROW else GRASS
		mid.set_cell(Vector2i(x, row), 0, top)
		var bottom := maxi(row + BOTTOM_ROW, BOTTOM_ROW) if row > ARENA_ROW else BOTTOM_ROW
		mid.set_cell(Vector2i(x, row + 1), 0, DIRT)
		for y in range(row + 2, bottom + 1):
			mid.set_cell(Vector2i(x, y), 0, EARTH[1 if (x * 7 + y * 3) % 5 == 0 else 0])
	for p in pools:
		for x in range(p[0], p[1] + 1):
			mid.set_cell(Vector2i(x, p[2]), 0, WATER_TOP)
			mid.set_cell(Vector2i(x, p[2] + 1), 0, WATER)
	# Tocones de piedra dentro de la charca grande.
	for x in [372, 376]:
		_stone_column(x, -2, 1)
	# Subida: escalones de piedra hacia el claro.
	var steps := []
	for k in 10:
		steps.append([451 + k * 5, -3 - k * 2])
	for s in steps:
		for dx in 3:
			ledges[s[0] + dx] = s[1]
			mid.set_cell(Vector2i(s[0] + dx, s[1]), 0, STONE_TOP)
	# Pared rocosa a la derecha del claro (fin del nivel) y techo de la
	# subida a la izquierda para que se vea como un barranco.
	_stone_column(591, ARENA_ROW - 1, 12)
	_stone_column(592, ARENA_ROW - 1, 12)
	# Decoración: setas moradas y matas secas sobre el suelo.
	for x in ground:
		var row: int = ground[x]
		if _is_pool(x) or rng.randf() > 0.12:
			continue
		if ground.get(x - 1) != row or ground.get(x + 1) != row:
			continue
		deco.set_cell(Vector2i(x, row - 1), 0, DECO[rng.randi() % DECO.size()])


func _stone_column(x: int, top_row: int, height: int) -> void:
	mid.set_cell(Vector2i(x, top_row), 0, STONE_TOP)
	for y in range(top_row + 1, top_row + height + 1):
		mid.set_cell(Vector2i(x, y), 0, STONE)


func _is_pool(x: int) -> bool:
	for p in pools:
		if x >= p[0] and x <= p[1]:
			return true
	return false


## Y del suelo (superficie pisable) en la columna x.
func gy(x: int) -> float:
	var row: int = ground[x]
	return row * 16 + 2.0


func cx(x: float) -> float:
	return x * 16.0 + 8.0


# ====== OBJETOS ======

func _place_things() -> void:
	var sai: Node2D = S.sai.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	sai.name = "sai"
	sai.position = Vector2(cx(2), gy(2) - 8)
	_add(root, sai)
	var cam := Camera2D.new()
	cam.name = "Camera2D"
	cam.zoom = Vector2(4, 4)
	cam.limit_left = -6 * 16
	cam.limit_right = 593 * 16
	cam.limit_top = (ARENA_ROW - 14) * 16
	cam.limit_bottom = (BOTTOM_ROW + 1) * 16
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 6.0
	sai.add_child(cam)
	cam.owner = root

	var kill: Area2D = S.kill.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	kill.name = "killZone"
	_add(root, kill)
	var ks := CollisionShape2D.new()
	ks.name = "CollisionShape2D"
	ks.shape = WorldBoundaryShape2D.new()
	ks.position = Vector2(0, (BOTTOM_ROW + 3) * 16)
	kill.add_child(ks)
	ks.owner = root

	_add(root, S.hud.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE))
	for c in [[150, "Checkpoint1"], [318, "Checkpoint2"], [436, "Checkpoint3"], [506, "Checkpoint4"]]:
		var cp: Node2D = S.checkpoint.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		cp.name = c[1]
		cp.position = Vector2(cx(c[0]), gy(c[0]))
		_add(root, cp)

	_props()
	_enemies()
	_coins()
	_houses()
	_arena()

	var env := Node.new()
	env.name = "Ambiente"
	env.set_script(load("res://scripts/environment_controller.gd"))
	env.set("preset", "bosque")
	env.set("crystal_path", NodePath("../Claro/Fragment"))
	_add(root, env)


func _props() -> void:
	var holder := Node2D.new()
	holder.name = "Trampas"
	_add(root, holder)
	# Troncos que caen sobre los huecos.
	var logs := [[123.5, 0], [256.5, -3], [261.5, -3], [266.5, -3], [347.0, -1], [395.0, -1]]
	var i := 0
	for l in logs:
		var lg := AnimatableBody2D.new()
		i += 1
		lg.name = "Tronco%d" % i
		lg.set_script(load("res://scripts/props/falling_log.gd"))
		lg.position = Vector2(cx(l[0]), l[1] * 16 + 4.0)
		_add(holder, lg)
	# Lianas sobre los huecos del corazón del bosque.
	i = 0
	for v in [[164.0, 0], [226.0, -3]]:
		var vine := Node2D.new()
		i += 1
		vine.name = "Liana%d" % i
		vine.set_script(load("res://scripts/props/vine.gd"))
		vine.set("length", 84.0)
		vine.position = Vector2(cx(v[0]), v[1] * 16 - 100.0)
		_add(holder, vine)
		_branch(holder, vine.position, "RamaLiana%d" % i)
	# Agua venenosa.
	i = 0
	for p in pools:
		var a := Area2D.new()
		i += 1
		a.name = "Veneno%d" % i
		a.set_script(load("res://scripts/props/poison_water.gd"))
		var w: float = (p[1] - p[0] + 1) * 16.0
		a.set("size", Vector2(w, 22))
		a.position = Vector2(p[0] * 16 + w / 2.0, p[2] * 16 + 2.0)
		_add(holder, a)
	# Raíces que salen del suelo (trampa con ritmo).
	i = 0
	for r in [[178, 0.0], [184, 0.9], [276, 0.0], [281, 0.6], [286, 1.2], [410, 0.0], [416, 0.8], [425, 0.3], [538, 0.0]]:
		if r[0] >= 500:
			continue
		var rs := Area2D.new()
		i += 1
		rs.name = "Raiz%d" % i
		rs.set_script(load("res://scripts/props/root_spike.gd"))
		rs.set("offset", r[1])
		rs.position = Vector2(cx(r[0]), gy(r[0]))
		_add(holder, rs)

	var objs := Node2D.new()
	objs.name = "Objetos"
	_add(root, objs)
	var list := [
		["crate", 32, "coin"], ["crate", 33, ""], ["crate", 32.5, "coins", 1],
		["barrel", 108, ""], ["crate", 109, "coin"],
		["stone", 200, ""], ["stone", 200, "potion", 1],
		["crate", 240, "coins"], ["barrel", 298, ""], ["crate", 299, "coin"],
		["crate", 384, "coins"], ["stone", 430, "coin"], ["stone", 431, ""],
		["barrel", 516, ""],
	]
	var n := {}
	for o in list:
		var node: Node2D = S[o[0]].instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		n[o[0]] = n.get(o[0], 0) + 1
		node.name = "%s_%d" % [o[0], n[o[0]]]
		var x: float = o[1]
		var stack: int = o[3] if o.size() > 3 else 0
		node.position = Vector2(x * 16.0 + 8.0, gy(int(x)) - 2.0 - stack * 16.0)
		if o[2] != "":
			node.set("drop", o[2])
		_add(objs, node)
	var pots := Node2D.new()
	pots.name = "Pociones"
	_add(root, pots)
	i = 0
	for x in [96, 296, 386, 504]:
		var p: Node2D = S.potion.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		i += 1
		p.name = "Pocion%d" % i
		p.position = Vector2(cx(x), gy(x) - 2.0)
		_add(pots, p)


## Rama seca de la que cuelga una liana o una araña.
func _branch(parent: Node, pos: Vector2, node_name: String) -> void:
	var b := Polygon2D.new()
	b.name = node_name
	b.color = Color("2d2430")
	b.polygon = PackedVector2Array([
		Vector2(-40, -6), Vector2(-10, -4), Vector2(8, -6), Vector2(22, -12), Vector2(26, -10),
		Vector2(12, -2), Vector2(30, 0), Vector2(30, 3), Vector2(-6, 3), Vector2(-40, 0)])
	b.position = pos
	b.z_index = -1
	_add(parent, b)


func _enemies() -> void:
	var holder := Node2D.new()
	holder.name = "enemigos"
	_add(root, holder)
	var list := [
		# Entrada
		["zombie", 36, 0], ["wolf", 62, 0], ["skeleton", 114, 0], ["bat", 140, -50],
		# Corazón (ninguno a menos de 23 columnas de una casa: la casa los quitaría)
		["spider", 176, 0], ["wolf", 205, 0], ["wisp", 214, -40], ["spider", 236, 0],
		["zombie_female", 246, 0], ["skeleton", 292, 0], ["spider", 296, 0],
		# Pantano
		["wisp", 347, -46], ["wisp", 374, -50], ["zombie", 385, 0], ["wisp", 395, -46],
		["wolf", 406, 0], ["skeleton", 420, 0], ["spider", 428, 0],
		# Subida
		["bat", 463, -40], ["wisp", 486, -40],
	]
	var n := {}
	for e in list:
		var node: Node2D = S[e[0]].instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		n[e[0]] = n.get(e[0], 0) + 1
		node.name = "%s_%d" % [e[0], n[e[0]]]
		var x: int = e[1]
		var y := 0.0
		if ground.has(x):
			y = gy(x)
		else:
			y = ledges.get(x, 0) * 16.0
		if e[0] == "spider":
			y -= 80.0
			_branch(holder, Vector2(cx(x) + 6, y - 16), "Rama_%s" % node.name)
		else:
			y += e[2]
		node.position = Vector2(cx(x), y)
		if e[0] in ["wolf", "zombie", "zombie_female", "skeleton"]:
			node.set("start_direction", -1)
		_add(holder, node)


func _coins() -> void:
	var holder := Node2D.new()
	holder.name = "coins"
	_add(root, holder)
	var pts := []
	# Filas sobre el suelo.
	for r in [[8, 14], [62, 68], [128, 134], [170, 176], [196, 200], [272, 276], [338, 341], [402, 406], [508, 514]]:
		for x in range(r[0], r[1] + 1, 2):
			pts.append(Vector2(cx(x), gy(x) - 12.0))
	# Arcos sobre los huecos (marcan el camino del salto).
	for a in [[20, 22, 0], [56, 59, -2], [121, 126, 0], [161, 167, 0], [223, 229, -3], [331, 336, -1]]:
		var n: int = a[1] - a[0] + 1
		for k in n:
			var t := (k + 0.5) / n
			pts.append(Vector2(a[0] * 16 + t * n * 16, a[2] * 16 - 18.0 - sin(t * PI) * 30.0))
	# Premio en lo alto de la subida.
	for s in [[451, -3], [466, -9], [481, -15], [491, -19]]:
		pts.append(Vector2(cx(s[0] + 1), s[1] * 16 - 12.0))
	var i := 0
	for p in pts:
		var c: Node2D = S.coin.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		i += 1
		c.name = "Coin%d" % i
		c.position = p
		_add(holder, c)


func _houses() -> void:
	var holder := Node2D.new()
	holder.name = "Casas"
	holder.set_script(load("res://scripts/village_houses.gd"))
	var spots: Array[Vector2] = [Vector2(cx(86), gy(86)), Vector2(cx(320), gy(320))]
	holder.set("spots", spots)
	holder.set("count", 1)
	var kinds: Array[String] = ["wolf", "zombie", "skeleton", "zombie"]
	holder.set("enemy_kinds", kinds)
	_add(root, holder)


func _arena() -> void:
	var arena := Node2D.new()
	arena.name = "Claro"
	arena.set_script(load("res://scripts/boss/boss_arena.gd"))
	arena.position = Vector2(cx(522) - 8.0, gy(522))
	arena.set("wall_x", 0.0)
	arena.set("trigger_x", 56.0)
	arena.set("wall_height", 7)
	arena.set("fragment_pos", Vector2(26 * 16.0, -40))
	_add(root, arena)
	var ent := CharacterBody2D.new()
	ent.name = "Ent"
	ent.set_script(load("res://scripts/boss/ent_boss.gd"))
	ent.position = Vector2(56 * 16.0, 0)
	_add(arena, ent)


func _add(parent: Node, n: Node) -> void:
	parent.add_child(n)
	n.owner = root
