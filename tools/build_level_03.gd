extends Node
## Construye el nivel 3, las Cuevas Púrpura, desde cero:
##   entrada de la mina (antorchas, estalactitas, primera puerta de cristal) ->
##   galerías de cristal (plataformas con ritmo, géiser, plataformas que
##   enciende un interruptor) -> río de ácido (vagoneta y géiseres) ->
##   caverna oscura (solo se ve la luz de Sai y la de la onda) ->
##   santuario del Gólem Guardián, donde aparece el tercer fragmento.
##   godot --headless --path . res://tools/build_level_03.tscn

const LEVEL := "res://scenes/levels/level_03.tscn"
const TILESET_RES := "res://assets/sprites/cave/cave_tileset.tres"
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
	"slime": preload("res://scenes/enemies/slime_purple.tscn"),
	"bat": preload("res://scenes/enemies/bat.tscn"),
	"skeleton": preload("res://scenes/enemies/skeleton.tscn"),
	"golem": preload("res://scenes/enemies/golem.tscn"),
	"worm": preload("res://scenes/enemies/worm.tscn"),
	"bug": preload("res://scenes/enemies/crystal_bug.tscn"),
}
const P := {
	"switch": "res://scripts/props/crystal_switch.gd",
	"door": "res://scripts/props/crystal_door.gd",
	"platform": "res://scripts/props/crystal_platform.gd",
	"geyser": "res://scripts/props/geyser.gd",
	"stalactite": "res://scripts/props/stalactite.gd",
	"cart": "res://scripts/props/mine_cart.gd",
	"torch": "res://scripts/props/torch.gd",
	"glow": "res://scripts/props/crystal_glow.gd",
	"acid": "res://scripts/props/poison_water.gd",
}
const MOSS := Vector2i(0, 0)
const SOIL := Vector2i(0, 1)
const STONE_TOP := Vector2i(8, 0)
const STONE := Vector2i(8, 1)
const ACID_TOP := Vector2i(12, 1)
const ACID := Vector2i(13, 1)
const ROCK := [Vector2i(12, 0), Vector2i(13, 0)]
const DECO := [Vector2i(7, 7), Vector2i(8, 7), Vector2i(8, 8), Vector2i(1, 5), Vector2i(1, 6), Vector2i(8, 5), Vector2i(7, 8)]
const BOTTOM_ROW := 8
const ARENA_ROW := -4
const ARENA_WALL := 500  # muro de entrada del santuario
const ARENA_END := 540   # pared del fondo
const RAIL_ROW := -4
const CART_COL := 258
const CART_END := 318

var mid: TileMapLayer
var deco: TileMapLayer
var root: Node2D
var ground := {}  # columna -> fila del suelo
var pools := []  # [x0, x1, fila]
var ledges := {}  # columna -> fila (salientes de piedra sueltos)
var ceil_over := []  # [x0, x1, fila del techo]
var ceiling := {}  # columna -> fila más baja del techo
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.seed = 3033
	root = Node2D.new()
	root.name = "level_03"
	root.set_script(load("res://scripts/level.gd"))
	var grant: Array[String] = ["dash", "high_jump", "charged_attack"]
	root.set("grant_abilities", grant)

	var bg := CanvasLayer.new()
	bg.name = "Fondo"
	bg.set_script(load("res://scripts/parallax_bg.gd"))
	bg.set("style", "cueva")
	bg.set("sky_top", Color("140d1c"))
	bg.set("sky_bottom", Color("4a2c34"))
	_add(root, bg)

	var tm := Node2D.new()
	tm.name = "TileMap"
	_add(root, tm)
	var ts: TileSet = load(TILESET_RES)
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


# ====== TRAZADO ======

func _flat(x0: int, x1: int, row: int) -> void:
	for x in range(x0, x1 + 1):
		ground[x] = row


func _pool(x0: int, x1: int, row: int) -> void:
	for x in range(x0, x1 + 1):
		ground[x] = row + 2
	pools.append([x0, x1, row])


## Fila 0 = suelo de la entrada. Los huecos sin suelo son abismos.
func _layout() -> void:
	# --- Entrada de la mina ---
	_flat(-6, 24, 0)
	# 25..28 hueco
	_flat(29, 90, 0)
	_flat(91, 118, -2)
	# --- Galerías de cristal ---
	# 119..132 abismo con plataformas de cristal que van y vienen
	_flat(133, 160, -2)
	# géiser en 158 que sube a la galería alta
	_flat(161, 185, -9)
	# 186..199 abismo: plataformas que enciende el interruptor de 183
	_flat(200, 214, -9)
	_flat(215, 250, -4)
	# --- Río de ácido ---
	_flat(251, 262, RAIL_ROW)
	_pool(263, 314, RAIL_ROW)  # se cruza en vagoneta
	_flat(315, 338, -4)
	_pool(339, 341, -4)  # corto: se salta con salto alto (sin doble salto)
	_flat(342, 344, -4)  # islote con géiser
	_pool(345, 356, -4)
	for x in range(347, 355):
		ledges[x] = -11  # saliente alto sobre el ácido
	# --- Caverna oscura ---
	_flat(357, 410, -4)
	# 411..415 hueco
	_flat(416, 421, -4)
	_flat(422, 440, -6)
	# 441..446 hueco con una plataforma de cristal
	_flat(447, 499, -4)
	# --- Santuario ---
	_flat(500, ARENA_END, ARENA_ROW)
	# Techos altos donde hace falta espacio (géiser, salientes, jefe).
	ceil_over = [[150, 214, -21], [336, 360, -22], [ARENA_WALL - 4, ARENA_END, -16]]


func _ceil_row(x: int) -> int:
	for c in ceil_over:
		if x >= c[0] and x <= c[1]:
			return c[2]
	var ref := 0
	for dx in 40:
		if ground.has(x - dx):
			ref = ground[x - dx]
			break
	# Los charcos guardan la fila del fondo: el techo se mide desde la superficie.
	if _is_pool(x):
		ref -= 2
	return ref - 10 + int(roundf(sin(x * 0.23) + sin(x * 0.071 + 1.0)))


func _paint() -> void:
	for x in ground:
		var row: int = ground[x]
		mid.set_cell(Vector2i(x, row), 0, MOSS)
		mid.set_cell(Vector2i(x, row + 1), 0, SOIL)
		for y in range(row + 2, BOTTOM_ROW + 1):
			mid.set_cell(Vector2i(x, y), 0, ROCK[1 if (x * 7 + y * 3) % 5 == 0 else 0])
	for p in pools:
		for x in range(p[0], p[1] + 1):
			mid.set_cell(Vector2i(x, p[2]), 0, ACID_TOP)
			mid.set_cell(Vector2i(x, p[2] + 1), 0, ACID)
	for x in ledges:
		mid.set_cell(Vector2i(x, ledges[x]), 0, STONE_TOP)
	# Islote del géiser: piedra.
	for x in range(342, 345):
		mid.set_cell(Vector2i(x, -4), 0, STONE_TOP)
	# Techo de roca a lo largo de toda la cueva.
	for x in range(-6, ARENA_END + 1):
		var c := _ceil_row(x)
		ceiling[x] = c
		mid.set_cell(Vector2i(x, c), 0, STONE)
		for y in range(c - 9, c):
			mid.set_cell(Vector2i(x, y), 0, ROCK[1 if (x * 5 + y) % 7 == 0 else 0])
	# Paredes de los extremos.
	for x in [-7, -8, ARENA_END + 1, ARENA_END + 2]:
		for y in range(-30, BOTTOM_ROW + 1):
			mid.set_cell(Vector2i(x, y), 0, ROCK[0])
	# Cristales y setas sobre el suelo.
	for x in ground:
		var row: int = ground[x]
		if _is_pool(x) or rng.randf() > 0.14:
			continue
		if ground.get(x - 1) != row or ground.get(x + 1) != row:
			continue
		deco.set_cell(Vector2i(x, row - 1), 0, DECO[rng.randi() % DECO.size()])


## Columna de roca de una puerta: desde encima de la puerta hasta el techo.
func _door_rock(x: int, row: int) -> void:
	for y in range(ceiling[x], row - 3):
		mid.set_cell(Vector2i(x, y), 0, STONE)
	mid.set_cell(Vector2i(x, row - 4), 0, STONE)


func _is_pool(x: int) -> bool:
	for p in pools:
		if x >= p[0] and x <= p[1]:
			return true
	return false


## Y de la superficie pisable en la columna x.
func gy(x: int) -> float:
	var row: int = ground[x]
	if _is_pool(x):
		row -= 2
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
	cam.limit_right = (ARENA_END + 1) * 16
	cam.limit_top = -26 * 16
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
	for c in [[96, "Checkpoint1"], [203, "Checkpoint2"], [322, "Checkpoint3"], [450, "Checkpoint4"], [493, "Checkpoint5"]]:
		var cp: Node2D = S.checkpoint.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		cp.name = c[1]
		cp.position = Vector2(cx(c[0]), gy(c[0]))
		_add(root, cp)

	_lights()
	_mechanics()
	_river()
	_objects()
	_enemies()
	_coins()
	_arena()

	var env := Node.new()
	env.name = "Ambiente"
	env.set_script(load("res://scripts/environment_controller.gd"))
	env.set("preset", "cueva")
	env.set("crystal_path", NodePath("../Santuario/Fragment"))
	_add(root, env)


func _node(script_key: String, node_name: String, parent: Node, pos: Vector2, props := {}) -> Node2D:
	var n: Node2D
	match script_key:
		"switch", "door", "platform":
			n = StaticBody2D.new()
		"geyser", "stalactite", "acid":
			n = Area2D.new()
		"cart":
			n = AnimatableBody2D.new()
		_:
			n = Node2D.new()
	n.name = node_name
	n.set_script(load(P[script_key]))
	n.position = pos
	for k in props:
		n.set(k, props[k])
	_add(parent, n)
	return n


## Antorchas, cristales que brillan y estalactitas de adorno en el techo.
func _lights() -> void:
	var holder := Node2D.new()
	holder.name = "Luces"
	_add(root, holder)
	var i := 0
	# Antorchas de la mina (muchas en la entrada, pocas en la caverna).
	for x in [4, 14, 22, 33, 47, 58, 66, 78, 88, 100, 112, 236, 248, 252, 318, 330, 366, 396, 452, 476, 496]:
		if not ground.has(x):
			continue
		i += 1
		_node("torch", "Antorcha%d" % i, holder, Vector2(cx(x), gy(x) - 22.0))
	# Cristales luminosos.
	i = 0
	var glows := [[120, -1], [136, 0], [150, 0], [168, 0], [178, 0], [205, 0], [212, 0], [222, 0], [244, 0],
		[336, 0], [362, 0], [386, 1], [404, 1], [425, 1], [437, 1], [458, 1], [470, 1], [484, 1],
		[506, 0], [516, 0], [526, 0], [536, 0]]
	for g in glows:
		var x: int = g[0]
		if not ground.has(x) or _is_pool(x):
			continue
		i += 1
		var col := Color(0.75, 0.45, 1.0) if g[1] == 0 else Color(0.45, 0.75, 1.0)
		_node("glow", "Cristal%d" % i, holder, Vector2(cx(x) + 4, gy(x) - 2.0), {"color": col, "size": 1.0 + (i % 3) * 0.25})
	# Estalactitas de adorno colgando del techo (sin script).
	var tex: Texture2D = load("res://assets/sprites/cave/stalactite.png")
	i = 0
	for x in range(-4, ARENA_END, 7):
		var cxx: int = x + rng.randi_range(0, 4)
		if not ceiling.has(cxx):
			continue
		i += 1
		var s := Sprite2D.new()
		s.name = "Adorno%d" % i
		s.texture = tex
		s.centered = false
		s.offset = Vector2(-8, 0)
		s.position = Vector2(cx(cxx), (ceiling[cxx] + 1) * 16.0 - 2.0)
		s.scale = Vector2.ONE * rng.randf_range(0.7, 1.1)
		s.modulate = Color(0.8, 0.75, 0.9)
		_add(holder, s)


## Interruptores, puertas, plataformas de cristal, géiseres y estalactitas.
func _mechanics() -> void:
	var holder := Node2D.new()
	holder.name = "Mecanismos"
	_add(root, holder)
	# Primera puerta: el interruptor solo se enciende con la onda de luz.
	var d1 := _node("door", "Puerta1", holder, Vector2(cx(68), gy(68)))
	_door_rock(68, ground[68])
	_switch(holder, "Interruptor1", 61, [d1], 0.0)
	# Plataformas con ritmo sobre el primer abismo: se encienden en ola de
	# izquierda a derecha (más desfase = aparece antes).
	var k := 0
	for p in [[121.5, 1.95], [125.0, 1.3], [128.5, 0.65], [131.5, 0.0]]:
		k += 1
		_node("platform", "Ritmo%d" % k, holder, Vector2(p[0] * 16.0 + 8.0, -3 * 16.0 + 2.0),
			{"mode": "rhythm", "tiles": 2, "period": 2.6, "on_time": 1.8, "offset": p[1]})
	# Géiser hacia la galería alta.
	_node("geyser", "Geiser1", holder, Vector2(cx(157), gy(157)), {"idle_time": 1.4, "erupt_time": 1.4, "height": 120.0})
	# Plataformas que enciende un interruptor (se quedan encendidas).
	var plats := []
	for p in [188.5, 192.5, 196.5]:
		k += 1
		plats.append(_node("platform", "Puente%d" % (plats.size() + 1), holder, Vector2(p * 16.0 + 8.0, -9 * 16.0 + 2.0),
			{"mode": "switch", "tiles": 3}))
	_switch(holder, "Interruptor2", 182, plats, 0.0)
	# Géiser del río de ácido (sopla con ritmo).
	_node("geyser", "Geiser2", holder, Vector2(cx(343), gy(343)), {"idle_time": 1.2, "erupt_time": 1.6, "height": 150.0, "launch": -600.0})
	# Caverna oscura: puerta normal y puerta con interruptor de tiempo.
	var d2 := _node("door", "Puerta2", holder, Vector2(cx(398), gy(398)))
	_door_rock(398, ground[398])
	_switch(holder, "Interruptor3", 391, [d2], 0.0)
	_node("platform", "Ritmo4", holder, Vector2(cx(443.5), -5 * 16.0 + 2.0),
		{"mode": "rhythm", "tiles": 3, "period": 2.4, "on_time": 1.6, "offset": 0.0})
	var d3 := _node("door", "Puerta3", holder, Vector2(cx(486), gy(486)))
	_door_rock(486, ground[486])
	_switch(holder, "Interruptor4", 478, [d3], 6.0)
	# Estalactitas que caen al pasar Sai.
	k = 0
	for x in [36, 44, 52, 84, 140, 147, 206, 211, 228, 242, 372, 381, 420, 432, 463, 470]:
		k += 1
		_node("stalactite", "Estalactita%d" % k, holder, Vector2(cx(x), (ceiling[x] + 1) * 16.0))


func _switch(holder: Node, node_name: String, x: int, targets: Array, duration: float) -> void:
	var sw := _node("switch", node_name, holder, Vector2(cx(x), gy(x)), {"duration": duration})
	var paths: Array[NodePath] = []
	for t in targets:
		paths.append(sw.get_path_to(t))
	sw.set("targets", paths)


## Río de ácido: rieles con vagoneta, pinchos de cristal y charcos.
func _river() -> void:
	var holder := Node2D.new()
	holder.name = "Rio"
	_add(root, holder)
	var i := 0
	for p in pools:
		i += 1
		var w: float = (p[1] - p[0] + 1) * 16.0
		_node("acid", "Acido%d" % i, holder, Vector2(p[0] * 16 + w / 2.0, p[2] * 16 + 2.0),
			{"size": Vector2(w, 22), "bubble_color": Color(0.95, 0.45, 1.0, 0.9), "bounce": -360.0})
	# Rieles (con postes de madera sobre el ácido).
	var rail: Texture2D = load("res://assets/sprites/cave/rail.png")
	var y := RAIL_ROW * 16.0 + 2.0
	var x := float(CART_COL - 3) * 16.0
	i = 0
	while x < (CART_END + 2) * 16.0:
		i += 1
		var s := Sprite2D.new()
		s.name = "Riel%d" % i
		s.texture = rail
		s.position = Vector2(x + 15, y + 2)
		s.z_index = 2
		_add(holder, s)
		var col := int(x / 16.0)
		if _is_pool(col) and i % 2 == 0:
			var post := Polygon2D.new()
			post.name = "Poste%d" % i
			post.color = Color("5a3a2a")
			post.polygon = PackedVector2Array([Vector2(-2, 0), Vector2(2, 0), Vector2(2, 30), Vector2(-2, 30)])
			post.position = Vector2(x + 15, y + 6)
			post.z_index = 1
			_add(holder, post)
		x += 30.0
	var cart := _node("cart", "Vagoneta", holder, Vector2(cx(CART_COL), y), {"end_x": (CART_END - CART_COL) * 16.0, "speed": 88.0})
	cart.z_index = 3
	# Pinchos de cristal que salen del ácido: hay que saltarlos en la vagoneta.
	i = 0
	for c in [274, 287, 300]:
		i += 1
		_node("stalactite", "Pincho%d" % i, holder, Vector2(cx(c), y - 12.0), {"upward": true, "falls": false})


func _objects() -> void:
	var objs := Node2D.new()
	objs.name = "Objetos"
	_add(root, objs)
	var list := [
		["crate", 40, "coin"], ["barrel", 74, ""], ["crate", 75, "coins"], ["crate", 75, "", 1],
		["barrel", 106, ""], ["crate", 142, "coin"], ["stone", 170, "coins"], ["barrel", 220, ""],
		["crate", 221, "coin"], ["crate", 326, "coins"], ["barrel", 327, ""], ["stone", 364, "coin"],
		["crate", 386, "coins"], ["barrel", 430, ""], ["stone", 456, "potion"], ["crate", 494, "coin"],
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
	var i := 0
	for x in [92, 176, 250, 340, 418, 497]:
		var p: Node2D = S.potion.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		i += 1
		p.name = "Pocion%d" % i
		p.position = Vector2(cx(x), gy(x) - 2.0)
		_add(pots, p)


func _enemies() -> void:
	var holder := Node2D.new()
	holder.name = "enemigos"
	_add(root, holder)
	var list := [
		# Entrada de la mina
		["slime", 18, 0], ["slime", 34, 0], ["bat", 46, -50], ["slime", 54, 0], ["skeleton", 82, 0],
		["slime", 100, 0], ["bat", 110, -46],
		# Galerías
		["golem", 146, 0], ["bug", 154, 0], ["slime", 138, 0], ["worm", 172, 0], ["slime", 179, 0],
		["bat", 204, -44], ["bug", 226, 0], ["golem", 236, 0], ["slime", 244, 0], ["bug", 247, 0],
		# Río
		["skeleton", 330, 0], ["bat", 296, -60], ["bug", 350, -1],
		# Caverna oscura
		["worm", 370, 0], ["slime", 378, 0], ["bat", 388, -44], ["skeleton", 406, 0], ["golem", 426, 0],
		["worm", 434, 0], ["slime", 452, 0], ["bat", 460, -48], ["worm", 466, 0], ["slime", 472, 0],
		["skeleton", 490, 0],
	]
	var n := {}
	for e in list:
		var node: Node2D = S[e[0]].instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		n[e[0]] = n.get(e[0], 0) + 1
		node.name = "%s_%d" % [e[0], n[e[0]]]
		var x: int = e[1]
		var y := 0.0
		if e[2] == -1:
			y = ledges[x] * 16.0 + 2.0  # sobre el saliente alto
		else:
			y = gy(x) + e[2]
		node.position = Vector2(cx(x), y)
		if e[0] in ["skeleton", "golem", "bug", "slime"]:
			node.set("start_direction", -1)
		_add(holder, node)


func _coins() -> void:
	var holder := Node2D.new()
	holder.name = "coins"
	_add(root, holder)
	var pts := []
	for r in [[8, 14], [30, 36], [70, 73], [92, 98], [134, 140], [162, 168], [201, 205], [252, 256], [316, 321], [358, 364], [448, 452], [502, 508]]:
		for x in range(r[0], r[1] + 1, 2):
			pts.append(Vector2(cx(x), gy(x) - 12.0))
	# Arcos sobre los huecos.
	for a in [[25, 28, 0], [411, 415, -4]]:
		var n: int = a[1] - a[0] + 1
		for k in n:
			var t := (k + 0.5) / n
			pts.append(Vector2(a[0] * 16 + t * n * 16, a[2] * 16 - 18.0 - sin(t * PI) * 30.0))
	# Sobre las plataformas de cristal y el recorrido de la vagoneta.
	for p in [[122.5, -3], [126, -3], [129.5, -3], [189.5, -9], [193.5, -9], [197.5, -9], [444, -5]]:
		pts.append(Vector2(p[0] * 16.0, p[1] * 16.0 - 12.0))
	for c in range(266, 312, 4):
		pts.append(Vector2(cx(c), RAIL_ROW * 16.0 - 34.0))
	# Premio en el saliente alto del géiser.
	for c in range(348, 354, 2):
		pts.append(Vector2(cx(c), -11 * 16.0 - 10.0))
	var i := 0
	for p in pts:
		var c: Node2D = S.coin.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		i += 1
		c.name = "Coin%d" % i
		c.position = p
		_add(holder, c)


func _arena() -> void:
	var arena := Node2D.new()
	arena.name = "Santuario"
	arena.set_script(load("res://scripts/boss/boss_arena.gd"))
	arena.position = Vector2(cx(ARENA_WALL) - 8.0, gy(ARENA_WALL))
	arena.set("boss_path", NodePath("GolemGuardian"))
	arena.set("boss_name", "Gólem Guardián")
	arena.set("wall_tileset", load("res://assets/sprites/cave/cave_tileset.png"))
	arena.set("wall_x", 0.0)
	arena.set("trigger_x", 56.0)
	arena.set("wall_height", 8)
	arena.set("fragment_pos", Vector2(22 * 16.0, -40))
	_add(root, arena)
	var boss := CharacterBody2D.new()
	boss.name = "GolemGuardian"
	boss.set_script(load("res://scripts/boss/guardian_boss.gd"))
	boss.position = Vector2(30 * 16.0, 0)
	boss.set("arena_left", cx(ARENA_WALL + 2))
	boss.set("arena_right", cx(ARENA_END - 2))
	boss.set("ceiling_y", (ARENA_ROW - 13) * 16.0)
	_add(arena, boss)


func _add(parent: Node, n: Node) -> void:
	parent.add_child(n)
	n.owner = root
