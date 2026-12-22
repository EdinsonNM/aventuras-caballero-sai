extends Node2D
## Antorcha de pared con llama animada y luz cálida que titila.

const U := preload("res://scripts/props/cave_util.gd")
const TEX := preload("res://assets/sprites/cave/torch.png")

var sprite: Sprite2D
var glow: PointLight2D
var seed_t := 0.0


func _ready() -> void:
	sprite = U.strip_sprite(TEX, 25, 2, 0)
	sprite.z_index = -1
	add_child(sprite)
	glow = U.light(Color(1.0, 0.68, 0.35), 2.6, 1.0)
	glow.position = Vector2(4, -18)
	add_child(glow)
	seed_t = randf() * 10.0


func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0 + seed_t
	sprite.frame = int(t * 7.0) % 2
	glow.energy = 0.95 + 0.12 * sin(t * 11.0) + 0.06 * sin(t * 23.0)
