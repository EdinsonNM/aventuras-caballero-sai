extends "res://scripts/props/vine.gd"
## Cuerda que cuelga de un globo: Sai se agarra igual que a una liana. Si el
## dragón la quema, el globo se va y al rato sube otro. El origen es el punto
## de donde cuelga la cuerda.

const BALLOON := preload("res://assets/sprites/roofs/balloon.png")
## Desde dónde sube el globo y lo que tarda en venir otro.
const FROM_Y := 230.0
const BACK := 1.8

var home := Vector2.ZERO
## Se puede agarrar.
var ready_to_grab := false
var balloon: Sprite2D
var knot: Polygon2D
var bob := 0.0


func _ready() -> void:
	super._ready()
	add_to_group("globos")
	length = 66.0
	line.default_color = Color("e8c89a")
	line.width = 2.5
	for l in leaves:
		l.queue_free()
	leaves.clear()
	balloon = Sprite2D.new()
	balloon.texture = BALLOON
	balloon.offset = Vector2(0, -BALLOON.get_height() / 2.0)
	add_child(balloon)
	# Nudo grande en la punta, para que se vea dónde agarrarse.
	knot = Polygon2D.new()
	knot.polygon = PackedVector2Array([Vector2(-3, -3), Vector2(3, -3), Vector2(4, 2), Vector2(0, 5), Vector2(-4, 2)])
	knot.color = Color("d6463a")
	add_child(knot)
	home = position
	position.y = FROM_Y
	bob = randf() * TAU


## Sube desde la niebla hasta su sitio.
func arrive(wait := 0.0) -> void:
	position = Vector2(home.x, FROM_Y)
	modulate = Color.WHITE
	var t := create_tween()
	t.tween_interval(wait)
	t.tween_property(self, "position", home, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_callback(func():
		ready_to_grab = true
		bob = 0.0)


func burn() -> void:
	ready_to_grab = false
	line.default_color = Color("ff862a")
	var t := create_tween()
	t.tween_interval(0.55)
	t.tween_callback(func():
		if attached:
			attached.release_vine()
		line.visible = false
		knot.visible = false)
	# Sin peso, el globo se escapa hacia arriba.
	t.tween_property(self, "position:y", home.y - 190.0, 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_interval(BACK)
	t.tween_callback(func():
		line.default_color = Color("e8c89a")
		line.visible = true
		knot.visible = true
		arrive())


func _physics_process(delta: float) -> void:
	if ready_to_grab:
		bob += delta
		position = home + Vector2(0, sin(bob * 1.4) * 3.0)
	super._physics_process(delta)
	knot.position = Vector2(sin(angle), cos(angle)) * length


func _try_grab() -> void:
	if ready_to_grab:
		super._try_grab()
