extends Node
## Pone pociones de escudo (azules) en los 3 niveles, sobre el suelo junto a
## puntos seguros (sobre todo antes de los jefes y de los tramos difíciles), y
## hace que la última caja con monedas de cada nivel suelte una. Se puede
## repetir: primero quita las que había. Ejecutar después de los build_level_*.
##   godot --headless --path . res://tools/add_shield_potions.tscn

const SHIELD := preload("res://scenes/shield_potion.tscn")
## nivel -> x de cada poción (cerca de un checkpoint, en suelo firme)
const SPOTS := {
	"res://scenes/levels/level_01.tscn": [[3400.0, -520.0], [10740.0, -232.0], [13180.0, -280.0]],
	"res://scenes/levels/level_02.tscn": [[2470.0, 2.0], [5160.0, -14.0], [8170.0, -350.0]],
	"res://scenes/levels/level_03.tscn": [[3320.0, -142.0], [7270.0, -62.0], [7960.0, -62.0]],
}


func _ready() -> void:
	for path in SPOTS:
		var live: Node2D = load(path).instantiate()
		add_child(live)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var space := live.get_world_2d().direct_space_state
		var points := []
		for s in SPOTS[path]:
			var q := PhysicsRayQueryParameters2D.create(Vector2(s[0], s[1] - 40.0), Vector2(s[0], s[1] + 240.0))
			q.collision_mask = 1
			var hit := space.intersect_ray(q)
			points.append(hit.position if hit else Vector2(s[0], s[1]))
		live.free()
		var root: Node2D = load(path).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
		var old := root.get_node_or_null("Escudos")
		if old:
			root.remove_child(old)
			old.free()
		var holder := Node2D.new()
		holder.name = "Escudos"
		root.add_child(holder)
		holder.owner = root
		for i in points.size():
			var p: Node2D = SHIELD.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
			p.name = "Escudo%d" % (i + 1)
			p.position = points[i]
			holder.add_child(p)
			p.owner = root
		# La última caja con monedas suelta una poción de escudo.
		var crates := []
		for n in root.find_children("*", "StaticBody2D", true, false):
			if "drop" in n and n.drop in ["coins", "shield"]:
				crates.append(n)
		crates.sort_custom(func(a, b): return a.global_position.x < b.global_position.x)
		if crates.size() > 0:
			crates[-1].drop = "shield"
		var ps := PackedScene.new()
		ps.pack(root)
		print("guardado ", path.get_file(), ": ", ResourceSaver.save(ps, path), " escudos en ", points, " caja en ", crates[-1].position if crates.size() else "-")
		root.free()
	get_tree().quit()
