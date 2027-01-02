extends Node
## Construye el nivel 7, Techos de la Tormenta: todo pasa sobre los techos.
##   escalera del nivel 6 -> primeros saltos -> viento a favor -> viento en
##   contra -> comerciante -> tablones -> respiradero y tirolina -> rayos ->
##   torre (salto de pared) -> ráfagas largas -> segunda tirolina -> tablones
##   con viento -> azotea del Dragón Mecánico -> el globo, al amanecer.
##   godot --headless --path . res://tools/build_level_07.tscn

const LEVEL := "res://scenes/levels/level_07.tscn"
const ROOFS := "res://assets/sprites/roofs/"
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
	"zombie": preload("res://scenes/enemies/zombie.tscn"),
	"sword": preload("res://scenes/enemies/sword_robot.tscn"),
	"boxer": preload("res://scenes/enemies/boxer_robot.tscn"),
	"knight": preload("res://scenes/enemies/dark_knight.tscn"),
	"drone": preload("res://scenes/enemies/drone.tscn"),
}
## Un edificio por línea, de izquierda a derecha: nombre para el resto del
## script, dibujo, hueco desde el anterior y altura del techo (negativa =
## arriba). El número del dibujo es el ancho que se pisa. "house_100" es la
## casa roja en llamas a cuyo tejado se sube al final del nivel 6.
const ROW := [
	["inicio", "house_100", 28, 0],
	["salto_1", "roof_96", 44, -20],
	["salto_2", "roof_176", 52, -10],
	["veleta", "terrace_96", 56, -44],
	["favor_1", "roof_128", 92, -30],
	["favor_2", "roof_96", 100, -20],
	["contra_0", "terrace_160", 84, -40],
	["contra_1", "roof_64", 54, -62],
	["contra_2", "roof_64", 54, -82],
	["tienda", "terrace_160", 54, -70],
	["respiradero", "roof_176", 236, -80],
	["torre_1", "tower_64", 26, -214],
	["llegada_1", "roof_224", 300, -70],
	["rayos_1", "terrace_160", 50, -60],
	["rayos_2", "roof_176", 52, -72],
	["callejon", "terrace_160", 58, -50],
	["torre_2", "tower_64", 0, -216],
	["alto_1", "roof_96", 56, -232],
	["rafaga_1", "roof_128", 118, -204],
	["rafaga_2", "roof_96", 118, -190],
	["tirolina", "terrace_160", 58, -186],
	["llegada_2", "roof_224", 380, -60],
	["tablas", "roof_176", 182, -72],
	["ultimo", "terrace_96", 54, -52],
	["arena", "terrace_400", 48, -40],
	["puerta", "terrace_160", 0, -40],
]
const TOP := -470.0
const BOTTOM := 122.0
## Hasta dónde se baja por la escalera del principio.
const LEFT := -40.0
const CHECKPOINTS := [["veleta", 20], ["contra_0", 20], ["respiradero", 18], ["llegada_1", 40], ["callejon", 16], ["alto_1", 30], ["llegada_2", 40], ["ultimo", 28]]

var root: Node2D
## Por nombre: x izquierda, altura y ancho.
var at := {}


func _ready() -> void:
	root = Node2D.new()
	root.name = "level_07"
	root.set_script(load("res://scripts/level.gd"))
	var grant: Array[String] = ["dash", "high_jump", "charged_attack", "double_jump", "wall_jump"]
	root.set("grant_abilities", grant)
	var bg := CanvasLayer.new()
	bg.name = "Fondo"
	bg.set_script(load("res://scripts/parallax_bg.gd"))
	bg.set("style", "techos")
	bg.set("horizon_world_y", -90.0)
	_add(root, bg)
	_buildings()
	_ways()
	_weather()
	_things()
	_enemies()
	_coins()
	_arena()
	preload("res://tools/merchants.gd").build(root, LEVEL)
	preload("res://tools/shield_guards.gd").build(root, LEVEL)
	var ps := PackedScene.new()
	ps.pack(root)
	print("guardado: ", ResourceSaver.save(ps, LEVEL))
	for k in at:
		print("  %s: x %d a %d, y %d" % [k, at[k].x, at[k].x + at[k].w, at[k].y])
	root.free()
	get_tree().quit()


## Punto sobre un edificio: a dx de su borde izquierdo y up por encima.
func on(who: String, dx: float, up := 0.0) -> Vector2:
	return Vector2(at[who].x + dx, at[who].y - up)


func _end(who: String) -> float:
	return at[who].x + at[who].w


func _buildings() -> void:
	var holder := _holder("Edificios")
	var x := 0.0
	for r in ROW:
		var w := float((r[1] as String).get_slice("_", 1))
		x += r[2]
		at[r[0]] = {"x": x, "y": float(r[3]), "w": w}
		var b := StaticBody2D.new()
		b.name = (r[0] as String).to_pascal_case()
		b.set_script(load("res://scripts/props/roof_building.gd"))
		if r[1] == "house_100":
			_first_house(Vector2(x + w / 2.0, r[3] + 90.0))
		else:
			b.set("texture", load(ROOFS + r[1] + ".png"))
		b.set("width", w)
		b.position = Vector2(x, r[3])
		_add(holder, b)
		x += w
	# Lo alto de la escalera por la que se llega desde el nivel 6.
	var stairs := StaticBody2D.new()
	stairs.name = "Escaleras"
	stairs.set_script(load("res://scripts/props/stairs.gd"))
	# Respecto a la casa, donde están en el nivel 6.
	stairs.position = on("inicio", 4 - 135, -90)
	_add(root, stairs)
	for side in [["LimiteIzquierdo", LEFT], ["LimiteDerecho", x - 4.0]]:
		var wall := StaticBody2D.new()
		wall.name = side[0]
		wall.collision_mask = 0
		wall.position = Vector2(side[1], 0)
		_add(root, wall)
		var cs := CollisionShape2D.new()
		cs.name = "CollisionShape2D"
		var r := RectangleShape2D.new()
		r.size = Vector2(8, 1400)
		cs.shape = r
		_add(wall, cs)
	var mist := Polygon2D.new()
	mist.name = "Niebla"
	mist.set_script(load("res://scripts/props/mist.gd"))
	mist.set("size", Vector2(x + 700.0, 190))
	mist.position = Vector2(LEFT - 300.0, 14)
	_add(root, mist)
	var sai: Node2D = _inst("sai", "sai", root, on("inicio", 2, 8))
	var cam := Camera2D.new()
	cam.name = "Camera2D"
	cam.zoom = Vector2(4, 4)
	cam.limit_left = int(LEFT)
	cam.limit_right = int(x)
	cam.limit_top = int(TOP)
	cam.limit_bottom = int(BOTTOM)
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 6.0
	sai.add_child(cam)
	cam.owner = root
	var kill: Area2D = _inst("kill", "killZone", root, Vector2.ZERO)
	var ks := CollisionShape2D.new()
	ks.name = "CollisionShape2D"
	ks.shape = WorldBoundaryShape2D.new()
	ks.position = Vector2(0, BOTTOM + 20.0)
	kill.add_child(ks)
	ks.owner = root
	_inst("hud", "HUD", root, Vector2.ZERO)
	for i in CHECKPOINTS.size():
		_inst("checkpoint", "Checkpoint%d" % (i + 1), root, on(CHECKPOINTS[i][0], CHECKPOINTS[i][1]))


## La misma casa del final del nivel 6 (la 4 de tools/build_level_06.gd).
func _first_house(feet: Vector2) -> void:
	var parent := _holder("CasaDelNivel6")
	var t := Node2D.new()
	t.name = "CasaRoja"
	t.set_script(load("res://scripts/props/town_prop.gd"))
	t.set("texture", load("res://assets/sprites/town/house_4.png"))
	t.set("frames", 8)
	t.position = feet + Vector2(0, 1)
	_add(parent, t)
	# El trozo de calle donde se apoyan la casa y la escalera: se ve al caer.
	var street := TileMapLayer.new()
	street.name = "Calle"
	street.tile_set = load("res://assets/sprites/town/town_tileset.tres")
	street.collision_enabled = false
	street.position = Vector2(0, feet.y)
	for cell in range(floori(LEFT / 16.0), 8):
		for row in 3:
			street.set_cell(Vector2i(cell, row), 0, [Vector2i(4, 0), Vector2i(4, 1), Vector2i(12, 0)][row])
	_add(parent, street)


## Formas de pasar de un techo a otro que no son saltar.
func _ways() -> void:
	var holder := _holder("Pasos")
	# Tablones: tiemblan al pisarlos y caen.
	for p in [["tienda", 42, -72], ["tienda", 118, -84], ["tienda", 194, -76], ["llegada_2", 52, -66], ["llegada_2", 130, -76]]:
		var c := StaticBody2D.new()
		c.name = "Tablones%d" % (holder.get_child_count() + 1)
		c.set_script(load("res://scripts/castle/crumble_platform.gd"))
		c.set("texture", load(ROOFS + "planks.png"))
		c.set("debris_color", Color("84503a"))
		c.position = Vector2(_end(p[0]) + p[1], p[2])
		_add(holder, c)
	var up := Node2D.new()
	up.name = "Respiradero"
	up.set_script(load("res://scripts/props/updraft.gd"))
	up.position = on("respiradero", 150)
	up.set("height", 176.0)
	_add(holder, up)
	for z in [["torre_1", 44, "llegada_1", 26], ["tirolina", 138, "llegada_2", 30]]:
		var n := Node2D.new()
		n.name = "Tirolina%d" % (holder.get_child_count() + 1)
		n.set_script(load("res://scripts/props/zipline.gd"))
		n.position = on(z[0], z[1], 32)
		n.set("end", on(z[2], z[3], 32) - n.position)
		_add(holder, n)
	# Torre de agua: entre ella y la torre de piedra se sube saltando de pared
	# en pared. Bajo las patas se pasa caminando.
	var x := _end("callejon") - 46.0 - 56.0
	var tank := _roof_prop(holder, "TorreDeAgua", "water_tower", Vector2(x + 28.0, at.callejon.y), 0.0)
	var body := StaticBody2D.new()
	body.name = "Deposito"
	body.collision_mask = 0
	body.position = Vector2(0, -101)
	_add(tank, body)
	var cs := CollisionShape2D.new()
	cs.name = "CollisionShape2D"
	var r := RectangleShape2D.new()
	r.size = Vector2(56, 108)
	cs.shape = r
	_add(body, cs)


func _weather() -> void:
	var holder := _holder("Viento")
	# De dónde a dónde, fuerza, y en qué edificio está la veleta que avisa.
	for w in [["veleta", 10, "contra_0", 40, 78.0, 0.0, "veleta", 76], ["contra_0", 90, "tienda", 30, -62.0, 0.0, "contra_0", 78],
			["alto_1", 50, "tirolina", 30, 84.0, 0.0, "alto_1", 78], ["llegada_2", 190, "tablas", 40, 58.0, 0.8, "llegada_2", 204]]:
		var z := Node2D.new()
		z.name = "Viento%d" % (holder.get_child_count() + 1)
		z.set_script(load("res://scripts/props/wind_zone.gd"))
		var top: float = minf(at[w[0]].y, at[w[2]].y) - 190.0
		var from: float = at[w[0]].x + w[1]
		z.position = Vector2(from, top)
		z.set("size", Vector2(at[w[2]].x + w[3] - from, 330))
		z.set("force", w[4])
		z.set("offset", w[5])
		z.set("vane_at", on(w[6], w[7]) - z.position)
		_add(holder, z)
	var bolts := _holder("Rayos")
	for b in [["rayos_1", 52, 0.0], ["rayos_1", 112, 1.6], ["rayos_2", 34, 0.8], ["rayos_2", 88, 2.4], ["rayos_2", 142, 0.8],
			["rafaga_1", 66, 1.2], ["tablas", 60, 0.0], ["tablas", 122, 1.8]]:
		var s := Area2D.new()
		s.name = "Rayo%d" % (bolts.get_child_count() + 1)
		s.set_script(load("res://scripts/castle/lightning_strike.gd"))
		s.set("offset", b[2])
		s.position = on(b[0], b[1])
		_add(bolts, s)


func _roof_prop(parent: Node, n: String, tex: String, pos: Vector2, top: float, width := 0.0) -> Node2D:
	var t := Node2D.new()
	t.name = n
	t.set_script(load("res://scripts/props/town_prop.gd"))
	t.set("texture", load(ROOFS + tex + ".png"))
	t.set("top", top)
	t.set("width", width)
	t.position = pos + Vector2(0, 1)
	_add(parent, t)
	return t


func _things() -> void:
	var man := Node2D.new()
	man.name = "Mensajero"
	man.set_script(load("res://scripts/props/messenger.gd"))
	man.set("lines", PackedStringArray(["¡Por aquí, Sai! ¡Sigue por los techos!", "El viento avisa antes de soplar.", "Salta con la ráfaga para llegar más lejos.", "¡Y cuidado: algo enorme vuela en la tormenta!"]))
	man.position = on("inicio", 86)
	_add(root, man)
	var deco := _holder("Adornos")
	for c in [["salto_1", 74], ["salto_2", 150], ["favor_1", 104], ["favor_2", 16], ["contra_2", 46], ["llegada_1", 196], ["alto_1", 14], ["rafaga_2", 76], ["llegada_2", 176], ["tablas", 154]]:
		_roof_prop(deco, "Chimenea%d" % (deco.get_child_count() + 1), "chimney", on(c[0], c[1]), 0.0)
	for r in [["rayos_1", 80], ["rayos_2", 64], ["rayos_2", 116], ["rafaga_1", 100], ["tablas", 90], ["torre_1", 14], ["torre_2", 50]]:
		_roof_prop(deco, "Pararrayos%d" % (deco.get_child_count() + 1), "rod", on(r[0], r[1]), 0.0)
	for t in [["contra_0", 122], ["tirolina", 52]]:
		_roof_prop(deco, "Deposito%d" % (deco.get_child_count() + 1), "tank", on(t[0], t[1]), 47.0, 56.0)
	var objs := _holder("Objetos")
	for o in [["crate", "salto_2", 70, "coins"], ["barrel", "favor_1", 60, ""], ["crate", "tienda", 24, "coins"], ["crate", "llegada_1", 150, "shield"],
			["crate", "tirolina", 100, "coins"], ["barrel", "llegada_2", 110, ""], ["crate", "ultimo", 72, "potion"]]:
		var node: Node2D = _inst(o[0], "%s_%d" % [o[0], objs.get_child_count() + 1], objs, on(o[1], o[2], 2))
		if o[3] != "":
			node.set("drop", o[3])
	var pots := _holder("Pociones")
	for p in [["shield", "contra_0", 122, 49], ["potion", "torre_1", 26, 2], ["potion", "callejon", 40, 2], ["shield", "tirolina", 52, 49], ["shield", "ultimo", 50, 2]]:
		_inst(p[0], "Pocion%d" % (pots.get_child_count() + 1), pots, on(p[1], p[2], p[3]))
	# Premio escondido: encima del depósito de la torre de agua.
	_inst("shield", "PocionTorre", pots, Vector2(_end("callejon") - 74.0, at.callejon.y - 157.0))


func _enemies() -> void:
	var holder := _holder("enemigos")
	for e in [["sword", "salto_2", 120, 0], ["zombie", "favor_1", 90, 0], ["boxer", "contra_0", 130, 0], ["drone", "respiradero", 60, 66], ["sword", "respiradero", 100, 0],
			["knight", "llegada_1", 180, 0], ["drone", "rayos_1", 100, 66], ["boxer", "rayos_2", 120, 0], ["sword", "rafaga_1", 90, 0],
			["drone", "tirolina", 60, 70], ["boxer", "tirolina", 100, 0], ["sword", "llegada_2", 170, 0], ["drone", "llegada_2", 140, 66], ["knight", "tablas", 130, 0]]:
		var node: Node2D = _inst(e[0], "%s_%d" % [e[0], holder.get_child_count() + 1], holder, on(e[1], e[2], e[3]))
		if "start_direction" in node:
			node.set("start_direction", -1)


func _coins() -> void:
	var holder := _holder("coins")
	var pts := []
	for r in [["salto_1", 24, 3], ["salto_2", 30, 2], ["favor_1", 30, 4], ["favor_2", 40, 3], ["contra_1", 20, 2], ["contra_2", 14, 2],
			["respiradero", 40, 4], ["torre_1", 20, 2], ["llegada_1", 70, 4], ["rayos_1", 40, 5], ["rayos_2", 40, 5], ["torre_2", 14, 3],
			["rafaga_1", 24, 4], ["rafaga_2", 24, 3], ["llegada_2", 70, 5], ["tablas", 30, 6]]:
		for k in r[2]:
			pts.append(on(r[0], r[1] + k * 20.0, 12))
	# Arcos sobre los huecos con viento a favor: enseñan a saltar con la ráfaga.
	for g in ["veleta", "favor_1", "alto_1", "rafaga_1"]:
		for k in 3:
			pts.append(on(g, at[g].w + 22.0 + k * 26.0, 54.0 + (8.0 if k == 1 else 0.0)))
	# Subiendo con el aire caliente, y entre las dos paredes.
	for k in 4:
		pts.append(on("respiradero", 150, 60.0 + k * 28.0))
	for k in 4:
		pts.append(Vector2(_end("callejon") - 22.0, at.callejon.y - 52.0 - k * 28.0))
	# A lo largo de las tirolinas, donde cuelga Sai.
	for z in [["torre_1", 44, "llegada_1", 26], ["tirolina", 138, "llegada_2", 30]]:
		var a := on(z[0], z[1], 32)
		var b := on(z[2], z[3], 32)
		for k in 6:
			pts.append(a.lerp(b, 0.2 + k * 0.12) + Vector2(0, 20))
	for i in pts.size():
		_inst("coin", "Coin%d" % (i + 1), holder, pts[i])


## La azotea del Dragón Mecánico: dos depósitos y una pérgola para subirse.
func _arena() -> void:
	var arena := Node2D.new()
	arena.name = "ArenaDragon"
	arena.set_script(load("res://scripts/boss/boss_arena.gd"))
	arena.position = on("arena", 8)
	arena.set("boss_path", NodePath("Dragon"))
	arena.set("boss_name", "Dragón Mecánico")
	arena.set("wall_tileset", load("res://assets/sprites/town/town_tileset.png"))
	arena.set("wall_height", 14)
	arena.set("trigger_x", 56.0)
	arena.set("camera_zoom", 3.0)
	arena.set("gives_fragment", false)
	arena.set("exit_path", NodePath("../FinDelNivel"))
	_add(root, arena)
	_roof_prop(arena, "DepositoIzquierdo", "tank", Vector2(82, 0), 47.0, 56.0)
	_roof_prop(arena, "DepositoDerecho", "tank", Vector2(302, 0), 47.0, 56.0)
	_roof_prop(arena, "Pergola", "pergola", Vector2(192, 0), 101.0, 84.0)
	var boss := CharacterBody2D.new()
	boss.name = "Dragon"
	boss.set_script(load("res://scripts/boss/dragon.gd"))
	_add(arena, boss)
	# El globo que se lleva a Sai hacia la fábrica (descent.tscn).
	var balloon := Node2D.new()
	balloon.name = "Globo"
	balloon.set_script(load("res://scripts/descent/balloon.gd"))
	balloon.position = on("puerta", 108, 22)
	_add(root, balloon)
	var exit := Area2D.new()
	exit.name = "FinDelNivel"
	exit.set_script(load("res://scripts/descent/balloon_exit.gd"))
	exit.set("balloon_path", NodePath("../Globo"))
	exit.position = on("puerta", 108)
	exit.set("size", Vector2(16, 300))
	exit.set("locked", true)
	_add(root, exit)
	var env := Node.new()
	env.name = "Ambiente"
	env.set_script(load("res://scripts/environment_controller.gd"))
	env.set("preset", "techos")
	_add(root, env)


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
