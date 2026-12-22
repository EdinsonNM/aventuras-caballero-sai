extends Node2D
## Cañón del patio: dispara balas que ruedan por el suelo hacia Sai. Se
## saltan; la onda de luz las rompe. El cañón no se puede destruir.

const CU := preload("res://scripts/castle/castle_util.gd")

@export var dir := -1
@export var period := 3.0
@export var offset := 0.0
@export var ball_speed := 95.0
@export var reach := 360.0

var t := 0.0
var barrel: Polygon2D


func _ready() -> void:
	t = offset
	z_index = 2
	var base := Polygon2D.new()
	base.polygon = PackedVector2Array([Vector2(-9, 0), Vector2(9, 0), Vector2(7, -6), Vector2(-7, -6)])
	base.color = Color("5a3d28")
	add_child(base)
	for wx in [-5, 5]:
		var w := Polygon2D.new()
		var pts := PackedVector2Array()
		for i in 10:
			var a := TAU * i / 10.0
			pts.append(Vector2(wx + cos(a) * 3.5, -3 + sin(a) * 3.5))
		w.polygon = pts
		w.color = Color("2e2018")
		add_child(w)
	barrel = Polygon2D.new()
	barrel.polygon = PackedVector2Array([Vector2(-6, -14), Vector2(12, -12), Vector2(12, -6), Vector2(-6, -4)])
	barrel.color = Color("3a3a44")
	barrel.scale.x = dir
	add_child(barrel)
	var rim := Polygon2D.new()
	rim.polygon = PackedVector2Array([Vector2(10, -13), Vector2(13, -13), Vector2(13, -5), Vector2(10, -5)])
	rim.color = Color("6a6a78")
	rim.scale.x = dir
	add_child(rim)


func _physics_process(delta: float) -> void:
	t += delta
	if fmod(t, period) < delta:
		var p := CU.player(self)
		if p == null or absf(p.global_position.x - global_position.x) > reach + 60.0:
			return
		_fire()


func _fire() -> void:
	var b := Area2D.new()
	b.set_script(preload("res://scripts/castle/cannonball.gd"))
	b.dir = dir
	b.speed = ball_speed
	b.reach = reach
	b.position = position + Vector2(dir * 14, -6)
	get_parent().add_child(b)
	CU.sfx(self, "res://assets/sounds/castle/canon.wav", -4.0)
	Fx.puff(get_parent(), global_position + Vector2(dir * 14, -9), Color(0.8, 0.8, 0.8))
	var tw := create_tween()
	barrel.position.x = -dir * 3.0
	tw.tween_property(barrel, "position:x", 0.0, 0.3)
