extends Node
## Construye el nivel 6, el Pueblo de los Tejados, atacado y en
## llamas, en el otro reino:
##   arco de entrada -> mercado -> primer canal -> casa atacada -> canal grande
##   (se cruza de tejado en tejado) -> plaza del reloj -> otra casa atacada ->
##   segundo canal, ya de noche -> última calle -> Tanque Gigante -> arco y
##   escaleras que suben a los techos (el nivel 7).
##   godot --headless --path . res://tools/build_level_06.tscn

const LEVEL := "res://scenes/levels/level_06.tscn"
const TILESET_RES := "res://assets/sprites/town/town_tileset.tres"
const TOWN := "res://assets/sprites/town/"
const S := {
	"sai": preload("res://scenes/sai.tscn"),
	"hud": preload("res://scenes/ui/hud.tscn"),
	"kill": preload("res://scenes/kill_zone.tscn"),
	"checkpoint": preload("res://scenes/checkpoint.tscn"),
	"coin": preload("res://scenes/coin.tscn"),
	"potion": preload("res://scenes/health_potion.tscn"),
	"shield": preload("res://scenes/shield_potion.tscn"),
	"crate": preload("res://scenes/props/crate.tscn"),
	"barrel": preload("res://scenes/props/barrel.tscn"),
	"slime": preload("res://scenes/enemies/slime_purple.tscn"),
	"zombie": preload("res://scenes/enemies/zombie.tscn"),
	"zombie_female": preload("res://scenes/enemies/zombie_female.tscn"),
	"sword": preload("res://scenes/enemies/sword_robot.tscn"),
	"boxer": preload("res://scenes/enemies/boxer_robot.tscn"),
	"knight": preload("res://scenes/enemies/dark_knight.tscn"),
	"drone": preload("res://scenes/enemies/drone.tscn"),
	"tank": preload("res://scenes/enemies/tank.tscn"),
}
const STREET := Vector2i(4, 0)
const COBBLE := Vector2i(4, 1)
const FILL := [Vector2i(12, 0), Vector2i(13, 0)]
const BUSHES := [Vector2i(1, 3), Vector2i(1, 4), Vector2i(1, 6), Vector2i(1, 5)]
const SIGN := Vector2i(8, 3)
const BOTTOM_ROW := 8
const FIRST := -6
const END := 474
## Arco por el que se entra desde la pradera, justo detrás de Sai.
const ENTRY := -1
## El arco, las escaleras (primera columna) y la casa a la que suben.
const GATE := 445
const STAIRS := 450
const TOP_HOUSE := 462
## Arena del Tanque Gigante: columna del muro y dónde acaba.
const ARENA := 414
const ARENA_END := 441
## Tramos de calle (primera y última columna); lo que falta son canales.
const GROUND := [[-6, 76], [83, 150], [218, 330], [373, END]]
const WATER_ROW := 3
## Dibujo, altura donde se pisa y ancho de esa parte.
const HOUSES := {
	1: ["house_1", 58.0, 84.0],
	2: ["house_2", 90.0, 84.0],
	3: ["house_3", 122.0, 68.0],
	4: ["house_4", 90.0, 100.0],
	5: ["house_5", 58.0, 68.0],
}
## [casa, columna del centro]
const STREET_HOUSES := [
	[5, 18], [1, 27], [2, 35], [3, 43], [4, 62], [2, 71],
	[2, 90], [5, 98], [3, 131], [1, 139],
	[1, 224], [5, 241], [2, 254], [3, 262], [4, 280], [2, 318],
	[1, 378], [4, 387], [3, 396], [4, TOP_HOUSE], [2, 6],
]
const CANAL_HOUSES := [
	[1, 156], [2, 164], [3, 172], [4, 181], [1, 190], [5, 206], [1, 213],
	[1, 335], [2, 343], [3, 351], [1, 360],
]
const DOCKS := [79.0, 196.5, 200.5, 367.0]
const STALLS := [52, 105, 146, 246, 312, 326]
const TOWER := 271
const LAMPS := [9, 57, 86, 125, 149, 220, 236, 288, 309, 329, 375, 404]
const CHECKPOINTS := [86, 148, 220, 327, 375, 409]
## Punto de control a mitad del canal grande, sobre un tejado.
const ROOF_CHECKPOINT := 181
const ATTACKED := [115, 300]
const HAY := [47, 268]

var root: Node2D
var mid: TileMapLayer
var deco: TileMapLayer
var ground := {}
## Altura del tejado (en píxeles, hacia arriba) por columna de centro.
var roofs := {}
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.seed = 6161
	root = Node2D.new()
	root.name = "level_06"
	root.set_script(load("res://scripts/level.gd"))
	var grant: Array[String] = ["dash", "high_jump", "charged_attack", "double_jump", "wall_jump"]
	root.set("grant_abilities", grant)
	var bg := CanvasLayer.new()
	bg.name = "Fondo"
	bg.set_script(load("res://scripts/parallax_bg.gd"))
	bg.set("style", "pueblo")
	bg.set("horizon_world_y", -50.0)
	_add(root, bg)
	var tm := Node2D.new()
	tm.name = "TileMap"
	_add(root, tm)
	var ts := _tileset()
	deco = _layer(tm, "deco", ts, 0, false)
	mid = _layer(tm, "mid", ts, 1, true)
	for g in GROUND:
		for x in range(g[0], g[1] + 1):
			ground[x] = 0
	_paint()
	_place()
	preload("res://tools/blue_slimes.gd").build(root, LEVEL)
	preload("res://tools/merchants.gd").build(root, LEVEL)
	preload("res://tools/shield_guards.gd").build(root, LEVEL)
	var ps := PackedScene.new()
	ps.pack(root)
	print("guardado: ", ResourceSaver.save(ps, LEVEL))
	root.free()
	get_tree().quit()


## Mismas colisiones que el del bosque, con el dibujo de la calle.
func _tileset() -> TileSet:
	var ts: TileSet = load("res://assets/sprites/forest/forest_tileset.tres").duplicate(true)
	var src := ts.get_source(ts.get_source_id(0)) as TileSetAtlasSource
	src.texture = load(TOWN + "town_tileset.png")
	ResourceSaver.save(ts, TILESET_RES)
	return load(TILESET_RES)


func _layer(parent: Node, n: String, ts: TileSet, z: int, solid: bool) -> TileMapLayer:
	var l := TileMapLayer.new()
	l.name = n
	l.tile_set = ts
	l.z_index = z
	l.collision_enabled = solid
	_add(parent, l)
	return l


func _paint() -> void:
	for x in ground:
		mid.set_cell(Vector2i(x, 0), 0, STREET)
		mid.set_cell(Vector2i(x, 1), 0, COBBLE)
		for y in range(2, BOTTOM_ROW + 3):
			mid.set_cell(Vector2i(x, y), 0, FILL[1 if (x * 7 + y * 3) % 5 == 0 else 0])
	# Cimientos de las casas que salen del agua (no se pisan).
	for h in CANAL_HOUSES:
		var half := 2 if HOUSES[h[0]][2] < 80.0 else 3
		for x in range(h[1] - half, h[1] + half + (1 if half == 2 else 0)):
			for y in range(0, BOTTOM_ROW + 3):
				deco.set_cell(Vector2i(x, y), 0, COBBLE if y == 0 else FILL[1 if (x + y) % 3 == 0 else 0])
	# Límite derecho.
	for y in range(-24, BOTTOM_ROW + 3):
		mid.set_cell(Vector2i(END + 1, y), 0, FILL[0])
	# Arbustos entre las casas.
	var busy := CHECKPOINTS + LAMPS + HAY + [2, 6, 12, 23, 82, 103, 232, GATE, TOWER]
	var x := FIRST + 1
	while x < END - 1:
		x += rng.randi_range(4, 8)
		if not (ground.has(x) and ground.has(x - 1) and ground.has(x + 1)):
			continue
		if x >= ARENA - 2 and x <= ARENA_END or x >= STAIRS - 2:
			continue
		if busy.any(func(b): return absi(b - x) < 3) or STALLS.any(func(b): return absi(b - x) < 4) or ATTACKED.any(func(b): return absi(b - x) < 7):
			continue
		deco.set_cell(Vector2i(x, -1), 0, BUSHES[rng.randi() % BUSHES.size()])
	for s in [15, 144]:
		deco.set_cell(Vector2i(s, -1), 0, SIGN)


func cx(x: float) -> float:
	return x * 16.0 + 8.0


func _place() -> void:
	_houses()
	var sai: Node2D = _inst("sai", "sai", root, Vector2(cx(2), -8.0))
	var cam := Camera2D.new()
	cam.name = "Camera2D"
	cam.zoom = Vector2(4, 4)
	cam.limit_left = FIRST * 16
	cam.limit_right = (END + 1) * 16
	cam.limit_top = -24 * 16
	cam.limit_bottom = (BOTTOM_ROW + 1) * 16
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 6.0
	sai.add_child(cam)
	cam.owner = root
	var kill: Area2D = _inst("kill", "killZone", root, Vector2.ZERO)
	var ks := CollisionShape2D.new()
	ks.name = "CollisionShape2D"
	ks.shape = WorldBoundaryShape2D.new()
	ks.position = Vector2(0, (BOTTOM_ROW + 3) * 16)
	kill.add_child(ks)
	ks.owner = root
	_inst("hud", "HUD", root, Vector2.ZERO)
	for i in CHECKPOINTS.size():
		_inst("checkpoint", "Checkpoint%d" % (i + 1), root, Vector2(cx(CHECKPOINTS[i]), 0))
	_inst("checkpoint", "CheckpointTejado", root, Vector2(cx(ROOF_CHECKPOINT), -roofs[ROOF_CHECKPOINT]))
	var man := Node2D.new()
	man.name = "Mensajero"
	man.set_script(load("res://scripts/props/messenger.gd"))
	man.set("lines", PackedStringArray(["¡Mi pueblo está en llamas, Sai!", "Los robots destruyeron nuestras casas.", "¡Sube a los tejados para cruzar los canales!"]))
	man.position = Vector2(cx(12), 0)
	_add(root, man)
	var traps := _holder("Paja")
	for i in HAY.size():
		var h := Node2D.new()
		h.name = "Paja%d" % (i + 1)
		h.set_script(load("res://scripts/props/hay_bale.gd"))
		h.position = Vector2(cx(HAY[i]), 0)
		_add(traps, h)
	_things()
	_enemies()
	_coins()
	var houses := _holder("Casas")
	houses.set_script(load("res://scripts/village_houses.gd"))
	var spots: Array[Vector2] = []
	for x in ATTACKED:
		spots.append(Vector2(cx(x), 0))
	houses.set("spots", spots)
	houses.set("count", spots.size())
	var kinds: Array[String] = ["sword_robot", "zombie", "sword_robot", "zombie_female"]
	houses.set("enemy_kinds", kinds)
	var exit := Area2D.new()
	exit.name = "FinDelNivel"
	exit.set_script(load("res://scripts/props/level_exit.gd"))
	# En los últimos peldaños: Sai acaba de subir solo, y el nivel 7 empieza en
	# lo alto de estas escaleras, sobre este mismo tejado.
	exit.position = Vector2(TOP_HOUSE * 16.0 - 62.0, -40)
	exit.set("size", Vector2(24, 300))
	exit.set("locked", true)
	exit.set("walk_through", true)
	exit.set("walk_time", 0.1)
	_add(root, exit)
	_arena()
	var env := Node.new()
	env.name = "Ambiente"
	env.set_script(load("res://scripts/environment_controller.gd"))
	env.set("preset", "pueblo")
	_add(root, env)


## El Tanque Gigante llega por la derecha; Sai tiene tres andamios.
func _arena() -> void:
	var arena := Node2D.new()
	arena.name = "ArenaTanque"
	arena.set_script(load("res://scripts/boss/boss_arena.gd"))
	arena.position = Vector2(ARENA * 16.0 + 8.0, 0)
	arena.set("boss_path", NodePath("TanqueGigante"))
	arena.set("boss_name", "Tanque Gigante")
	arena.set("wall_tileset", load(TOWN + "town_tileset.png"))
	arena.set("wall_height", 12)
	arena.set("trigger_x", 56.0)
	arena.set("camera_zoom", 3.0)
	arena.set("gives_fragment", false)
	arena.set("exit_path", NodePath("../FinDelNivel"))
	_add(root, arena)
	var boss := CharacterBody2D.new()
	boss.name = "TanqueGigante"
	boss.set_script(load("res://scripts/boss/giant_tank.gd"))
	boss.position = Vector2(335, 0)
	boss.set("arena_left", arena.position.x + 8.0)
	boss.set("arena_right", arena.position.x + 368.0)
	_add(arena, boss)
	for a in [["AndamioIzquierdo", 44, 60.0, 56.0], ["AndamioDerecho", 190, 60.0, 56.0], ["AndamioAlto", 145, 96.0, 72.0]]:
		var s := Node2D.new()
		var high: bool = a[2] > 70.0
		s.name = a[0]
		s.set_script(load("res://scripts/props/scaffold.gd"))
		s.set("texture", load("res://assets/sprites/boss/giant_tank/platform_%s.png" % ("high" if high else "low")))
		s.set("top", a[2])
		s.set("width", a[3])
		s.set("breakable", not high)
		s.position = Vector2(a[1], 1 if not high else 0)
		_add(arena, s)


func _houses() -> void:
	var holder := _holder("Pueblo")
	var i := 0
	var stairs := StaticBody2D.new()
	stairs.name = "Escaleras"
	stairs.set_script(load("res://scripts/props/stairs.gd"))
	stairs.position = Vector2(STAIRS * 16.0 + 11.0, 0)
	_add(root, stairs)
	for x in [ENTRY, GATE]:
		_town(holder, "Arco%d" % x, "gate", Vector2(cx(x), 1))
	for h in STREET_HOUSES + CANAL_HOUSES:
		i += 1
		var kind: Array = HOUSES[h[0]]
		roofs[h[1]] = kind[1]
		# Las casas de un número par de casillas quedan alineadas con el suelo.
		var x: float = cx(h[1]) if kind[2] < 80.0 else h[1] * 16.0
		var n := _town(holder, "Casa%d" % i, kind[0], Vector2(x, 1))
		n.set("top", kind[1] + 1.0)
		n.set("width", kind[2])
		n.set("frames", 8)  # FRAMES en tools/art/draw_town.py
	for x in STALLS:
		var n := _town(holder, "Puesto%d" % x, "stall", Vector2(cx(x), 1))
		n.set("top", 37.0)
		n.set("width", 60.0)
	var tower := _town(holder, "TorreDelReloj", "clock_tower", Vector2(cx(TOWER), 1))
	tower.set("top", 171.0)
	tower.set("width", 68.0)
	for k in DOCKS.size():
		var n := _town(holder, "Muelle%d" % (k + 1), "dock", Vector2(cx(DOCKS[k]), 0))
		n.set("sink", 83.0)
		n.set("width", 46.0)
	for x in LAMPS:
		_town(holder, "Farola%d" % x, "lamp", Vector2(cx(x) + 12.0, 1)).set("glow_height", 38.0)
	# El agua llena cada hueco entre dos tramos de calle.
	for k in GROUND.size() - 1:
		var from: int = GROUND[k][1] + 1
		var c := Node2D.new()
		c.name = "Canal%d" % (k + 1)
		c.set_script(load("res://scripts/props/canal.gd"))
		c.position = Vector2(from * 16.0, WATER_ROW * 16.0)
		c.set("size", Vector2((GROUND[k + 1][0] - from) * 16.0, (BOTTOM_ROW + 3 - WATER_ROW) * 16.0))
		_add(root, c)


func _town(parent: Node, n: String, tex: String, pos: Vector2) -> Node2D:
	var t := Node2D.new()
	t.name = n
	t.set_script(load("res://scripts/props/town_prop.gd"))
	t.set("texture", load(TOWN + tex + ".png"))
	t.position = pos
	_add(parent, t)
	return t


func _things() -> void:
	var objs := _holder("Objetos")
	var i := 0
	for o in [["crate", 31, "coin"], ["barrel", 56, ""], ["crate", 67, "coins"], ["crate", 101, "coins"], ["barrel", 135, ""],
			["crate", 229, "shield"], ["crate", 258, "coins"], ["barrel", 285, ""], ["crate", 322, "potion"], ["crate", 383, "coins"]]:
		i += 1
		var node: Node2D = _inst(o[0], "%s_%d" % [o[0], i], objs, Vector2(cx(o[1]), -2.0))
		if o[2] != "":
			node.set("drop", o[2])
	var pots := _holder("Pociones")
	for p in [["potion", 94, 0.0], ["shield", 172, roofs[172]], ["potion", 227, 0.0], ["shield", TOWER, 170.0], ["potion", 314, 0.0], ["shield", 351, roofs[351]], ["potion", 391, 0.0]]:
		_inst(p[0], "Pocion%d" % p[1], pots, Vector2(cx(p[1]), -p[2] - 2.0))


func _enemies() -> void:
	var holder := _holder("enemigos")
	var i := 0
	# Ninguno a menos de 23 columnas de una casa atacada: la casa los quitaría.
	for e in [["slime", 25, 0], ["zombie", 38, 0], ["boxer", 45, 0], ["tank", 61, 0], ["drone", 53, 66], ["zombie_female", 74, 0],
			["sword", 143, 0], ["drone", 152, 66], ["drone", 173, roofs[172] + 66], ["sword", 190, roofs[190]], ["boxer", 213, roofs[213]],
			["sword", 241, roofs[241]], ["boxer", 254, 0], ["tank", 263, 0], ["knight", 274, 0], ["drone", 254, roofs[254] + 66],
			["drone", 352, roofs[351] + 66], ["sword", 360, roofs[360]],
			["knight", 383, 0], ["drone", 391, 66], ["boxer", 391, 0], ["tank", 402, 0]]:
		i += 1
		var node: Node2D = _inst(e[0], "%s_%d" % [e[0], i], holder, Vector2(cx(e[1]), -e[2]))
		if "start_direction" in node:
			node.set("start_direction", -1)


func _coins() -> void:
	var holder := _holder("coins")
	var pts := []
	# En la calle.
	for r in [[20, 24], [64, 68], [92, 96], [122, 126], [242, 246], [290, 294], [380, 384], [398, 402]]:
		for x in range(r[0], r[1] + 1, 2):
			pts.append(Vector2(cx(x), -12.0))
	# Tres sobre cada tejado, siguiendo la cumbre.
	for h in STREET_HOUSES + CANAL_HOUSES:
		if h[1] in [ROOF_CHECKPOINT, TOP_HOUSE]:
			continue
		var x: float = cx(h[1]) if HOUSES[h[0]][2] < 80.0 else h[1] * 16.0
		for k in [-1, 0, 1]:
			pts.append(Vector2(x + k * 20.0, -roofs[h[1]] - 12.0))
	# Encima de la paja, y arcos sobre los muelles.
	for x in HAY:
		for k in 3:
			pts.append(Vector2(cx(x), -56.0 - k * 20.0))
	for d in DOCKS:
		pts.append(Vector2(cx(d), -14.0))
	# Subiendo las escaleras.
	for k in 5:
		pts.append(Vector2(STAIRS * 16.0 + 30.0 + k * 24.0, -34.0 - k * 16.0))
	# Premio por subir a la torre del reloj.
	for k in [-2, -1, 1, 2]:
		pts.append(Vector2(cx(TOWER) + k * 13.0, -182.0))
	for i in pts.size():
		_inst("coin", "Coin%d" % (i + 1), holder, pts[i])


func _holder(n: String) -> Node2D:
	var h := Node2D.new()
	h.name = n
	_add(root, h)
	return h


func _inst(key: String, n: String, parent: Node, pos: Vector2) -> Node:
	var node: Node = S[key].instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	node.name = n
	if node is Node2D:
		node.position = pos
	_add(parent, node)
	return node


func _add(parent: Node, n: Node) -> void:
	parent.add_child(n)
	n.owner = root
