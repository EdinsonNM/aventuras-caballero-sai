extends Node
## Construye el nivel 5, la Pradera Dorada, en el reino del caballero
## mensajero:
##   llegada (Lucero y el mensajero) -> lomas con rollos de paja -> molino que
##   cruza el primer barranco -> aldea atacada -> dos molinos seguidos ->
##   nubes negras, acantilado con paja y caballeros oscuros -> arena del
##   Robot Gigante (jefe final) -> camino de adoquines con las primeras casas
##   en llamas -> arco del pueblo, por donde Sai entra al nivel 6.
##   godot --headless --path . res://tools/build_level_05.tscn

const LEVEL := "res://scenes/levels/level_05.tscn"
const TILESET_RES := "res://assets/sprites/meadow/meadow_tileset.tres"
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
	"drone": preload("res://scenes/enemies/drone.tscn"),
	"slime": preload("res://scenes/enemies/slime_purple.tscn"),
	"skeleton": preload("res://scenes/enemies/skeleton.tscn"),
	"knight": preload("res://scenes/enemies/dark_knight.tscn"),
	"robot": preload("res://scenes/enemies/robot.tscn"),
	"wheel": preload("res://scenes/enemies/wheel_robot.tscn"),
}
const GRASS := Vector2i(4, 0)
const DIRT := Vector2i(4, 1)
const EARTH := [Vector2i(12, 0), Vector2i(13, 0)]
const STONE_TOP := Vector2i(8, 0)
const STONE := Vector2i(8, 1)
## Arbolitos y matas naranjas, calabaza, hongos y arbustos con flores.
const BUSHES := [Vector2i(5, 6), Vector2i(5, 7), Vector2i(5, 8), Vector2i(1, 6), Vector2i(4, 8), Vector2i(8, 6)]
const SIGN := Vector2i(8, 3)
const FENCE := Vector2i(9, 3)
const BOTTOM_ROW := 8
const FIRST := -6
const END := 422
## Desde aquí la hierba se vuelve calle, y dónde está el arco del pueblo.
const STREET := 388
const GATE := 408
const TOWN := "res://assets/sprites/town/"
## [dibujo, columna del centro, altura del tejado, ancho] (medidas del nivel 6).
## La última queda tras el arco, igual que la primera casa del nivel 6.
const TOWN_HOUSES := [["house_5", 384, 58.0, 68.0], ["house_1", 396, 58.0, 84.0], ["house_2", GATE + 7, 90.0, 84.0]]
const TOWN_LAMPS := [390, 402, GATE + 10]
## Arena del jefe: columna del muro, y del robot en píxeles desde el muro.
const ARENA := 344
const ROBOT_X := 292.0
const ARENA_END := 372
## Tramos de suelo: primera columna, última y fila.
const GROUND := [
	[-6, 28, 0], [29, 46, -2], [47, 60, -4], [61, 76, -2], [77, 96, 0],
	[107, 140, 0], [141, 200, -2], [213, 218, -2], [231, 262, -2],
	[263, 300, -9], [305, END, -9],
]
## Molinos: columna del eje, fila del suelo a los lados, radio y fase.
const MILLS := [[102, 0, 58.0, 0.0], [207, -2, 64.0, 0.4], [225, -2, 64.0, 1.2]]
const CHECKPOINTS := [111, 215, 266, 337]
const HAY := [38, 68, 130, 188, 260]
const HOUSE := 168
## Robots que disparan bolas rojas: solo salen en este nivel.
const ROBOTS := [84, 133, 198, 237, 281, 310, 317]
## Robots de una rueda que estiran los brazos: también solo aquí.
const WHEELS := [58, 72, 144, 255, 286, 322]
## Drones con un brazo que baja a atrapar a Sai: también solo aquí.
const DRONES := [32, 80, 194, 242, 274]

var root: Node2D
var mid: TileMapLayer
var deco: TileMapLayer
var street: TileMapLayer
var ground := {}
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.seed = 5151
	root = Node2D.new()
	root.name = "level_05"
	root.set_script(load("res://scripts/level.gd"))
	var grant: Array[String] = ["dash", "high_jump", "charged_attack", "double_jump", "wall_jump"]
	root.set("grant_abilities", grant)
	var bg := CanvasLayer.new()
	bg.name = "Fondo"
	bg.set_script(load("res://scripts/parallax_bg.gd"))
	bg.set("style", "pradera_dorada")
	bg.set("horizon_world_y", -50.0)
	bg.set("town_from", cx(ARENA_END + 1))
	bg.set("town_to", cx(STREET + 10))
	_add(root, bg)
	var tm := Node2D.new()
	tm.name = "TileMap"
	_add(root, tm)
	var ts := _tileset()
	deco = _layer(tm, "deco", ts, 0, false)
	mid = _layer(tm, "mid", ts, 1, true)
	street = _layer(tm, "calle", load(TOWN + "town_tileset.tres"), 1, true)
	for g in GROUND:
		for x in range(g[0], g[1] + 1):
			ground[x] = g[2]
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


## Mismas colisiones que el del bosque, con el dibujo de la pradera dorada.
func _tileset() -> TileSet:
	var ts: TileSet = load("res://assets/sprites/forest/forest_tileset.tres").duplicate(true)
	var src := ts.get_source(ts.get_source_id(0)) as TileSetAtlasSource
	src.texture = load("res://assets/sprites/meadow/meadow_tileset.png")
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
		var row: int = ground[x]
		if x >= STREET:
			_paint_street(x, row)
			continue
		mid.set_cell(Vector2i(x, row), 0, GRASS)
		mid.set_cell(Vector2i(x, row + 1), 0, DIRT)
		for y in range(row + 2, BOTTOM_ROW + 3):
			mid.set_cell(Vector2i(x, y), 0, EARTH[1 if (x * 7 + y * 3) % 5 == 0 else 0])
	# Loma en el fondo del barranco donde se apoya cada molino (no se pisa).
	for m in MILLS:
		var base := int(m[1] + 4)
		for x in range(m[0] - 3, m[0] + 4):
			deco.set_cell(Vector2i(x, base), 0, STONE_TOP)
			for y in range(base + 1, BOTTOM_ROW + 3):
				deco.set_cell(Vector2i(x, y), 0, STONE)
	# Límite derecho.
	for y in range(-22, BOTTOM_ROW + 3):
		mid.set_cell(Vector2i(END + 1, y), 0, EARTH[0])
	# Plantas y cercas; el árbol alto ocupa tres casillas.
	var busy := HAY + CHECKPOINTS + [4, 12, 86, 118, HOUSE, 54, 249, 292, 312]
	var x := FIRST + 1
	while x < END - 1:
		x += rng.randi_range(3, 7)
		var row = ground.get(x)
		if row == null or ground.get(x - 1) != row or ground.get(x + 1) != row:
			continue
		if x >= ARENA - 3 and x <= ARENA_END or x >= TOWN_HOUSES[0][1] - 4:
			continue
		if busy.any(func(b): return absi(b - x) < (6 if b == HOUSE else 3)):
			continue
		if rng.randf() < 0.28:
			for k in 3:
				deco.set_cell(Vector2i(x, row - 3 + k), 0, Vector2i(5, 3 + k))
		elif rng.randf() < 0.2:
			deco.set_cell(Vector2i(x, row - 1), 0, FENCE)
			deco.set_cell(Vector2i(x + 1, row - 1), 0, FENCE)
		else:
			deco.set_cell(Vector2i(x, row - 1), 0, BUSHES[rng.randi() % BUSHES.size()])
	for s in [20, 92, 334]:
		deco.set_cell(Vector2i(s, ground[s] - 1), 0, SIGN)


## Calle de adoquines del pueblo; al principio asoman losas sueltas de tierra.
func _paint_street(x: int, row: int) -> void:
	for y in range(row, BOTTOM_ROW + 3):
		var deep := y - row
		# El borde entre la tierra y la piedra va en diagonal, con dientes.
		if deep >= 2 and x < STREET + deep / 2 + (y * 5) % 3:
			mid.set_cell(Vector2i(x, y), 0, EARTH[1 if (x * 7 + y * 3) % 5 == 0 else 0])
			continue
		var tile := GRASS if deep == 0 else DIRT
		if deep >= 2:
			tile = EARTH[1 if (x * 7 + y * 3) % 5 == 0 else 0]
		street.set_cell(Vector2i(x, y), 0, tile)


## Las primeras casas, ya en llamas, y el arco de entrada.
func _town_gate() -> void:
	var holder := _holder("EntradaDelPueblo")
	for h in TOWN_HOUSES:
		var n := _town(holder, "Casa%d" % h[1], h[0], h[1])
		n.set("top", h[2] + 1.0)
		n.set("width", h[3])
		n.set("frames", 8)  # FRAMES en tools/art/draw_town.py
	for x in TOWN_LAMPS:
		_town(holder, "Farola%d" % x, "lamp", x).set("glow_height", 38.0)
	_town(holder, "Arco", "gate", GATE)


func _town(parent: Node, n: String, tex: String, x: int) -> Node2D:
	var t := Node2D.new()
	t.name = n
	t.set_script(load("res://scripts/props/town_prop.gd"))
	t.set("texture", load(TOWN + tex + ".png"))
	t.position = Vector2(cx(x), gy(x) + 1.0)
	_add(parent, t)
	return t


## Y del suelo en la columna x.
func gy(x: int) -> float:
	return ground[x] * 16.0


func cx(x: float) -> float:
	return x * 16.0 + 8.0


func _place() -> void:
	_town_gate()
	var sai: Node2D = _inst("sai", "sai", root, Vector2(cx(2), gy(2) - 8.0))
	var cam := Camera2D.new()
	cam.name = "Camera2D"
	cam.zoom = Vector2(4, 4)
	cam.limit_left = FIRST * 16
	cam.limit_right = (END + 1) * 16
	cam.limit_top = -26 * 16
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
		_inst("checkpoint", "Checkpoint%d" % (i + 1), root, Vector2(cx(CHECKPOINTS[i]), gy(CHECKPOINTS[i])))
	_arrival()
	var traps := _holder("Pradera")
	for i in MILLS.size():
		var m: Array = MILLS[i]
		var w := Node2D.new()
		w.name = "Molino%d" % (i + 1)
		w.set_script(load("res://scripts/props/windmill.gd"))
		w.set("radius", m[2])
		w.set("phase", m[3])
		w.position = Vector2(m[0] * 16.0, m[1] * 16.0)
		_add(traps, w)
	for i in HAY.size():
		var h := Node2D.new()
		h.name = "Paja%d" % (i + 1)
		h.set_script(load("res://scripts/props/hay_bale.gd"))
		h.position = Vector2(cx(HAY[i]), gy(HAY[i]))
		_add(traps, h)
	_things()
	_enemies()
	_coins()
	var houses := _holder("Casas")
	houses.set_script(load("res://scripts/village_houses.gd"))
	var spots: Array[Vector2] = [Vector2(cx(HOUSE), gy(HOUSE))]
	houses.set("spots", spots)
	houses.set("count", 1)
	var kinds: Array[String] = ["wheel_robot", "skeleton", "skeleton", "wheel_robot"]
	houses.set("enemy_kinds", kinds)
	var exit := Area2D.new()
	exit.name = "FinDelNivel"
	exit.set_script(load("res://scripts/props/level_exit.gd"))
	exit.position = Vector2(cx(GATE), gy(GATE))
	exit.set("size", Vector2(24, 400))
	exit.set("locked", true)
	exit.set("walk_through", true)
	_add(root, exit)
	_arena()
	var env := Node.new()
	env.name = "Ambiente"
	env.set_script(load("res://scripts/environment_controller.gd"))
	env.set("preset", "pradera_dorada")
	_add(root, env)


## El Robot Gigante sale del suelo al final de la pradera.
func _arena() -> void:
	var arena := Node2D.new()
	arena.name = "ArenaRobot"
	arena.set_script(load("res://scripts/boss/boss_arena.gd"))
	arena.position = Vector2(cx(ARENA), gy(ARENA))
	arena.set("boss_path", NodePath("RobotGigante"))
	arena.set("boss_name", "Robot Gigante")
	arena.set("wall_tileset", load("res://assets/sprites/meadow/meadow_tileset.png"))
	arena.set("wall_height", 12)
	arena.set("trigger_x", 56.0)
	arena.set("camera_zoom", 3.0)
	arena.set("gives_fragment", false)
	arena.set("exit_path", NodePath("../FinDelNivel"))
	_add(root, arena)
	var boss := CharacterBody2D.new()
	boss.name = "RobotGigante"
	boss.set_script(load("res://scripts/boss/giant_robot.gd"))
	boss.position = Vector2(ROBOT_X, 0)
	boss.set("arena_left", cx(ARENA) + 8.0)
	boss.set("arena_right", cx(ARENA) + 411.0)
	_add(arena, boss)


## Lucero descansa junto a Sai y el mensajero explica a qué han venido.
func _arrival() -> void:
	var horse := Sprite2D.new()
	horse.name = "Lucero"
	horse.texture = load("res://assets/sprites/ride/horse.png")
	horse.hframes = 12
	horse.position = Vector2(cx(-2), gy(-2) - 20.0)
	horse.z_index = 2
	_add(root, horse)
	for m in [
			["Mensajero", 12, ["¡Gracias por venir, Sai!", "Mi castillo está al otro lado de la pradera.", "¡Salta sobre la paja para rebotar!"]],
			["Mensajero2", 94, ["¡Súbete a las tablas del molino!"]]]:
		var n := Node2D.new()
		n.name = m[0]
		n.set_script(load("res://scripts/props/messenger.gd"))
		n.set("lines", PackedStringArray(m[2]))
		n.position = Vector2(cx(m[1]), gy(m[1]))
		_add(root, n)


func _things() -> void:
	var objs := _holder("Objetos")
	var i := 0
	for o in [["crate", 33, "coin", 0], ["crate", 34, "coins", 0], ["barrel", 72, "", 0], ["crate", 136, "shield", 0],
			["crate", 194, "coins", 0], ["barrel", 195, "", 0], ["crate", 240, "potion", 0], ["crate", 274, "coins", 0]]:
		i += 1
		var node: Node2D = _inst(o[0], "%s_%d" % [o[0], i], objs, Vector2(cx(o[1]), gy(o[1]) - 2.0))
		if o[2] != "":
			node.set("drop", o[2])
	var pots := _holder("Pociones")
	for p in [["potion", 90], ["shield", 145], ["potion", 217], ["shield", 234], ["potion", 298], ["shield", 340]]:
		_inst(p[0], "Pocion%d" % p[1], pots, Vector2(cx(p[1]), gy(p[1]) - 2.0))


func _enemies() -> void:
	var holder := _holder("enemigos")
	var i := 0
	# Ninguno a menos de 23 columnas de la casa: la casa los quitaría.
	for e in [["slime", 24, 0], ["slime", 42, 0],
			["knight", 244, 0], ["knight", 325, 0]] + ROBOTS.map(func(x): return ["robot", x, 0]) + WHEELS.map(func(x): return ["wheel", x, 0]) + DRONES.map(func(x): return ["drone", x, 66]):
		i += 1
		var node: Node2D = _inst(e[0], "%s_%d" % [e[0], i], holder, Vector2(cx(e[1]), gy(e[1]) - e[2]))
		if "start_direction" in node:
			node.set("start_direction", -1)


func _coins() -> void:
	var holder := _holder("coins")
	var pts := []
	for r in [[15, 19], [50, 58], [78, 82], [122, 126], [150, 156], [178, 184], [236, 240], [268, 272], [306, 310], [326, 330]]:
		for x in range(r[0], r[1] + 1, 2):
			pts.append(Vector2(cx(x), gy(x) - 12.0))
	# Columna de monedas sobre cada paja: solo se alcanzan rebotando.
	for x in HAY:
		for k in 4:
			pts.append(Vector2(cx(x), gy(x) - 52.0 - k * 18.0))
	# Rombo alrededor del eje de cada molino, por donde pasan las tablas.
	for m in MILLS:
		for a in [PI, PI * 1.25, PI * 1.5, PI * 1.75]:
			pts.append(Vector2(m[0] * 16.0, m[1] * 16.0 - 66.0) + Vector2.from_angle(a) * m[2])
	for k in 4:
		pts.append(Vector2(301 * 16.0 + 8.0 + k * 16.0, -9 * 16.0 - 24.0 - sin((k + 0.5) / 4.0 * PI) * 20.0))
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
