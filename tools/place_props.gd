extends Node
## Coloca cajas, bloques de piedra agrietada, barriles explosivos y un
## escondite secreto en level_01 (nodo "Objetos").
##   godot --headless --path . res://tools/place_props.tscn

const LEVEL := "res://scenes/levels/level_01.tscn"
const CRATE := preload("res://scenes/props/crate.tscn")
const STONE := preload("res://scenes/props/stone_block.tscn")
const BARREL := preload("res://scenes/props/barrel.tscn")
const COIN := preload("res://scenes/coin.tscn")
const POTION := preload("res://scenes/health_potion.tscn")
const X_END := 14016.0
## Cajas a lo largo del recorrido: fracción del nivel y lo que sueltan.
const CRATES := [
	[0.06, "coins"], [0.13, ""], [0.2, "coin"], [0.29, "coins"], [0.37, ""],
	[0.46, "potion"], [0.55, "coins"], [0.66, "coin"], [0.76, "coins"], [0.9, ""],
]
## Muros de piedra agrietada (2 bloques de alto): fracción y lo que suelta el de abajo.
const STONES := [[0.33, "coin"], [0.6, "coins"], [0.84, "coins"]]
## Enemigos junto a los que se pone un barril.
const BARREL_NEAR := ["zombie", "zombie_female", "skeleton"]
const MAX_BARRELS := 6

var space: PhysicsDirectSpaceState2D
var used: Array = []  # x ya ocupadas por objetos
var enemy_x: Array = []
var placed: Array = []  # [escena, posición, props]


func _ready() -> void:
	var live: Node2D = load(LEVEL).instantiate()
	var old_live := live.get_node_or_null("Objetos")
	if old_live:
		old_live.free()
	add_child(live)
	await get_tree().physics_frame
	await get_tree().physics_frame
	space = live.get_world_2d().direct_space_state
	for e in get_tree().get_nodes_in_group("enemigos"):
		enemy_x.append(e.global_position.x)
	for n in ["Checkpoint1", "Checkpoint2", "Fragment"]:
		used.append((live.get_node(n) as Node2D).global_position.x)
	for p in live.get_node("Pociones").get_children():
		used.append(p.global_position.x)
	for a in live.get_node("Ascensores").get_children():
		used.append(a.global_position.x)
	var sai_pos: Vector2 = live.get_node("sai").global_position
	used.append(sai_pos.x)

	# Cajas.
	for c in CRATES:
		var p := _spot(lerpf(sai_pos.x, X_END, c[0]), 64.0, true)
		if p != Vector2.INF:
			placed.append([CRATE, p, {"drop": c[1]}])

	# Muros de piedra: dos bloques apilados.
	for s in STONES:
		var p := _spot(lerpf(sai_pos.x, X_END, s[0]), 64.0, true)
		if p != Vector2.INF:
			placed.append([STONE, p, {"drop": s[1]}])
			placed.append([STONE, p + Vector2(0, -16), {}])

	# Barriles al lado (hacia Sai) de grupos de zombis y esqueletos.
	var last := -INF
	var n_barrels := 0
	for e in get_tree().get_nodes_in_group("enemigos"):
		if n_barrels >= MAX_BARRELS or e.name.rstrip("_0123456789") not in BARREL_NEAR:
			continue
		var ex: float = e.global_position.x
		if ex - last < 1200.0 or ex < sai_pos.x + 600.0:
			continue
		var p := _spot(ex - 36.0, 40.0, false, 24)
		if p == Vector2.INF:
			continue
		placed.append([BARREL, p, {}])
		# Una caja pegada al barril: la explosión también la rompe.
		var q := Vector2(p.x - 18.0, _top(p.x - 18.0))
		if absf(q.y - p.y) < 0.5:
			placed.append([CRATE, q, {"drop": "coin"}])
		last = ex
		n_barrels += 1

	# Escondite secreto en la explanada del castillo (detrás de Sai):
	# muros y techo de piedra con monedas y una poción dentro.
	var sx := sai_pos.x - 80.0
	var gy := _top(sx)
	var secret := []
	for dy in [0, -16, -32]:
		secret.append([STONE, Vector2(sx - 32, gy + dy), {}])
		secret.append([STONE, Vector2(sx + 32, gy + dy), {}])
	for dx in [-32, -16, 0, 16, 32]:
		secret.append([STONE, Vector2(sx + dx, gy - 48), {"drop": "coin" if absi(dx) == 16 else ""}])
	secret.append([POTION, Vector2(sx, gy), {}])
	secret.append([COIN, Vector2(sx - 14, gy - 10), {}])
	secret.append([COIN, Vector2(sx + 14, gy - 10), {}])
	secret.append([COIN, Vector2(sx, gy - 28), {}])
	live.free()

	var root: Node2D = load(LEVEL).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	var prev := root.get_node_or_null("Objetos")
	if prev:
		prev.free()
	var holder := Node2D.new()
	holder.name = "Objetos"
	root.add_child(holder)
	holder.owner = root
	var sec := Node2D.new()
	sec.name = "Escondite"
	holder.add_child(sec)
	sec.owner = root
	var counts := {}
	for it in placed:
		_add(holder, it, counts, root)
	for it in secret:
		_add(sec, it, counts, root)
	print("objetos: ", counts)
	var ps := PackedScene.new()
	ps.pack(root)
	print("guardado: ", ResourceSaver.save(ps, LEVEL))
	root.free()
	get_tree().quit()


func _add(parent: Node, it: Array, counts: Dictionary, root: Node) -> void:
	var scene: PackedScene = it[0]
	var n: Node2D = scene.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	var base := scene.resource_path.get_file().get_basename()
	counts[base] = counts.get(base, 0) + 1
	n.name = "%s_%d" % [base, counts[base]]
	n.position = it[1]
	for k in it[2]:
		n.set(k, it[2][k])
	parent.add_child(n)
	n.owner = root


## Punto plano cerca de x en la superficie más alta, lejos de otros objetos
## (y de enemigos si avoid_enemies).
func _spot(x: float, gap: float, avoid_enemies: bool, tries := 60) -> Vector2:
	for i in range(0, tries):
		for sgn in [1, -1]:
			var cx: float = x + sgn * i * 8.0
			if used.any(func(a): return absf(a - cx) < gap):
				continue
			if avoid_enemies and enemy_x.any(func(a): return absf(a - cx) < 56.0):
				continue
			var y := _top(cx)
			if is_nan(y):
				continue
			var flat := true
			for dx in [-16, -8, 8, 16]:
				if absf(_top(cx + dx) - y) > 0.5:
					flat = false
					break
			# Espacio libre encima (3 celdas).
			if flat and _blocked(Vector2(cx, y - 2), Vector2(cx, y - 48)):
				flat = false
			if flat:
				used.append(cx)
				return Vector2(cx, y)
	push_warning("sin sitio cerca de %s" % x)
	return Vector2.INF


func _blocked(a: Vector2, b: Vector2) -> bool:
	var q := PhysicsRayQueryParameters2D.create(a, b)
	q.collision_mask = 1
	return not space.intersect_ray(q).is_empty()


func _top(x: float) -> float:
	var q := PhysicsRayQueryParameters2D.create(Vector2(x, -1600), Vector2(x, 600))
	q.collision_mask = 1
	var r := space.intersect_ray(q)
	return r.position.y if r else NAN
