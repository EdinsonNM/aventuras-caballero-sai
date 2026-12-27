extends Node2D
## Pelea en el aire del Dragón Mecánico: rompe la azotea en pedazos, trae los
## globos con cuerdas y, si Sai se cae, el viento lo devuelve hacia la cuerda
## más cercana a cambio de un corazón (gratis al terminar la pelea). Hijo de
## la arena; lo crea dragon.gd.

const ROPE := preload("res://scripts/props/balloon_rope.gd")
const CU := preload("res://scripts/castle/castle_util.gd")
const SPOTS := [56.0, 144.0, 232.0, 320.0]
const ROPE_Y := -116.0
## Más abajo de esto el viento lo levanta.
const FALL_Y := 50.0
const CHUNK := 25

var arena_left := 8.0
var arena_right := 376.0
var ropes: Array[Node2D] = []
var broken := false
## La pelea terminó: caerse ya no cuesta nada.
var calm := false
var falls := 0
## Mientras dura, el viento lleva a Sai hacia una cuerda.
var steer := 0.0


func _ready() -> void:
	z_index = 1
	for i in SPOTS.size():
		var r := Node2D.new()
		r.set_script(ROPE)
		r.position = Vector2(SPOTS[i], ROPE_Y)
		add_child(r)
		r.arrive(1.2 + 0.2 * i)
		ropes.append(r)


## La cuerda en la que está colgado, o la más cercana.
func near(at: Vector2, only_ready := false) -> Node2D:
	var best: Node2D
	for r in ropes:
		if r.attached:
			return r
		if only_ready and not r.ready_to_grab:
			continue
		if best == null or absf(r.position.x - at.x) < absf(best.position.x - at.x):
			best = r
	return best


func _physics_process(delta: float) -> void:
	var p := CU.player(self)
	if not broken or p == null:
		return
	var at := p.global_position - global_position
	if at.y > FALL_Y and at.x > -52.0 and at.x < arena_right + 16.0:
		_lift(p, not calm)
	steer = 0.0 if p.vine else steer - delta
	if steer > 0.0:
		var r := near(at, true)
		if r:
			p.wind = clampf((r.position.x - at.x) * 7.0, -190.0, 190.0)


func _lift(p: Node2D, hurts: bool) -> void:
	if p.state == p.State.DEAD:
		return
	if hurts:
		falls += 1
		p.take_hit(1, p.global_position)
		if p.state == p.State.DEAD:
			return
	var at := p.global_position - global_position
	p.velocity = Vector2(0, -520.0)
	steer = 1.2
	p.used_double_jump = false
	p.air_dash_used = false
	p.jump_cut_done = true
	CU.sfx(self, "res://assets/sounds/viento.wav", -2.0, 1.5)
	for k in 5:
		Fx.puff(self, at + Vector2(randf_range(-14, 14), randf_range(-4, 14)), Color(0.8, 0.88, 1.0, 0.8))


## La azotea se parte: el suelo cae a pedazos y lanza a Sai hacia arriba.
func break_roof() -> void:
	broken = true
	var arena := get_parent()
	for n in ["DepositoIzquierdo", "DepositoDerecho", "Pergola"]:
		var prop: Node2D = arena.get_node_or_null(n)
		if prop:
			_throw(prop)
	for c in arena.get_children():
		if c.scene_file_path.ends_with("health_potion.tscn"):
			c.create_tween().tween_property(c, "position:y", -66.0, 0.6)
	var roof: Node2D = arena.get_parent().get_node_or_null("Edificios/Arena")
	if roof:
		_shatter(roof)
	var p := CU.player(self)
	if p and p.state != p.State.DEAD:
		p.release_vine()
		p.invuln = maxf(p.invuln, 1.5)
		_lift(p, false)
	for k in 9:
		Fx.dust(arena, Vector2(20 + k * 44, 0), 6)


func _throw(prop: Node2D) -> void:
	for cs in prop.find_children("*", "CollisionShape2D", true, false):
		cs.set_deferred("disabled", true)
	prop.z_index = 2
	var t := prop.create_tween().set_parallel()
	t.tween_property(prop, "position:y", prop.position.y + 330.0, 1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(prop, "rotation", randf_range(-1.6, 1.6), 1.3)
	t.chain().tween_callback(prop.queue_free)


## Deja el edificio roto, con el borde irregular, y tira lo de arriba.
func _shatter(roof: Node2D) -> void:
	for c in roof.get_children():
		if c is CollisionShape2D:
			c.set_deferred("disabled", true)
	var whole: Sprite2D = roof.get_children().filter(func(c): return c is Sprite2D)[0]
	whole.visible = false
	var size := whole.texture.get_size()
	var x := 0
	while x < size.x:
		var w := mini(CHUNK, int(size.x) - x)
		var cut := randi_range(58, 104)
		_piece(roof, whole, Rect2(x, cut, w, size.y - cut))
		var y := 0
		while y < cut:
			var h := mini(CHUNK, cut - y)
			var s := _piece(roof, whole, Rect2(x, y, w, h))
			s.z_index = 2
			var out := Vector2(randf_range(-70, 70), 380.0)
			var t := s.create_tween().set_parallel()
			var time := randf_range(1.0, 1.7)
			t.tween_property(s, "position", s.position + out, time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			t.tween_property(s, "rotation", randf_range(-5, 5), time)
			t.chain().tween_callback(s.queue_free)
			y += CHUNK
		x += CHUNK


func _piece(roof: Node2D, whole: Sprite2D, box: Rect2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = whole.texture
	s.region_enabled = true
	s.region_rect = box
	s.position = whole.position + box.get_center()
	roof.add_child(s)
	return s
