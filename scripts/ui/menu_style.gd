extends RefCounted
## Aspecto común de los menús del juego (pausa y tienda del comerciante).

const FONT := preload("res://assets/fonts/PixelOperator8.ttf")
const FONT_BOLD := preload("res://assets/fonts/PixelOperator8-Bold.ttf")
const GOLD := Color(1.0, 0.85, 0.4)
const LILAC := Color(0.85, 0.75, 1.0)


static func button(parent: Node, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = 48
	b.add_theme_font_override("font", FONT_BOLD)
	b.add_theme_font_size_override("font_size", 24)
	b.add_theme_color_override("font_color", Color(0.85, 0.82, 0.95))
	for c in ["font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, GOLD)
	var normal := box(Color(0.14, 0.1, 0.22), Color(0.35, 0.28, 0.5), 8)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", normal)
	b.add_theme_stylebox_override("pressed", box(Color(0.3, 0.2, 0.45), GOLD, 8))
	b.add_theme_stylebox_override("focus", box(Color(0.24, 0.17, 0.38), GOLD, 8))
	# El foco se dibuja encima del fondo: solo el borde, para no tapar el texto.
	(b.get_theme_stylebox("focus") as StyleBoxFlat).draw_center = false
	# Con el ratón se resalta el mismo botón que con las flechas.
	b.mouse_entered.connect(b.grab_focus)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


static func box(bg: Color, border: Color, margin: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(margin)
	return sb


static func label(font: Font, size: int, color: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.12))
	l.add_theme_constant_override("outline_size", 6)
	return l
