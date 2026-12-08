extends Node2D
## Racimo de cristales que brilla (decoración con luz para la cueva).

const U := preload("res://scripts/props/cave_util.gd")

@export var color := Color(0.75, 0.45, 1.0)
@export var size := 1.0

var glow: PointLight2D
var t0 := 0.0


func _ready() -> void:
	z_index = 2
	var rng := RandomNumberGenerator.new()
	rng.seed = int(position.x * 13.0 + position.y)
	t0 = rng.randf() * 6.0
	var n := rng.randi_range(2, 4)
	for k in n:
		var h := rng.randf_range(6.0, 13.0) * size
		var w := rng.randf_range(1.5, 3.0) * size
		var lean := rng.randf_range(-0.35, 0.35)
		var bx := (k - (n - 1) / 2.0) * 4.0 * size
		var p := Polygon2D.new()
		p.polygon = PackedVector2Array([Vector2(bx - w, 0), Vector2(bx - w + lean * h, -h * 0.8),
			Vector2(bx + lean * h, -h), Vector2(bx + w + lean * h, -h * 0.8), Vector2(bx + w, 0)])
		p.color = color.darkened(0.25)
		add_child(p)
		var f := Polygon2D.new()
		f.polygon = PackedVector2Array([Vector2(bx - 1, -1), Vector2(bx - 1 + lean * h, -h * 0.8),
			Vector2(bx + lean * h, -h + 1), Vector2(bx + lean * h * 0.4, -1)])
		f.color = color.lightened(0.55)
		add_child(f)
	glow = U.light(color, 1.3 * size, 0.8)
	glow.position = Vector2(0, -6)
	add_child(glow)


func _process(_delta: float) -> void:
	glow.energy = 0.7 + 0.2 * sin(Time.get_ticks_msec() / 600.0 + t0)
