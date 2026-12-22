extends Node
## Coloca el checkpoint 2, el fragmento y las 4 pociones de vida sobre el
## suelo transitable (la superficie más alta, plana, sin enemigos cerca).
##   godot --headless --path . res://tools/place_on_ground.tscn

const LEVEL := "res://scenes/levels/level_01.tscn"
const POTION := preload("res://scenes/health_potion.tscn")
## Pociones repartidas a lo largo del recorrido (fracción del nivel).
const POTION_AT := [0.2, 0.45, 0.65, 0.85]

var space: PhysicsDirectSpaceState2D
var avoid: Array = []


func _ready() -> void:
	var live: Node2D = load(LEVEL).instantiate()
	add_child(live)
	await get_tree().physics_frame
	await get_tree().physics_frame
	space = live.get_world_2d().direct_space_state
	for e in get_tree().get_nodes_in_group("enemigos"):
		avoid.append(e.global_position.x)
	var x0: float = live.get_node("sai").global_position.x
	var x1 := 14016.0
	var spots := {}
	spots["Checkpoint1"] = _spot(3336.0)
	spots["Checkpoint2"] = _spot(10672.0)
	spots["Fragment"] = _spot(14016.0)
	for n in spots:
		avoid.append(spots[n].x)
	var potions := []
	for f in POTION_AT:
		var p := _spot(lerpf(x0, x1, f))
		potions.append(p)
		avoid.append(p.x)
	print("puntos: ", spots, " pociones: ", potions)
	live.free()

	var root: Node2D = load(LEVEL).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	for n in spots:
		(root.get_node(n) as Node2D).position = spots[n] + (Vector2(0, -6) if n == "Fragment" else Vector2.ZERO)
	var old := root.get_node_or_null("Pociones")
	if old:
		old.free()
	var holder := Node2D.new()
	holder.name = "Pociones"
	root.add_child(holder)
	holder.owner = root
	for i in potions.size():
		var p: Node2D = POTION.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		p.name = "Pocion%d" % (i + 1)
		p.position = potions[i]
		holder.add_child(p)
		p.owner = root
	var ps := PackedScene.new()
	ps.pack(root)
	print("guardado: ", ResourceSaver.save(ps, LEVEL))
	root.free()
	get_tree().quit()


## Punto plano más cercano a x sobre la superficie más alta, lejos de
## enemigos y otros objetos.
func _spot(x: float) -> Vector2:
	for i in range(0, 60):
		for sgn in [1, -1]:
			var cx: float = x + sgn * i * 8.0
			if avoid.any(func(a): return absf(a - cx) < 72.0):
				continue
			var y := _top(cx)
			if is_nan(y):
				continue
			var flat := true
			for dx in [-24, -16, -8, 8, 16, 24]:
				if absf(_top(cx + dx) - y) > 0.5:
					flat = false
					break
			if flat:
				return Vector2(cx, y)
	push_error("sin sitio cerca de %s" % x)
	return Vector2(x, _top(x))


func _top(x: float) -> float:
	var q := PhysicsRayQueryParameters2D.create(Vector2(x, -1600), Vector2(x, 600))
	q.collision_mask = 1
	var r := space.intersect_ray(q)
	return r.position.y if r else NAN
