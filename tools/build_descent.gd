extends Node
## Construye la Bajada a la Fábrica, el tramo entre los niveles 7 y 8:
##   globo (minas, drones de choque, robots en globo y grúas) -> un misil lo
##   revienta (baja en diagonal, hacia la derecha) -> techo de la fábrica -> gancho -> chorros de fuego -> rejillas
##   que se caen -> de pared en pared junto a la caldera -> aire caliente ->
##   chimenea grande.
##   godot --headless --path . res://tools/build_descent.tscn

const LEVEL := "res://scenes/levels/descent.tscn"
const ART := "res://assets/sprites/factory/"
const S := {
	"sai": preload("res://scenes/sai.tscn"),
	"hud": preload("res://scenes/ui/hud.tscn"),
	"kill": preload("res://scenes/kill_zone.tscn"),
	"checkpoint": preload("res://scenes/checkpoint.tscn"),
	"coin": preload("res://scenes/coin.tscn"),
	"potion": preload("res://scenes/health_potion.tscn"),
	"shield": preload("res://scenes/shield_potion.tscn"),
	"sword": preload("res://scenes/enemies/sword_robot.tscn"),
}
const WIDTH := 384.0
## Altura del primer techo.
const ROOF := 3000.0
const BOTTOM := ROOF + 122.0
## Donde el misil revienta el globo, y lo que avanza por píxel que baja.
const POP := ROOF - 110.0
const SLOPE := 0.7

## La bajada. Las x son de la pantalla (0 a WIDTH) cuando Sai está a esa altura:
## sky() las pasa a las del nivel. Minas: x, y, vaivén, lo que tarda.
const MINES := [[96, 330, 0, 4.0], [290, 420, 0, 4.0], [192, 550, 40, 4.5], [110, 1230, 0, 4.0], [130, 1870, 50, 5.0], [260, 1990, -50, 5.0],
	[80, 2700, 0, 4.0], [304, 2770, 0, 4.0]]
## Drones de choque: y, lado por el que entran y pasadas.
const RAMMERS := [[680, 1, 1], [1120, -1, 1], [2100, 1, 1], [2590, -1, 1]]
## Robots en globo: y, lado.
const GUNNERS := [[1270, 1], [2190, -1]]
## Grúas: y, hacia dónde apuntan (1 sale de la izquierda), largo y vaivén.
const CRANES := [[840, 1, 185, 0], [1030, -1, 160, 0], [1560, 1, 130, 40], [1720, -1, 130, 40], [2370, 1, 190, 0], [2550, -1, 165, 0]]
const HINTS := [[30.0, "Izquierda y derecha: mover el globo"], [190.0, "Mantén SALTAR: frenar la caída"], [560.0, "¡Ataca a los que se acerquen!"]]

## Los techos, como en tools/build_level_07.gd: nombre, dibujo, hueco, altura.
const ROW := [
	["inicio", "roof_384", 0, 0],
	["paso", "roof_96", 50, -26],
	["fuegos", "roof_160", 140, -24],
	["rejillas", "roof_128", 190, -40],
	["caldera", "roof_160", 56, -52],
	["torre", "tower_64", 0, -218],
]
const CHECKPOINTS := [["inicio", 300], ["fuegos", 14], ["caldera", 16]]
const CHIMNEY_UP := 128.0

var root: Node2D
var at := {}


func _ready() -> void:
	root = Node2D.new()
	root.name = "descent"
	root.set_script(load("res://scripts/level.gd"))
	var grant: Array[String] = ["dash", "high_jump", "charged_attack", "double_jump", "wall_jump"]
	root.set("grant_abilities", grant)
	var bg := CanvasLayer.new()
	bg.name = "Fondo"
	bg.set_script(load("res://scripts/parallax_bg.gd"))
	bg.set("style", "fabrica")
	bg.set("horizon_world_y", ROOF - 90.0)
	_add(root, bg)
	_buildings()
	_air()
	_parkour()
	_coins()
	var env := Node.new()
	env.name = "Ambiente"
	env.set_script(load("res://scripts/environment_controller.gd"))
	env.set("preset", "fabrica")
	env.set("by_height", true)
	_add(root, env)
	var ps := PackedScene.new()
	ps.pack(root)
	print("guardado: ", ResourceSaver.save(ps, LEVEL))
	for k in at:
		print("  %s: x %d a %d, y %d" % [k, at[k].x, at[k].x + at[k].w, at[k].y])
	root.free()
	get_tree().quit()


## Punto del aire: x en la pantalla cuando Sai está a la altura y.
func sky(x: float, y: float) -> Vector2:
	return Vector2(x + SLOPE * y, y)


## Los techos empiezan donde acaba la bajada.
func roof_x() -> float:
	return roundf(SLOPE * POP)


## Punto sobre un techo: a dx de su borde izquierdo y up por encima.
func on(who: String, dx: float, up := 0.0) -> Vector2:
	return Vector2(at[who].x + dx, at[who].y - up)


func _buildings() -> void:
	var holder := _holder("Edificios")
	var x := roof_x()
	for r in ROW:
		var w := float((r[1] as String).get_slice("_", 1))
		x += r[2]
		at[r[0]] = {"x": x, "y": ROOF + r[3], "w": w}
		var b := StaticBody2D.new()
		b.name = (r[0] as String).to_pascal_case()
		b.set_script(load("res://scripts/props/roof_building.gd"))
		b.set("texture", load(ART + r[1] + ".png"))
		b.set("width", w)
		b.position = Vector2(x, at[r[0]].y)
		_add(holder, b)
		x += w
	var chimney := StaticBody2D.new()
	chimney.name = "Chimenea"
	chimney.set_script(load("res://scripts/descent/big_chimney.gd"))
	# Pegada a la torre; por encima de ella, el borde donde se apoya Sai.
	chimney.position = Vector2(x - 3.0, at.torre.y - CHIMNEY_UP - 10.0)
	_add(root, chimney)
	var right := x + 89.0
	for side in [["LimiteIzquierdo", roof_x() - 4.0], ["LimiteDerecho", right]]:
		var wall := StaticBody2D.new()
		wall.name = side[0]
		wall.collision_mask = 0
		wall.position = Vector2(side[1], ROOF - 200.0)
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
	mist.set("size", Vector2(right - roof_x() + 1100.0, 190))
	mist.set("tone", Color(0.24, 0.13, 0.17))
	mist.position = Vector2(roof_x() - 700.0, ROOF + 14)
	_add(root, mist)
	var sai: Node2D = _inst("sai", "sai", root, Vector2(WIDTH / 2.0, 0))
	var cam := Camera2D.new()
	cam.name = "Camera2D"
	cam.zoom = Vector2(4, 4)
	cam.limit_left = 0
	cam.limit_right = int(right) + 80
	cam.limit_top = -600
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


## La bajada en globo.
func _air() -> void:
	var holder := _holder("Aire")
	for m in MINES:
		var n := _foe(holder, "Mina", "mine", sky(m[0], m[1]))
		n.set("travel", float(m[2]))
		n.set("period", m[3])
	for r in RAMMERS:
		var n := _foe(holder, "Dron", "rammer", sky(WIDTH / 2.0, r[0]))
		n.set("side", r[1])
		n.set("passes", r[2])
	for g in GUNNERS:
		_foe(holder, "RobotGlobo", "gunner", sky(WIDTH / 2.0, g[0])).set("side", g[1])
	for c in CRANES:
		var n := Area2D.new()
		n.name = "Grua%d" % (holder.get_child_count() + 1)
		n.set_script(load("res://scripts/descent/crane.gd"))
		n.position = sky(0.0 if c[1] > 0 else WIDTH, c[0])
		n.set("side", c[1])
		n.set("length", float(c[2]))
		n.set("swing", float(c[3]))
		_add(holder, n)
	_inst("potion", "PocionAire", holder, sky(290, 1860))
	_inst("shield", "EscudoAire", holder, sky(330, 2460))
	var d := Node2D.new()
	d.name = "Bajada"
	d.set_script(load("res://scripts/descent/descent.gd"))
	d.set("width", WIDTH)
	d.set("slope", SLOPE)
	d.set("pop_y", POP)
	d.set("halfway_y", 1770.0)
	var ys: Array[float] = []
	var texts: Array[String] = []
	for h in HINTS:
		ys.append(h[0])
		texts.append(h[1])
	d.set("hint_y", ys)
	d.set("hints", texts)
	_add(root, d)


func _foe(holder: Node, n: String, script: String, pos: Vector2) -> Node2D:
	var f := CharacterBody2D.new()
	f.name = "%s%d" % [n, holder.get_child_count() + 1]
	f.set_script(load("res://scripts/descent/%s.gd" % script))
	f.position = pos
	_add(holder, f)
	return f


func _parkour() -> void:
	var holder := _holder("Pasos")
	# Gancho de grúa del que se cuelga para cruzar el hueco ancho.
	var hook := Node2D.new()
	hook.name = "Gancho"
	hook.set_script(load("res://scripts/descent/hook.gd"))
	hook.position = Vector2(at.paso.x + at.paso.w + 56.0, at.paso.y - 104.0)
	hook.set("length", 74.0)
	_add(holder, hook)
	for f in [[62, 0.0], [110, 1.4]]:
		var v := Area2D.new()
		v.name = "Fuego%d" % (holder.get_child_count() + 1)
		v.set_script(load("res://scripts/castle/flame_vent.gd"))
		v.position = on("fuegos", f[0])
		v.set("offset", f[1])
		v.set("length", 54.0)
		_add(holder, v)
	for g in [[52, -34], [130, -44]]:
		var c := StaticBody2D.new()
		c.name = "Rejilla%d" % (holder.get_child_count() + 1)
		c.set_script(load("res://scripts/castle/crumble_platform.gd"))
		c.set("texture", load(ART + "grate.png"))
		c.set("debris_color", Color("62688a"))
		c.position = Vector2(at.fuegos.x + at.fuegos.w + g[0], ROOF + g[1])
		_add(holder, c)
	# Entre la caldera y la torre se sube de pared en pared; por debajo se pasa.
	var boiler := _prop(holder, "Caldera", "boiler", on("caldera", 160 - 46 - 28))
	var body := StaticBody2D.new()
	body.name = "Deposito"
	body.collision_mask = 0
	body.position = Vector2(0, -101)
	_add(boiler, body)
	var cs := CollisionShape2D.new()
	cs.name = "CollisionShape2D"
	var r := RectangleShape2D.new()
	r.size = Vector2(56, 108)
	cs.shape = r
	_add(body, cs)
	var up := Node2D.new()
	up.name = "Respiradero"
	up.set_script(load("res://scripts/props/updraft.gd"))
	up.position = on("torre", 40)
	up.set("height", 170.0)
	_add(holder, up)
	var deco := _holder("Adornos")
	for p in [["skylight", "inicio", 80], ["stack", "inicio", 176], ["sign", "inicio", 350], ["stack", "paso", 76], ["stack", "rejillas", 18], ["sign", "caldera", 38]]:
		_prop(deco, "%s%d" % [(p[0] as String).capitalize(), deco.get_child_count() + 1], p[0], on(p[1], p[2]))
	move_back(deco)
	var foes := _holder("enemigos")
	var bot: Node2D = _inst("sword", "Espadachin", foes, on("rejillas", 90))
	bot.set("start_direction", -1)
	_inst("potion", "PocionTorre", _holder("Pociones"), on("torre", 12, 2))


## Los adornos van detrás de Sai y de los enemigos.
func move_back(n: Node) -> void:
	root.move_child(n, root.get_node("Edificios").get_index() + 1)


func _prop(parent: Node, n: String, tex: String, pos: Vector2) -> Node2D:
	var t := Node2D.new()
	t.name = n
	t.set_script(load("res://scripts/props/town_prop.gd"))
	t.set("texture", load(ART + tex + ".png"))
	t.position = pos + Vector2(0, 1)
	_add(parent, t)
	return t


func _coins() -> void:
	var holder := _holder("coins")
	var pts := []
	# En el aire marcan el camino bueno entre minas y grúas.
	for w in [[192, 150, 250, 230], [192, 340, 110, 460], [250, 780, 300, 850], [84, 960, 84, 1030], [310, 1510, 290, 1570], [84, 1670, 84, 1730],
			[330, 2320, 330, 2390], [60, 2500, 60, 2560], [192, 2690, 192, 2790]]:
		for k in 4:
			pts.append(sky(w[0], w[1]).lerp(sky(w[2], w[3]), k / 3.0))
	for r in [["inicio", 220, 3], ["paso", 24, 3], ["fuegos", 86, 1], ["rejillas", 50, 3], ["torre", 12, 1]]:
		for k in r[2]:
			pts.append(on(r[0], r[1] + k * 20.0, 12))
	for k in 4:
		pts.append(on("caldera", 137, 52.0 + k * 28.0))
	for k in 4:
		pts.append(on("torre", 40, 50.0 + k * 26.0))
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
