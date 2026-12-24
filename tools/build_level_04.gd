extends Node
## Construye el nivel 4, el Castillo de Morgrath, desde cero:
##   puente levadizo y murallas bajo la tormenta (rayos, gárgolas) ->
##   patio con cañones y aldeanos presos en jaulas ->
##   torre (subida con salto de pared) y almenas (doble salto) ->
##   mazmorras (sierras, llamaradas, plataformas que se derrumban, lava) ->
##   biblioteca oscura (antorchas que se encienden con la onda de luz) ->
##   salón del trono, donde espera Morgrath el Nigromante.
## Sai ya tiene todas las habilidades y el nivel las pide combinadas.
##   godot --headless --path . res://tools/build_level_04.tscn

const LEVEL := "res://scenes/levels/level_04.tscn"
const TILESET_RES := "res://assets/sprites/castle/castle_tileset.tres"
const S := {
	"sai": preload("res://scenes/sai.tscn"),
	"hud": preload("res://scenes/ui/hud.tscn"),
	"kill": preload("res://scenes/kill_zone.tscn"),
	"checkpoint": preload("res://scenes/checkpoint.tscn"),
	"coin": preload("res://scenes/coin.tscn"),
	"potion": preload("res://scenes/health_potion.tscn"),
	"shield": preload("res://scenes/shield_potion.tscn"),
	"crate": preload("res://scenes/props/crate.tscn"),
	"stone": preload("res://scenes/props/stone_block.tscn"),
	"barrel": preload("res://scenes/props/barrel.tscn"),
	"lever": preload("res://scenes/props/lever.tscn"),
	"skeleton": preload("res://scenes/enemies/skeleton.tscn"),
	"zombie": preload("res://scenes/enemies/zombie_female.tscn"),
	"golem": preload("res://scenes/enemies/golem.tscn"),
	"wolf": preload("res://scenes/enemies/wolf.tscn"),
	"wisp": preload("res://scenes/enemies/wisp.tscn"),
	"bat": preload("res://scenes/enemies/bat.tscn"),
	"knight": preload("res://scenes/enemies/dark_knight.tscn"),
	"mage": preload("res://scenes/enemies/skeleton_mage.tscn"),
	"gargoyle": preload("res://scenes/enemies/gargoyle.tscn"),
}
const P := {
	"bridge": "res://scripts/castle/drawbridge.gd",
	"bolt": "res://scripts/castle/lightning_strike.gd",
	"cannon": "res://scripts/castle/cannon.gd",
	"saw": "res://scripts/castle/saw.gd",
	"vent": "res://scripts/castle/flame_vent.gd",
	"crumble": "res://scripts/castle/crumble_platform.gd",
	"cage": "res://scripts/castle/cage.gd",
	"torch_switch": "res://scripts/castle/torch_switch.gd",
	"door": "res://scripts/props/crystal_door.gd",
	"torch": "res://scripts/props/torch.gd",
	"lava": "res://scripts/props/poison_water.gd",
	"spike": "res://scripts/props/stalactite.gd",
	"platform": "res://scripts/props/crystal_platform.gd",
}
const FLOOR := Vector2i(0, 0)  # suelo con borde (alfombra/musgo oscuro)
const SOIL := Vector2i(0, 1)
const STONE_TOP := Vector2i(8, 0)
const STONE := Vector2i(8, 1)
const LAVA_TOP := Vector2i(12, 1)
const LAVA := Vector2i(13, 1)
const BRICK := [Vector2i(12, 0), Vector2i(13, 0)]
const DECO := [Vector2i(7, 7), Vector2i(8, 7), Vector2i(8, 8), Vector2i(1, 5), Vector2i(7, 8)]
const BOTTOM_ROW := 12
const TOP_ROW := -44
# Columnas de cada zona.
const MOAT := [21, 32]
const SHAFT_L := 219  # pared izquierda del pozo de la torre
const SHAFT_R := 223  # pared derecha
const TOWER_TOP := -29  # fila de las almenas altas
const DUNGEON_ROW := 2
const ARENA_WALL := 478
const ARENA_END := 506
const ARENA_ROW := 2

var mid: TileMapLayer
var deco: TileMapLayer
var back: TileMapLayer  # pared del fondo de las salas interiores
var root: Node2D
var ground := {}  # columna -> fila del suelo
var pools := []  # [x0, x1, fila]
var ledges := {}  # [x, fila] -> true (salientes sueltos)
var walls := []  # [x, fila_arriba, fila_abajo] columnas macizas
var ceil_over := []  # [x0, x1, fila del techo]
var ceiling := {}
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.seed = 4044
	root = Node2D.new()
	root.name = "level_04"
	root.set_script(load("res://scripts/level.gd"))
	var grant: Array[String] = ["dash", "high_jump", "charged_attack", "double_jump", "wall_jump"]
	root.set("grant_abilities", grant)

	var bg := CanvasLayer.new()
	bg.name = "Fondo"
	bg.set_script(load("res://scripts/parallax_bg.gd"))
	bg.set("style", "castillo")
	bg.set("sky_top", Color("15132a"))
	bg.set("sky_bottom", Color("4a3a6a"))
	_add(root, bg)

	var tm := Node2D.new()
	tm.name = "TileMap"
	_add(root, tm)
	var ts: TileSet = load(TILESET_RES)
	back = TileMapLayer.new()
	back.name = "fondo"
	back.tile_set = ts
	back.z_index = -1
	back.modulate = Color(0.38, 0.33, 0.42)
	back.collision_enabled = false
	back.occlusion_enabled = false
	_add(tm, back)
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


func _ledge(x0: int, x1: int, row: int) -> void:
	for x in range(x0, x1 + 1):
		ledges[Vector2i(x, row)] = true


func _layout() -> void:
	# --- Puente levadizo y murallas (tormenta) ---
	_flat(-6, 20, 0)
	_pool(MOAT[0], MOAT[1], 1)  # foso de lava bajo el puente
	_flat(33, 58, 0)
	_flat(59, 63, -3)  # escalones de la muralla (salto alto)
	_flat(64, 69, -6)
	_flat(70, 95, -6)  # adarve con rayos y gárgolas
	# 96..100 hueco: salto + dash
	_flat(101, 112, -6)
	# --- Patio ---
	_flat(113, 118, -3)
	_flat(119, 210, 0)
	_ledge(152, 158, -4)  # balcón del mago
	_ledge(177, 181, -4)
	# --- Torre: pozo de salto de pared y almenas altas ---
	_flat(211, SHAFT_R - 1, 0)  # hasta el fondo del pozo (se entra por debajo de su pared)
	walls.append([SHAFT_L, TOWER_TOP - 10, -3])  # se entra por debajo
	walls.append([SHAFT_R, TOWER_TOP + 1, 0])
	_flat(SHAFT_R, 236, TOWER_TOP)
	# 237..242 hueco: doble salto
	_flat(243, 250, TOWER_TOP)
	# 251..258 hueco con una plataforma que se derrumba
	_flat(259, 266, TOWER_TOP)
	# Bajada a las mazmorras: salientes en zigzag.
	_ledge(268, 271, TOWER_TOP + 6)
	_ledge(274, 277, TOWER_TOP + 12)
	_ledge(268, 271, TOWER_TOP + 18)
	_ledge(274, 277, TOWER_TOP + 24)
	# --- Mazmorras ---
	_flat(267, 300, DUNGEON_ROW)
	_flat(301, 316, DUNGEON_ROW)
	_pool(317, 340, DUNGEON_ROW)  # lago de lava con plataformas que caen
	_flat(341, 362, DUNGEON_ROW)
	_pool(363, 368, DUNGEON_ROW)  # hueco de lava: dash o doble salto
	_flat(369, 392, DUNGEON_ROW)
	# --- Biblioteca oscura ---
	_flat(393, 477, DUNGEON_ROW)
	_ledge(410, 414, -2)  # estanterías
	_ledge(418, 422, -5)
	_ledge(440, 446, -3)
	# Columnas para salto de pared (premio arriba, entre las dos).
	walls.append([432, -8, -1])
	walls.append([436, -8, -1])
	# --- Salón del trono ---
	_flat(ARENA_WALL, ARENA_END, ARENA_ROW)
	ceil_over = [
		[280, 300, -6], [301, 392, -5], [393, 477, -9], [ARENA_WALL - 2, ARENA_END, -18],
	]


func _ceil_row(x: int) -> int:
	for c in ceil_over:
		if x >= c[0] and x <= c[1]:
			return c[2] + int(roundf(sin(x * 0.31) * 0.6)) if c[0] != ARENA_WALL - 2 else c[2]
	return -999


func _is_pool(x: int) -> bool:
	for p in pools:
		if x >= p[0] and x <= p[1]:
			return true
	return false


func _paint() -> void:
	for x in ground:
		var row: int = ground[x]
		var top := FLOOR if x < 113 or x >= 393 else STONE_TOP
		mid.set_cell(Vector2i(x, row), 0, top)
		mid.set_cell(Vector2i(x, row + 1), 0, SOIL if top == FLOOR else STONE)
		for y in range(row + 2, BOTTOM_ROW + 1):
			mid.set_cell(Vector2i(x, y), 0, BRICK[1 if (x * 7 + y * 3) % 6 == 0 else 0])
	for p in pools:
		for x in range(p[0], p[1] + 1):
			mid.set_cell(Vector2i(x, p[2]), 0, LAVA_TOP)
			mid.set_cell(Vector2i(x, p[2] + 1), 0, LAVA)
	for k in ledges:
		mid.set_cell(k, 0, STONE_TOP)
	for w in walls:
		for y in range(w[1], w[2] + 1):
			mid.set_cell(Vector2i(w[0], y), 0, BRICK[0])
	# Torre: el pozo tiene paredes de ladrillo hasta arriba y la torre
	# cuerpo macizo bajo las almenas altas.
	for x in range(SHAFT_R, 267):
		if not ground.has(x) or ground[x] != TOWER_TOP:
			continue
		for y in range(TOWER_TOP + 1, TOWER_TOP + 4):
			mid.set_cell(Vector2i(x, y), 0, BRICK[(x + y) % 2])
	# Almenas (dientes) sobre los adarves y las torres.
	for x in ground:
		var row: int = ground[x]
		if (row == -6 and x >= 70 and x <= 112) or row == TOWER_TOP:
			if x % 3 == 0:
				deco.set_cell(Vector2i(x, row - 1), 0, BRICK[0])
	# Techos de las mazmorras, biblioteca y salón.
	for x in range(262, ARENA_END + 1):
		var c := _ceil_row(x)
		if c == -999:
			continue
		ceiling[x] = c
		for y in range(c + 1, ground.get(x, 2) + (2 if _is_pool(x) else 0)):
			back.set_cell(Vector2i(x, y), 0, BRICK[1 if (x * 3 + y * 5) % 9 == 0 else 0])
		mid.set_cell(Vector2i(x, c), 0, STONE)
		for y in range(c - 8, c):
			mid.set_cell(Vector2i(x, y), 0, BRICK[1 if (x * 5 + y) % 7 == 0 else 0])
	# Pared que separa la bajada de la torre del exterior: la torre baja
	# hasta las mazmorras por dentro.
	for y in range(TOWER_TOP - 6, -2):
		mid.set_cell(Vector2i(279, y), 0, BRICK[(y + 1) % 2])
	# Bordes del mundo.
	for x in [-7, -8, ARENA_END + 1, ARENA_END + 2]:
		for y in range(TOP_ROW, BOTTOM_ROW + 1):
			mid.set_cell(Vector2i(x, y), 0, BRICK[0])
	# Adornos sobre el suelo.
	for x in ground:
		var row: int = ground[x]
		if _is_pool(x) or rng.randf() > 0.1:
			continue
		if ground.get(x - 1) != row or ground.get(x + 1) != row:
			continue
		deco.set_cell(Vector2i(x, row - 1), 0, DECO[rng.randi() % DECO.size()])


## Columna maciza encima de una puerta hasta el techo.
func _door_rock(x: int, row: int) -> void:
	for y in range(ceiling.get(x, row - 9), row - 3):
		mid.set_cell(Vector2i(x, y), 0, STONE)
	mid.set_cell(Vector2i(x, row - 4), 0, STONE)


## Y de la superficie pisable en la columna x.
func gy(x: int) -> float:
	var row: int = ground[x]
	if _is_pool(x):
		row -= 2
	return row * 16 + 2.0


func ly(row: int) -> float:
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
	cam.limit_top = TOP_ROW * 16
	cam.limit_bottom = (BOTTOM_ROW - 2) * 16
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
	var cps := [[40, "Checkpoint1", 0], [121, "Checkpoint2", 0], [214, "Checkpoint3", 0],
		[284, "Checkpoint4", 0], [372, "Checkpoint5", 0], [470, "Checkpoint6", 0]]
	for c in cps:
		var cp: Node2D = S.checkpoint.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		cp.name = c[1]
		cp.position = Vector2(cx(c[0]), gy(c[0]))
		_add(root, cp)

	_lights()
	_walls_zone()
	_courtyard()
	_tower()
	_dungeon()
	_library()
	_objects()
	_enemies()
	_coins()
	_arena()

	var env := Node.new()
	env.name = "Ambiente"
	env.set_script(load("res://scripts/environment_controller.gd"))
	env.set("preset", "castillo")
	env.set("crystal_path", NodePath("../SalonTrono/Fragment"))
	_add(root, env)


func _node(script_key: String, node_name: String, parent: Node, pos: Vector2, props := {}) -> Node2D:
	var n: Node2D
	match script_key:
		"door", "platform", "crumble", "cage", "torch_switch":
			n = StaticBody2D.new()
		"bolt", "saw", "vent", "lava", "spike":
			n = Area2D.new()
		"bridge":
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


func _holder(n: String) -> Node2D:
	var h := Node2D.new()
	h.name = n
	_add(root, h)
	return h


## Antorchas en las paredes (no en la biblioteca, que está a oscuras).
func _lights() -> void:
	var holder := _holder("Luces")
	var i := 0
	for x in [6, 16, 36, 50, 62, 76, 90, 106, 124, 140, 160, 186, 204, 214, 226, 248, 264, 272, 290, 306, 346, 358, 376, 388, 482, 490, 498, 504]:
		if not ground.has(x):
			continue
		i += 1
		_node("torch", "Antorcha%d" % i, holder, Vector2(cx(x), gy(x) - 22.0))


func _walls_zone() -> void:
	var holder := _holder("Murallas")
	# Puente levadizo: bisagra en el lado del castillo (borde del foso).
	var bridge := _node("bridge", "PuenteLevadizo", holder, Vector2(MOAT[1] * 16.0 + 16.0, ly(0) - 2.0),
		{"length": (MOAT[1] - MOAT[0] + 1) * 16.0})
	var lever: Node2D = S.lever.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	lever.name = "PalancaPuente"
	lever.position = Vector2(cx(17), gy(17))
	_add(holder, lever)
	lever.connect("activated", Callable(bridge, "set_active").bind(true), CONNECT_PERSIST)
	var w := (MOAT[1] - MOAT[0] + 1) * 16.0
	_node("lava", "Foso", holder, Vector2(MOAT[0] * 16 + w / 2.0, ly(1)),
		{"size": Vector2(w, 22), "bubble_color": Color(1.0, 0.7, 0.2, 0.9), "bounce": -380.0})
	# Rayos sobre el adarve.
	var k := 0
	for b in [[78, 0.0], [86, 1.4], [93, 2.6], [104, 0.8], [109, 2.2]]:
		k += 1
		_node("bolt", "Rayo%d" % k, holder, Vector2(cx(b[0]), gy(b[0])), {"offset": b[1], "period": 3.4})


func _courtyard() -> void:
	var holder := _holder("Patio")
	var k := 0
	for c in [[168, 0.0], [206, 1.5]]:
		k += 1
		_node("cannon", "Canon%d" % k, holder, Vector2(cx(c[0]), gy(c[0])), {"dir": -1, "period": 3.2, "offset": c[1], "reach": 300.0})
	k = 0
	for c in [[128, "man", 0], [164, "woman", 1], [197, "girl", 2]]:
		k += 1
		_node("cage", "Jaula%d" % k, holder, Vector2(cx(c[0]), gy(c[0])), {"kind": c[1], "line": c[2], "coins": 4})


func _tower() -> void:
	var holder := _holder("Torre")
	# Plataforma que se derrumba en el hueco de las almenas altas.
	_node("crumble", "Derrumbe1", holder, Vector2(cx(254.5), ly(TOWER_TOP) - 2.0), {"tiles": 3})
	# Rayos también arriba.
	_node("bolt", "RayoTorre1", holder, Vector2(cx(230), ly(TOWER_TOP)), {"period": 3.0, "offset": 0.5})
	_node("bolt", "RayoTorre2", holder, Vector2(cx(262), ly(TOWER_TOP)), {"period": 3.0, "offset": 2.0})


func _dungeon() -> void:
	var holder := _holder("Mazmorras")
	var y := ly(DUNGEON_ROW)
	_node("saw", "Sierra1", holder, Vector2(cx(287), y - 9.0), {"travel": 9 * 16.0, "speed": 60.0})
	var k := 0
	for v in [[303, 0.0], [307, 0.9], [311, 1.8]]:
		k += 1
		_node("vent", "Fuego%d" % k, holder, Vector2(cx(v[0]), y), {"offset": v[1], "period": 2.7, "on_time": 0.9, "length": 44.0})
	# Lago de lava: plataformas que caen.
	var w := (340 - 317 + 1) * 16.0
	_node("lava", "Lava1", holder, Vector2(317 * 16 + w / 2.0, ly(DUNGEON_ROW)), {"size": Vector2(w, 22), "bubble_color": Color(1.0, 0.7, 0.2, 0.9), "bounce": -380.0})
	k = 0
	for px in [320.5, 325.5, 330.5, 335.5]:
		k += 1
		_node("crumble", "Derrumbe%d" % (k + 1), holder, Vector2(cx(px), ly(DUNGEON_ROW - 1) - 2.0), {"tiles": 3, "delay": 0.6})
	# Fuego desde la pared y sierra en el pasillo.
	_node("saw", "Sierra2", holder, Vector2(cx(344), y - 9.0), {"travel": 12 * 16.0, "speed": 85.0, "offset": 1.0})
	w = (368 - 363 + 1) * 16.0
	_node("lava", "Lava2", holder, Vector2(363 * 16 + w / 2.0, ly(DUNGEON_ROW)), {"size": Vector2(w, 22), "bubble_color": Color(1.0, 0.7, 0.2, 0.9), "bounce": -380.0})
	_node("vent", "FuegoTecho1", holder, Vector2(cx(380), (ceiling[380] + 1) * 16.0), {"dir": Vector2.DOWN, "length": 64.0, "period": 2.4, "on_time": 0.8})
	_node("vent", "FuegoTecho2", holder, Vector2(cx(386), (ceiling[386] + 1) * 16.0), {"dir": Vector2.DOWN, "length": 64.0, "period": 2.4, "on_time": 0.8, "offset": 1.2})


## Biblioteca: oscura; dos antorchas apagadas abren la puerta del salón.
func _library() -> void:
	var holder := _holder("Biblioteca")
	var door := _node("door", "PuertaSalon", holder, Vector2(cx(474), gy(474)))
	_door_rock(474, ground[474])
	var paths: Array[NodePath] = []
	var t1 := _node("torch_switch", "AntorchaApagada1", holder, Vector2(cx(452), gy(452)), {"duration": 0.0})
	var t2 := _node("torch_switch", "AntorchaApagada2", holder, Vector2(cx(464), gy(464)), {"duration": 0.0})
	# La puerta se abre cuando las dos están encendidas (lo maneja level_04.gd).
	t1.set("targets", paths)
	t2.set("targets", paths)
	var gate := Node.new()
	gate.name = "DosAntorchas"
	gate.set_script(load("res://scripts/castle/torch_gate.gd"))
	_add(holder, gate)
	gate.set("torches", [gate.get_path_to(t1), gate.get_path_to(t2)])
	gate.set("door", gate.get_path_to(door))
	# Una antorcha más que abre un atajo con plataformas (premio).
	var plats := []
	for p in [[425.5, -3], [428.5, -6]]:
		plats.append(_node("platform", "Estante%d" % (plats.size() + 1), holder, Vector2(cx(p[0]), ly(p[1])), {"mode": "switch", "tiles": 2}))
	var t3 := _node("torch_switch", "AntorchaApagada3", holder, Vector2(cx(424), gy(424)), {"duration": 0.0})
	var p3: Array[NodePath] = []
	for p in plats:
		p3.append(t3.get_path_to(p))
	t3.set("targets", p3)


func _objects() -> void:
	var objs := _holder("Objetos")
	var list := [
		["crate", 10, "coin"], ["barrel", 44, ""], ["crate", 52, "coins"], ["crate", 52, "", 1],
		["barrel", 74, ""], ["crate", 122, "coin"], ["barrel", 136, ""], ["crate", 146, "coins"],
		["stone", 172, "potion"], ["crate", 189, "coins"], ["barrel", 190, ""], ["crate", 212, "coin"],
		["barrel", 246, ""], ["crate", 270, "coins"], ["barrel", 296, ""], ["stone", 345, "coin"],
		["crate", 356, "coins"], ["barrel", 374, ""], ["stone", 398, "coin"], ["crate", 404, "coins"],
		["barrel", 450, ""], ["crate", 466, "shield"],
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
	var pots := _holder("Pociones")
	var i := 0
	for x in [42, 117, 216, 264, 300, 371, 430, 471]:
		var p: Node2D = S.potion.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		i += 1
		p.name = "Pocion%d" % i
		p.position = Vector2(cx(x), gy(x) - 2.0)
		_add(pots, p)
	var shields := _holder("Escudos")
	i = 0
	for x in [56, 212, 286, 468]:
		var p: Node2D = S.shield.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		i += 1
		p.name = "Escudo%d" % i
		p.position = Vector2(cx(x), gy(x) - 2.0)
		_add(shields, p)


func _enemies() -> void:
	var holder := _holder("enemigos")
	var list := [
		# Murallas
		["skeleton", 46, 0], ["knight", 56, 0], ["gargoyle", 82, -40], ["skeleton", 88, 0],
		["gargoyle", 102, -40], ["bat", 108, -50],
		# Patio
		["knight", 134, 0], ["zombie", 150, 0], ["mage", 155, "l-4"], ["knight", 176, 0],
		["mage", 179, "l-4"], ["wolf", 192, 0], ["skeleton", 202, 0],
		# Almenas altas
		["gargoyle", 246, -40], ["knight", 262, 0],
		# Mazmorras
		["zombie", 296, 0], ["golem", 350, 0], ["wolf", 358, 0], ["skeleton", 375, 0],
		["knight", 388, 0], ["bat", 330, -60],
		# Biblioteca
		["mage", 400, 0], ["wisp", 408, -30], ["mage", 444, "l-3"], ["wisp", 438, -40],
		["skeleton", 456, 0], ["zombie", 460, 0], ["wisp", 466, -30],
	]
	var n := {}
	for e in list:
		var node: Node2D = S[e[0]].instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		n[e[0]] = n.get(e[0], 0) + 1
		node.name = "%s_%d" % [e[0], n[e[0]]]
		var x: int = e[1]
		var y := 0.0
		if e[2] is String:
			y = ly(int(e[2].substr(1)))
		else:
			y = gy(x) + e[2]
		node.position = Vector2(cx(x), y)
		if e[0] in ["skeleton", "golem", "knight", "zombie", "wolf"]:
			node.set("start_direction", -1)
		_add(holder, node)


func _coins() -> void:
	var holder := _holder("coins")
	var pts := []
	for r in [[4, 14], [36, 44], [72, 80], [114, 118], [138, 146], [184, 192], [226, 234], [243, 249],
			[288, 298], [342, 352], [396, 404], [448, 456], [480, 486]]:
		for x in range(r[0], r[1] + 1, 2):
			if ground.has(x) and not _is_pool(x):
				pts.append(Vector2(cx(x), gy(x) - 12.0))
	# Arcos sobre los huecos y el pozo de la torre.
	for a in [[96, 100, -6], [237, 242, TOWER_TOP], [363, 368, DUNGEON_ROW]]:
		var n: int = a[1] - a[0] + 1
		for k in n:
			var t := (k + 0.5) / n
			pts.append(Vector2(a[0] * 16 + t * n * 16, a[2] * 16 - 18.0 - sin(t * PI) * 36.0))
	for y in range(-4, TOWER_TOP, -4):
		pts.append(Vector2(cx(SHAFT_L + 2), y * 16.0))
	# Premio arriba de las columnas de la biblioteca.
	for c in [433, 434, 435]:
		pts.append(Vector2(cx(c), ly(-7)))
	var i := 0
	for p in pts:
		var c: Node2D = S.coin.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		i += 1
		c.name = "Coin%d" % i
		c.position = p
		_add(holder, c)


func _arena() -> void:
	var arena := Node2D.new()
	arena.name = "SalonTrono"
	arena.set_script(load("res://scripts/boss/boss_arena.gd"))
	arena.position = Vector2(cx(ARENA_WALL) - 8.0, gy(ARENA_WALL))
	arena.set("boss_path", NodePath("Morgrath"))
	arena.set("boss_name", "Morgrath el Nigromante")
	arena.set("wall_tileset", load("res://assets/sprites/castle/castle_tileset.png"))
	arena.set("wall_x", 0.0)
	arena.set("trigger_x", 64.0)
	arena.set("wall_height", 12)
	arena.set("lock_camera", true)
	arena.set("fragment_pos", Vector2(13 * 16.0, -40))
	_add(root, arena)
	var boss := CharacterBody2D.new()
	boss.name = "Morgrath"
	boss.set_script(load("res://scripts/boss/morgrath_boss.gd"))
	boss.position = Vector2(13 * 16.0, 0)
	boss.set("arena_left", cx(ARENA_WALL + 2))
	boss.set("arena_right", cx(ARENA_END - 2))
	boss.set("floor_y", gy(ARENA_WALL))
	boss.set("ceiling_y", (ARENA_ROW - 15) * 16.0)
	_add(arena, boss)
	# Trono al fondo (adorno) y estandartes.
	var throne := Polygon2D.new()
	throne.name = "Trono"
	throne.color = Color("2a1a3a")
	throne.polygon = PackedVector2Array([Vector2(22 * 16, 0), Vector2(22 * 16, -40), Vector2(23 * 16, -56),
		Vector2(24 * 16, -40), Vector2(25 * 16, -40), Vector2(25 * 16, 0)])
	throne.z_index = -1
	_add(arena, throne)
	for bx in [5, 12, 19, 25]:
		var ban := Polygon2D.new()
		ban.name = "Estandarte%d" % bx
		ban.color = Color("5a2a7a")
		var x0: float = bx * 16.0
		ban.polygon = PackedVector2Array([Vector2(x0, -150), Vector2(x0 + 14, -150), Vector2(x0 + 14, -110), Vector2(x0 + 7, -104), Vector2(x0, -110)])
		ban.z_index = -1
		_add(arena, ban)


func _add(parent: Node, n: Node) -> void:
	parent.add_child(n)
	n.owner = root
