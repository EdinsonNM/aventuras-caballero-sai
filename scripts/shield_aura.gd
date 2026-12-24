extends Node2D
## Burbuja azul alrededor de Sai mientras tiene corazones de escudo: pulsa
## suavemente, destella al perder un corazón azul y se rompe con el último.
## El relleno es casi transparente y va detrás del sprite (no tapa a Sai).

const SND_UP := preload("res://assets/sounds/escudo_pocion.wav")
const SND_HIT := preload("res://assets/sounds/escudo_golpe.wav")
const SND_BREAK := preload("res://assets/sounds/escudo_roto.wav")
const RADIUS := 15.0

var t := 0.0
var level := 0
var flash := 0.0
var shown := 0.0  # 0..1 al aparecer
var light: PointLight2D


func _ready() -> void:
	position = Vector2(0, -2)
	z_index = 2
	light = PointLight2D.new()
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 64
	tex.height = 64
	light.texture = tex
	light.color = Color(0.4, 0.7, 1.0)
	light.energy = 0.0
	light.texture_scale = 1.2
	add_child(light)
	level = GameManager.shield
	shown = 1.0 if level > 0 else 0.0
	GameManager.shield_changed.connect(_on_shield)


## A caballo la burbuja crece para cubrir también a Lucero.
func cover_horse(on: bool) -> void:
	position = Vector2(3, -15) if on else Vector2(0, -2)
	scale = Vector2.ONE * (1.9 if on else 1.0)


func _on_shield(v: int) -> void:
	if v > level:
		_sfx(SND_UP, -4.0)
		flash = 1.0
	elif v < level:
		if v == 0:
			_break()
		else:
			_sfx(SND_HIT, -4.0)
			flash = 1.0
			Fx.puff(get_parent().get_parent(), global_position, Color(0.5, 0.8, 1.0))
	level = v


func _break() -> void:
	_sfx(SND_BREAK, -2.0)
	var root := get_parent().get_parent()
	for i in 10:
		var a := TAU * i / 10.0
		Fx.debris(root, global_position + Vector2(cos(a), sin(a)) * RADIUS, Color(0.55, 0.85, 1.0))
	Fx.puff(root, global_position, Color(0.6, 0.85, 1.0))
	shown = 0.0


func _sfx(stream: AudioStream, db: float) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = db
	p.pitch_scale = randf_range(0.95, 1.05)
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


func _process(delta: float) -> void:
	t += delta
	flash = maxf(0.0, flash - delta * 3.0)
	if level > 0:
		shown = minf(1.0, shown + delta * 4.0)
	light.energy = (0.35 + 0.1 * level + flash * 0.8) * shown
	visible = shown > 0.0
	queue_redraw()


func _draw() -> void:
	if shown <= 0.0:
		return
	var pulse := 0.5 + 0.5 * sin(t * 3.0)
	var r := RADIUS * (0.6 + 0.4 * shown) * (1.0 + 0.04 * pulse) + flash * 3.0
	var a := shown * (0.55 + 0.25 * pulse + flash * 0.4)
	# Relleno muy suave (casi transparente) y anillo brillante.
	draw_circle(Vector2.ZERO, r, Color(0.35, 0.65, 1.0, 0.10 * shown + 0.12 * flash))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, Color(0.55, 0.85, 1.0, a), 1.5, true)
	draw_arc(Vector2.ZERO, r - 2.0, 0.0, TAU, 40, Color(0.8, 0.95, 1.0, a * 0.35), 1.0, true)
	# Brillo que gira por el borde.
	var ang := t * 2.0
	draw_arc(Vector2.ZERO, r, ang, ang + 0.7, 8, Color(1, 1, 1, a * 0.9), 2.0, true)
