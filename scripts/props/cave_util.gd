extends RefCounted
## Ayudas compartidas por los objetos de la cueva: luces y cuadros de hojas.

const PROPS := preload("res://assets/sprites/cave/switch_platform.png")
const GEYSER_DOOR := preload("res://assets/sprites/cave/geyser_door.png")

static var _radial: GradientTexture2D


## Textura radial blanca (para PointLight2D).
static func radial() -> GradientTexture2D:
	if _radial == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.55, Color(1, 1, 1, 0.45))
		_radial = GradientTexture2D.new()
		_radial.gradient = g
		_radial.fill = GradientTexture2D.FILL_RADIAL
		_radial.fill_from = Vector2(0.5, 0.5)
		_radial.fill_to = Vector2(1.0, 0.5)
		_radial.width = 64
		_radial.height = 64
	return _radial


static func light(color: Color, scale: float, energy: float) -> PointLight2D:
	var l := PointLight2D.new()
	l.texture = radial()
	l.color = color
	l.texture_scale = scale
	l.energy = energy
	return l


## Sprite con un cuadro de una tira horizontal; los pies quedan en el origen.
static func strip_sprite(tex: Texture2D, frame_w: int, frames: int, frame: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.hframes = frames
	s.frame = frame
	s.centered = true
	s.offset = Vector2(0, -tex.get_height() / 2.0)
	return s


## Sonido de un solo uso en la posición del nodo.
static func sfx(node: Node2D, path: String, pitch := 1.0, db := -8.0) -> void:
	var p := AudioStreamPlayer2D.new()
	p.stream = load(path)
	p.pitch_scale = pitch
	p.volume_db = db
	node.add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
