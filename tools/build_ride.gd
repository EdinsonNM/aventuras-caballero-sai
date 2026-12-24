extends Node
## Construye "Camino al Castillo", el tramo a caballo entre el nivel 3 y el 4:
##   salida de las cuevas (Lucero espera) -> bosque al atardecer con
##   obstáculos -> anochecer con murciélagos y barrancos -> tormenta con
##   gárgolas -> puertas del castillo.
##   godot --headless --path . res://tools/build_ride.tscn

const LEVEL := "res://scenes/levels/ride.tscn"
const S := {
	"sai": preload("res://scenes/sai.tscn"),
	"hud": preload("res://scenes/ui/hud.tscn"),
	"kill": preload("res://scenes/kill_zone.tscn"),
	"checkpoint": preload("res://scenes/checkpoint.tscn"),
	"coin": preload("res://scenes/coin.tscn"),
	"potion": preload("res://scenes/health_potion.tscn"),
	"shield": preload("res://scenes/shield_potion.tscn"),
	"bat": preload("res://scenes/enemies/ride_bat.tscn"),
	"gargoyle": preload("res://scenes/enemies/ride_gargoyle.tscn"),
}
const FLOOR := Vector2i(0, 0)
const SOIL := Vector2i(0, 1)
const FILL := Vector2i(12, 0)
const STONE_TOP := Vector2i(8, 0)
const STONE := Vector2i(8, 1)
const BRICK := [Vector2i(12, 0), Vector2i(13, 0)]
const BUSHES := [Vector2i(1, 4), Vector2i(1, 5), Vector2i(1, 6), Vector2i(6, 7), Vector2i(7, 8), Vector2i(8, 8)]
const BOTTOM_ROW := 12
const FIRST := -8
const LAST := 530
## Donde empieza el empedrado del castillo, y la puerta.
const CASTLE := 482
const GATE := 503
const HORSE := 11
const GOAL := 488
## Barrancos: primera y última columna sin suelo.
const GAPS := [[240, 243], [350, 353], [408, 411]]
const CHECKPOINTS := [132, 304]
const OBSTACLES := [
	[42, "tronco"], [60, "roca"], [76, "tronco"], [92, "valla"], [108, "espinas"], [122, "roca"],
	[210, "tronco"], [270, "roca"],
	[336, "valla"], [384, "espinas"], [440, "roca"], [474, "tronco"],
]
## Voladores: [columna, tipo, altura sobre el suelo].
const FLYERS := [
	[160, "bat", 24], [178, "bat", 30], [196, "bat", 22], [226, "bat", 28], [258, "bat", 24], [286, "bat", 22], [292, "bat", 34],
	[318, "gargoyle", 90], [366, "gargoyle", 90], [396, "bat", 26], [424, "gargoyle", 90], [454, "bat", 24], [460, "bat", 32],
]
const HINTS := [[20, "¡ESPACIO para saltar los obstáculos!"], [136, "¡Enemigos voladores! Ataca con J"], [306, "¡Cuidado con las gárgolas!"]]

var root: Node2D
var road: TileMapLayer
var rock: TileMapLayer
var castle: TileMapLayer
var gate: TileMapLayer
var deco: TileMapLayer
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.seed = 3535
	root = Node2D.new()
	root.name = "ride"
	root.set_script(load("res://scripts/level.gd"))
	var grant: Array[String] = ["dash", "high_jump", "charged_attack", "double_jump", "wall_jump"]
	root.set("grant_abilities", grant)
	var bg := CanvasLayer.new()
	bg.name = "Fondo"
	bg.set_script(load("res://scripts/parallax_bg.gd"))
	bg.set("style", "camino")
	bg.set("horizon_world_y", -20.0)
	_add(root, bg)
	var tm := Node2D.new()
	tm.name = "TileMap"
	_add(root, tm)
	var forest: TileSet = load("res://assets/sprites/forest/forest_tileset.tres")
	var stone: TileSet = load("res://assets/sprites/castle/castle_tileset.tres")
	gate = _layer(tm, "puerta", stone, -1, false)
	gate.modulate = Color(0.6, 0.57, 0.7)
	deco = _layer(tm, "deco", forest, 0, false)
	road = _layer(tm, "camino", forest, 1, true)
	rock = _layer(tm, "cueva", load("res://assets/sprites/cave/cave_tileset.tres"), 1, true)
	castle = _layer(tm, "castillo", stone, 1, true)
	_paint()
	_place()
	var ps := PackedScene.new()
	ps.pack(root)
	print("guardado: ", ResourceSaver.save(ps, LEVEL))
	root.free()
	get_tree().quit()


func _layer(parent: Node, n: String, ts: TileSet, z: int, solid: bool) -> TileMapLayer:
	var l := TileMapLayer.new()
	l.name = n
	l.tile_set = ts
	l.z_index = z
	l.collision_enabled = solid
	_add(parent, l)
	return l


func _is_gap(x: int) -> bool:
	return GAPS.any(func(g): return x >= g[0] and x <= g[1])


func _paint() -> void:
	for x in range(FIRST, LAST + 1):
		if _is_gap(x):
			continue
		var on_castle := x >= CASTLE
		var layer := castle if on_castle else road
		layer.set_cell(Vector2i(x, 0), 0, STONE_TOP if on_castle else FLOOR)
		layer.set_cell(Vector2i(x, 1), 0, STONE if on_castle else SOIL)
		for y in range(2, BOTTOM_ROW + 1):
			var fill: Vector2i = BRICK[1 if (x * 7 + y * 3) % 6 == 0 else 0] if on_castle else FILL
			layer.set_cell(Vector2i(x, y), 0, fill)
	# Boca de la cueva por la que sale Sai.
	for x in range(FIRST - 12, 5):
		var roof := -4 - (1 if x > 1 else 0) - (1 if x > 3 else 0)
		var top := -26 + maxi(0, x + 4) * 2
		for y in range(top, roof + 1):
			rock.set_cell(Vector2i(x, y), 0, STONE if y == roof or y == top else FILL)
		if x < 0:
			for y in range(roof, BOTTOM_ROW + 1):
				rock.set_cell(Vector2i(x, y), 0, FILL if x < -1 else STONE)
	# Puerta del castillo: dos torres con almenas y un arco, detrás de Sai.
	for tower in [GATE - 7, GATE + 4]:
		for x in range(tower, tower + 4):
			for y in range(-11, 0):
				gate.set_cell(Vector2i(x, y), 0, BRICK[1 if (x * 3 + y * 5) % 7 == 0 else 0])
			if (x - tower) % 3 == 0:
				gate.set_cell(Vector2i(x, -12), 0, BRICK[0])
	for x in range(GATE - 3, GATE + 4):
		for y in range(-8, -5 if absi(x - GATE) < 3 else -4):
			gate.set_cell(Vector2i(x, y), 0, BRICK[0])
		if x % 2 == 0:
			gate.set_cell(Vector2i(x, -9), 0, BRICK[0])
	for y in range(-20, BOTTOM_ROW + 1):
		castle.set_cell(Vector2i(LAST + 1, y), 0, BRICK[0])
	# Arbustos y árboles del bosque a los lados del camino.
	var x := 8
	while x < CASTLE - 3:
		x += rng.randi_range(4, 11)
		if _is_gap(x) or x >= CASTLE - 2:
			continue
		if OBSTACLES.any(func(o): return absi(o[0] - x) < 3) or absi(x - HORSE) < 3:
			continue
		if rng.randf() < 0.3:
			for k in 3:
				deco.set_cell(Vector2i(x, -3 + k), 0, Vector2i(0, 3 + k))
		else:
			deco.set_cell(Vector2i(x, -1), 0, BUSHES[rng.randi() % BUSHES.size()])


func gy() -> float:
	return 2.0


func cx(x: float) -> float:
	return x * 16.0 + 8.0


func _place() -> void:
	var sai: Node2D = _inst("sai", "sai", root, Vector2(cx(2), gy() - 8))
	var cam := Camera2D.new()
	cam.name = "Camera2D"
	cam.zoom = Vector2(4, 4)
	cam.limit_left = -3 * 16
	cam.limit_right = LAST * 16
	cam.limit_top = -24 * 16
	cam.limit_bottom = (BOTTOM_ROW - 2) * 16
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
		_inst("checkpoint", "Checkpoint%d" % (i + 1), root, Vector2(cx(CHECKPOINTS[i]), gy()))
	var horse := Area2D.new()
	horse.name = "Lucero"
	horse.set_script(load("res://scripts/ride/horse.gd"))
	horse.position = Vector2(cx(HORSE), gy())
	horse.set("goal_x", cx(GOAL))
	_add(root, horse)
	var obs := _holder("Obstaculos")
	for i in OBSTACLES.size():
		var o := Area2D.new()
		o.name = "Obstaculo%d" % (i + 1)
		o.set_script(load("res://scripts/ride/obstacle.gd"))
		o.set("kind", OBSTACLES[i][1])
		o.position = Vector2(cx(OBSTACLES[i][0]), gy())
		_add(obs, o)
	var foes := _holder("enemigos")
	for i in FLYERS.size():
		var f: Array = FLYERS[i]
		_inst(f[1], "%s_%d" % [f[1], i + 1], foes, Vector2(cx(f[0]), gy() - f[2]))
	var hints := _holder("Consejos")
	for i in HINTS.size():
		var h := Node2D.new()
		h.name = "Consejo%d" % (i + 1)
		h.set_script(load("res://scripts/ride/ride_hint.gd"))
		h.set("text", HINTS[i][1])
		h.position = Vector2(cx(HINTS[i][0]), 0)
		_add(hints, h)
	var pots := _holder("Pociones")
	for p in [[146, "potion"], [204, "shield"], [310, "potion"], [376, "shield"], [432, "potion"]]:
		_inst(p[1], "Pocion%d" % p[0], pots, Vector2(cx(p[0]), gy() - 4))
	_coins()
	var lights := _holder("Luces")
	for x in [GATE - 5.5, GATE + 5.5]:
		var t := Node2D.new()
		t.name = "Antorcha%d" % int(x)
		t.set_script(load("res://scripts/props/torch.gd"))
		t.position = Vector2(cx(x), gy() - 30.0)
		_add(lights, t)
	var env := Node.new()
	env.name = "Ambiente"
	env.set_script(load("res://scripts/environment_controller.gd"))
	env.set("preset", "camino")
	_add(root, env)


## Arcos que marcan el salto sobre obstáculos y barrancos, y filas en el suelo.
func _coins() -> void:
	var holder := _holder("coins")
	var pts := []
	for o in OBSTACLES:
		_arc(pts, cx(o[0]))
	for g in GAPS:
		_arc(pts, (g[0] + g[1] + 1) * 8.0)
	for r in [[26, 32], [84, 86], [148, 152], [216, 220], [326, 330], [464, 467]]:
		for x in range(r[0], r[1] + 1):
			pts.append(Vector2(cx(x), gy() - 14.0))
	for i in pts.size():
		_inst("coin", "Coin%d" % (i + 1), holder, pts[i])


func _arc(pts: Array, x: float) -> void:
	for k in 5:
		var t := (k - 2) / 2.0
		pts.append(Vector2(x + t * 40.0, gy() - 58.0 + t * t * 26.0))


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
