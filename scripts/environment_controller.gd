extends Node
## Cambios de ambiente dentro de un nivel, según la x de Sai:
##   día soleado con hojas -> atardecer naranja -> tormenta con lluvia,
##   niebla y relámpagos -> anochecer con luciérnagas y el cristal brillando.
## Mezcla cielo, fondo y tinte del mundo (CanvasModulate) con una transición
## suave; al aparecer (inicio o checkpoint) aplica la zona al instante.

## Zonas: desde x, nombre y paleta. Valores 0..1 = intensidad de cada efecto.
const PRADERA := [
	{"from": -INF, "name": "dia",
		"sky_top": Color("4a8fd4"), "sky_bottom": Color("bfe6f5"), "world": Color(1, 1, 1),
		"bg": Color(1, 1, 1), "clouds": Color(1, 1, 1, 1), "sun": Color(1, 1, 1, 1), "sun_y": 18.0,
		"leaves": 1.0, "rain": 0.0, "fog": 0.0, "storm": 0.0, "fireflies": 0.0, "crystal": 0.6, "fly": Color(1, 0.95, 0.45), "fog_color": Color(0.85, 0.88, 0.92)},
	{"from": 4000.0, "name": "atardecer",
		"sky_top": Color("e2694a"), "sky_bottom": Color("ffc87a"), "world": Color(1.0, 0.86, 0.74),
		"bg": Color(1.0, 0.78, 0.66), "clouds": Color(1.0, 0.72, 0.6, 1), "sun": Color(1.0, 0.6, 0.35, 1), "sun_y": 62.0,
		"leaves": 0.6, "rain": 0.0, "fog": 0.0, "storm": 0.0, "fireflies": 0.0, "crystal": 0.7, "fly": Color(1, 0.95, 0.45), "fog_color": Color(0.85, 0.88, 0.92)},
	{"from": 8000.0, "name": "tormenta",
		"sky_top": Color("3e4a5c"), "sky_bottom": Color("8a96a6"), "world": Color(0.72, 0.76, 0.84),
		"bg": Color(0.62, 0.68, 0.78), "clouds": Color(0.55, 0.58, 0.65, 1), "sun": Color(1, 1, 1, 0), "sun_y": 40.0,
		"leaves": 0.0, "rain": 1.0, "fog": 1.0, "storm": 1.0, "fireflies": 0.0, "crystal": 0.8, "fly": Color(1, 0.95, 0.45), "fog_color": Color(0.85, 0.88, 0.92)},
	{"from": 11800.0, "name": "anochecer",
		"sky_top": Color("1d1d4a"), "sky_bottom": Color("8a5a8c"), "world": Color(0.52, 0.52, 0.78),
		"bg": Color(0.42, 0.44, 0.66), "clouds": Color(0.5, 0.46, 0.7, 0.7), "sun": Color(0.85, 0.9, 1.0, 0.9), "sun_y": 22.0,
		"leaves": 0.0, "rain": 0.0, "fog": 0.3, "storm": 0.0, "fireflies": 1.0, "crystal": 1.6, "fly": Color(1, 0.95, 0.45), "fog_color": Color(0.85, 0.88, 0.92)},
]
## Bosque Marchito: entrada al crepúsculo -> corazón con niebla densa y
## luciérnagas verdes -> pantano venenoso -> claro del árbol maldito.
const BOSQUE := [
	{"from": -INF, "name": "crepusculo",
		"sky_top": Color("2b2140"), "sky_bottom": Color("b0647a"), "world": Color(0.86, 0.8, 0.88),
		"bg": Color(1, 1, 1), "clouds": Color(0.5, 0.4, 0.5, 0.3), "sun": Color(1.0, 0.55, 0.45, 0.9), "sun_y": 70.0,
		"leaves": 0.35, "rain": 0.0, "fog": 0.25, "storm": 0.0, "fireflies": 0.15, "crystal": 0.8,
		"fly": Color(0.6, 1.0, 0.45), "fog_color": Color(0.7, 0.62, 0.78)},
	{"from": 2600.0, "name": "corazon",
		"sky_top": Color("141c26"), "sky_bottom": Color("3d5a4c"), "world": Color(0.62, 0.72, 0.66),
		"bg": Color(0.72, 0.85, 0.78), "clouds": Color(0.4, 0.5, 0.45, 0.3), "sun": Color(0.8, 0.95, 0.85, 0.5), "sun_y": 26.0,
		"leaves": 0.0, "rain": 0.0, "fog": 0.85, "storm": 0.0, "fireflies": 1.0, "crystal": 1.0,
		"fly": Color(0.55, 1.0, 0.4), "fog_color": Color(0.55, 0.78, 0.6)},
	{"from": 5200.0, "name": "pantano",
		"sky_top": Color("1b2416"), "sky_bottom": Color("5f7a3a"), "world": Color(0.66, 0.78, 0.58),
		"bg": Color(0.7, 0.86, 0.6), "clouds": Color(0.45, 0.55, 0.35, 0.3), "sun": Color(0.75, 1.0, 0.6, 0.4), "sun_y": 30.0,
		"leaves": 0.0, "rain": 0.0, "fog": 0.6, "storm": 0.0, "fireflies": 0.6, "crystal": 1.1,
		"fly": Color(0.75, 1.0, 0.3), "fog_color": Color(0.6, 0.8, 0.35)},
	{"from": 7400.0, "name": "claro",
		"sky_top": Color("120d22"), "sky_bottom": Color("4b2c5c"), "world": Color(0.6, 0.56, 0.76),
		"bg": Color(0.62, 0.55, 0.8), "clouds": Color(0.45, 0.35, 0.6, 0.3), "sun": Color(0.85, 0.9, 1.0, 0.95), "sun_y": 20.0,
		"leaves": 0.0, "rain": 0.0, "fog": 0.35, "storm": 0.0, "fireflies": 0.5, "crystal": 1.6,
		"fly": Color(0.7, 0.55, 1.0), "fog_color": Color(0.55, 0.45, 0.7)},
]
## Cuevas Púrpura: entrada de la mina con antorchas -> galerías de cristal ->
## río de ácido -> caverna oscura (solo ve la luz de Sai) -> santuario.
## "dark" = intensidad de la luz que rodea a Sai (0 = sin luz propia).
const CUEVA := [
	{"from": -INF, "name": "entrada",
		"sky_top": Color("140d1c"), "sky_bottom": Color("4a2c34"), "world": Color(0.9, 0.8, 0.74),
		"bg": Color(1.0, 0.86, 0.76), "clouds": Color(1, 1, 1, 0), "sun": Color(1, 1, 1, 0), "sun_y": 40.0,
		"leaves": 0.0, "rain": 0.0, "fog": 0.15, "storm": 0.0, "fireflies": 0.35, "crystal": 0.8,
		"fly": Color(1.0, 0.7, 0.35), "fog_color": Color(0.55, 0.4, 0.4), "dark": 0.15},
	{"from": 1760.0, "name": "galerias",
		"sky_top": Color("120c24"), "sky_bottom": Color("3c2466"), "world": Color(0.8, 0.72, 0.96),
		"bg": Color(0.85, 0.75, 1.0), "clouds": Color(1, 1, 1, 0), "sun": Color(1, 1, 1, 0), "sun_y": 40.0,
		"leaves": 0.0, "rain": 0.0, "fog": 0.2, "storm": 0.0, "fireflies": 1.0, "crystal": 1.0,
		"fly": Color(0.8, 0.55, 1.0), "fog_color": Color(0.5, 0.35, 0.75), "dark": 0.25},
	{"from": 4000.0, "name": "rio",
		"sky_top": Color("1a0a22"), "sky_bottom": Color("5a1e5a"), "world": Color(0.82, 0.64, 0.86),
		"bg": Color(1.0, 0.7, 0.95), "clouds": Color(1, 1, 1, 0), "sun": Color(1, 1, 1, 0), "sun_y": 40.0,
		"leaves": 0.0, "rain": 0.0, "fog": 0.45, "storm": 0.0, "fireflies": 0.6, "crystal": 1.1,
		"fly": Color(1.0, 0.5, 0.9), "fog_color": Color(0.75, 0.3, 0.75), "dark": 0.3},
	{"from": 5920.0, "name": "caverna",
		"sky_top": Color("05040a"), "sky_bottom": Color("120c1e"), "world": Color(0.14, 0.12, 0.22),
		"bg": Color(0.16, 0.14, 0.24), "clouds": Color(1, 1, 1, 0), "sun": Color(1, 1, 1, 0), "sun_y": 40.0,
		"leaves": 0.0, "rain": 0.0, "fog": 0.0, "storm": 0.0, "fireflies": 0.25, "crystal": 1.4,
		"fly": Color(0.6, 0.8, 1.0), "fog_color": Color(0.2, 0.15, 0.3), "dark": 1.0},
	{"from": 7840.0, "name": "santuario",
		"sky_top": Color("140a2a"), "sky_bottom": Color("4a2a7a"), "world": Color(0.72, 0.68, 0.96),
		"bg": Color(0.8, 0.75, 1.0), "clouds": Color(1, 1, 1, 0), "sun": Color(1, 1, 1, 0), "sun_y": 40.0,
		"leaves": 0.0, "rain": 0.0, "fog": 0.25, "storm": 0.0, "fireflies": 1.0, "crystal": 1.6,
		"fly": Color(0.6, 0.85, 1.0), "fog_color": Color(0.45, 0.35, 0.8), "dark": 0.25},
]
## Castillo de Morgrath: murallas bajo la tormenta -> patio -> torres con
## viento -> mazmorras con lava -> biblioteca oscura -> salón del trono.
const CASTILLO := [
	{"from": -INF, "name": "murallas",
		"sky_top": Color("15132a"), "sky_bottom": Color("4a3a6a"), "world": Color(0.74, 0.74, 0.9),
		"bg": Color(0.8, 0.8, 0.95), "clouds": Color(0.45, 0.42, 0.6, 1), "sun": Color(1, 1, 1, 0), "sun_y": 40.0,
		"leaves": 0.0, "rain": 1.0, "fog": 0.4, "storm": 1.0, "fireflies": 0.0, "crystal": 1.0,
		"fly": Color(0.6, 1.0, 0.45), "fog_color": Color(0.45, 0.42, 0.62), "dark": 0.1},
	{"from": 1800.0, "name": "patio",
		"sky_top": Color("1a1530"), "sky_bottom": Color("5a3a5a"), "world": Color(0.8, 0.76, 0.88),
		"bg": Color(0.85, 0.78, 0.95), "clouds": Color(0.5, 0.42, 0.6, 1), "sun": Color(1, 1, 1, 0), "sun_y": 40.0,
		"leaves": 0.0, "rain": 0.5, "fog": 0.25, "storm": 0.6, "fireflies": 0.0, "crystal": 1.0,
		"fly": Color(0.6, 1.0, 0.45), "fog_color": Color(0.5, 0.42, 0.6), "dark": 0.1},
	{"from": 3360.0, "name": "torres",
		"sky_top": Color("0f0e22"), "sky_bottom": Color("3a3466"), "world": Color(0.72, 0.74, 0.92),
		"bg": Color(0.78, 0.8, 1.0), "clouds": Color(0.42, 0.42, 0.62, 1), "sun": Color(1, 1, 1, 0), "sun_y": 40.0,
		"leaves": 0.0, "rain": 0.7, "fog": 0.15, "storm": 0.8, "fireflies": 0.0, "crystal": 1.0,
		"fly": Color(0.6, 1.0, 0.45), "fog_color": Color(0.4, 0.42, 0.62), "dark": 0.1},
	{"from": 4220.0, "name": "mazmorras",
		"sky_top": Color("120808"), "sky_bottom": Color("3a1410"), "world": Color(0.82, 0.62, 0.56),
		"bg": Color(0.8, 0.55, 0.5), "clouds": Color(1, 1, 1, 0), "sun": Color(1, 1, 1, 0), "sun_y": 40.0,
		"leaves": 0.0, "rain": 0.0, "fog": 0.3, "storm": 0.0, "fireflies": 0.5, "crystal": 1.0,
		"fly": Color(1.0, 0.55, 0.2), "fog_color": Color(0.6, 0.25, 0.15), "dark": 0.35},
	{"from": 6260.0, "name": "biblioteca",
		"sky_top": Color("05040a"), "sky_bottom": Color("100c1a"), "world": Color(0.16, 0.14, 0.24),
		"bg": Color(0.2, 0.16, 0.28), "clouds": Color(1, 1, 1, 0), "sun": Color(1, 1, 1, 0), "sun_y": 40.0,
		"leaves": 0.0, "rain": 0.0, "fog": 0.0, "storm": 0.0, "fireflies": 0.3, "crystal": 1.4,
		"fly": Color(0.6, 1.0, 0.45), "fog_color": Color(0.2, 0.15, 0.3), "dark": 1.0},
	{"from": 7530.0, "name": "trono",
		"sky_top": Color("1a0c2a"), "sky_bottom": Color("4a2060"), "world": Color(0.78, 0.68, 0.92),
		"bg": Color(0.85, 0.7, 1.0), "clouds": Color(1, 1, 1, 0), "sun": Color(1, 1, 1, 0), "sun_y": 40.0,
		"leaves": 0.0, "rain": 0.0, "fog": 0.2, "storm": 0.0, "fireflies": 0.6, "crystal": 1.6,
		"fly": Color(0.6, 1.0, 0.45), "fog_color": Color(0.45, 0.25, 0.6), "dark": 0.2},
]
## Camino al Castillo (a caballo): atardecer a la salida de las cuevas ->
## anochecer con luciérnagas -> tormenta al llegar al castillo.
const CAMINO := [
	{"from": -INF, "name": "atardecer",
		"sky_top": Color("4a3a86"), "sky_bottom": Color("ff9a5c"), "world": Color(1.0, 0.92, 0.86),
		"bg": Color(1.0, 0.86, 0.84), "clouds": Color(1.0, 0.62, 0.6, 0.9), "sun": Color(1.0, 0.75, 0.4, 1), "sun_y": 66.0,
		"leaves": 0.7, "rain": 0.0, "fog": 0.1, "storm": 0.0, "fireflies": 0.0, "crystal": 1.0,
		"fly": Color(1, 0.95, 0.45), "fog_color": Color(0.9, 0.7, 0.65)},
	{"from": 2700.0, "name": "anochecer",
		"sky_top": Color("1c1a48"), "sky_bottom": Color("a0567e"), "world": Color(0.82, 0.8, 0.98),
		"bg": Color(0.68, 0.64, 0.86), "clouds": Color(0.55, 0.42, 0.66, 0.8), "sun": Color(0.9, 0.92, 1.0, 0.9), "sun_y": 24.0,
		"leaves": 0.2, "rain": 0.0, "fog": 0.2, "storm": 0.0, "fireflies": 0.9, "crystal": 1.0,
		"fly": Color(1, 0.95, 0.45), "fog_color": Color(0.6, 0.5, 0.75)},
	{"from": 5400.0, "name": "tormenta",
		"sky_top": Color("15132a"), "sky_bottom": Color("54407a"), "world": Color(0.76, 0.76, 0.92),
		"bg": Color(0.55, 0.52, 0.72), "clouds": Color(0.45, 0.42, 0.6, 1), "sun": Color(1, 1, 1, 0), "sun_y": 40.0,
		"leaves": 0.0, "rain": 0.8, "fog": 0.3, "storm": 1.0, "fireflies": 0.0, "crystal": 1.0,
		"fly": Color(0.6, 1.0, 0.45), "fog_color": Color(0.45, 0.42, 0.62)},
]
## Pradera del otro reino: mañana dorada -> tarde -> nubes negras y viento
## cerca del castillo en peligro -> humo del pueblo atacado.
const PRADERA_DORADA := [
	{"from": -INF, "name": "manana",
		"sky_top": Color("5aa6dc"), "sky_bottom": Color("ffe9b8"), "world": Color(1.0, 0.98, 0.94),
		"bg": Color(1, 1, 1), "clouds": Color(1, 1, 1, 1), "sun": Color(1, 1, 1, 1), "sun_y": 26.0,
		"leaves": 0.8, "rain": 0.0, "fog": 0.0, "storm": 0.0, "fireflies": 0.0, "crystal": 1.0,
		"fly": Color(1, 0.95, 0.45), "fog_color": Color(0.95, 0.88, 0.75)},
	{"from": 2300.0, "name": "tarde",
		"sky_top": Color("7a6cb4"), "sky_bottom": Color("ffb86a"), "world": Color(1.0, 0.9, 0.8),
		"bg": Color(1.0, 0.84, 0.76), "clouds": Color(1.0, 0.78, 0.66, 1), "sun": Color(1.0, 0.72, 0.4, 1), "sun_y": 58.0,
		"leaves": 1.0, "rain": 0.0, "fog": 0.0, "storm": 0.0, "fireflies": 0.2, "crystal": 1.0,
		"fly": Color(1, 0.95, 0.45), "fog_color": Color(0.95, 0.8, 0.65)},
	{"from": 3900.0, "name": "nubes",
		"sky_top": Color("33304e"), "sky_bottom": Color("b0705e"), "world": Color(0.84, 0.78, 0.86),
		"bg": Color(0.66, 0.56, 0.68), "clouds": Color(0.42, 0.36, 0.48, 1), "sun": Color(1, 1, 1, 0), "sun_y": 60.0,
		"leaves": 0.8, "rain": 0.0, "fog": 0.3, "storm": 0.7, "fireflies": 0.0, "crystal": 1.0,
		"fly": Color(1, 0.7, 0.4), "fog_color": Color(0.6, 0.48, 0.55)},
	# A la entrada del pueblo en llamas: igual que el principio de PUEBLO.
	{"from": 6050.0, "name": "humo",
		"sky_top": Color("6a7690"), "sky_bottom": Color("f0b088"), "world": Color(1.0, 0.94, 0.9),
		"bg": Color(1, 1, 1), "clouds": Color(0.5, 0.44, 0.5, 1), "sun": Color(1.0, 0.76, 0.55, 0.9), "sun_y": 30.0,
		"leaves": 0.0, "rain": 0.0, "fog": 0.25, "storm": 0.0, "fireflies": 0.9, "crystal": 1.0,
		"fly": Color(1, 0.6, 0.25), "fog_color": Color(0.62, 0.45, 0.42)},
]
## Pueblo del otro reino, en pleno ataque: cielo de humo -> atardecer rojo ->
## noche iluminada por los incendios. Las luciérnagas hacen de chispas.
const PUEBLO := [
	{"from": -INF, "name": "humo",
		"sky_top": Color("6a7690"), "sky_bottom": Color("f0b088"), "world": Color(1.0, 0.94, 0.9),
		"bg": Color(1, 1, 1), "clouds": Color(0.5, 0.44, 0.5, 1), "sun": Color(1.0, 0.76, 0.55, 0.9), "sun_y": 30.0,
		"leaves": 0.0, "rain": 0.0, "fog": 0.25, "storm": 0.0, "fireflies": 0.9, "crystal": 1.0,
		"fly": Color(1, 0.6, 0.25), "fog_color": Color(0.62, 0.45, 0.42)},
	{"from": 2350.0, "name": "atardecer",
		"sky_top": Color("4a3a62"), "sky_bottom": Color("f0703e"), "world": Color(1.0, 0.86, 0.78),
		"bg": Color(1.0, 0.82, 0.76), "clouds": Color(0.5, 0.32, 0.38, 1), "sun": Color(1.0, 0.55, 0.32, 1), "sun_y": 56.0,
		"leaves": 0.0, "rain": 0.0, "fog": 0.3, "storm": 0.0, "fireflies": 1.0, "crystal": 1.0,
		"fly": Color(1, 0.55, 0.2), "fog_color": Color(0.66, 0.36, 0.28)},
	{"from": 4900.0, "name": "noche",
		"sky_top": Color("14132e"), "sky_bottom": Color("8a3c3c"), "world": Color(0.8, 0.72, 0.84),
		"bg": Color(0.72, 0.62, 0.76), "clouds": Color(0.3, 0.24, 0.34, 0.9), "sun": Color(0.95, 0.85, 0.8, 1), "sun_y": 24.0,
		"leaves": 0.0, "rain": 0.0, "fog": 0.3, "storm": 0.0, "fireflies": 1.0, "crystal": 1.0,
		"fly": Color(1, 0.55, 0.2), "fog_color": Color(0.55, 0.26, 0.24)},
]
## Techos de la ciudad: lluvia al anochecer -> tormenta cerrada -> la azotea
## del dragón -> y al vencerlo, junto a la puerta, amanece.
const TECHOS := [
	{"from": -INF, "name": "lluvia",
		"sky_top": Color("1c1e44"), "sky_bottom": Color("7a5a86"), "world": Color(0.8, 0.8, 0.96),
		"bg": Color(0.95, 0.92, 1.0), "clouds": Color(0.4, 0.38, 0.55, 1), "sun": Color(0.9, 0.9, 1.0, 0.7), "sun_y": 26.0,
		"leaves": 0.0, "rain": 0.6, "fog": 0.2, "storm": 0.0, "fireflies": 0.0, "crystal": 1.0,
		"fly": Color(1, 0.6, 0.25), "fog_color": Color(0.35, 0.36, 0.58)},
	{"from": 2500.0, "name": "tormenta",
		"sky_top": Color("10122c"), "sky_bottom": Color("3f4a78"), "world": Color(0.7, 0.74, 0.94),
		"bg": Color(0.74, 0.78, 0.95), "clouds": Color(0.28, 0.29, 0.44, 1), "sun": Color(1, 1, 1, 0), "sun_y": 40.0,
		"leaves": 0.0, "rain": 1.0, "fog": 0.35, "storm": 1.0, "fireflies": 0.0, "crystal": 1.0,
		"fly": Color(1, 0.6, 0.25), "fog_color": Color(0.3, 0.34, 0.56)},
	{"from": 5484.0, "name": "dragon",
		"sky_top": Color("180e28"), "sky_bottom": Color("7c3448"), "world": Color(0.84, 0.76, 0.9),
		"bg": Color(0.72, 0.6, 0.76), "clouds": Color(0.34, 0.22, 0.34, 1), "sun": Color(1, 1, 1, 0), "sun_y": 40.0,
		"leaves": 0.0, "rain": 0.8, "fog": 0.3, "storm": 0.6, "fireflies": 0.5, "crystal": 1.0,
		"fly": Color(1, 0.55, 0.2), "fog_color": Color(0.5, 0.28, 0.36)},
	{"from": 5900.0, "name": "amanecer",
		"sky_top": Color("5a7ec4"), "sky_bottom": Color("ffd29a"), "world": Color(1.0, 0.95, 0.9),
		"bg": Color(1.0, 0.94, 0.9), "clouds": Color(1.0, 0.86, 0.8, 1), "sun": Color(1.0, 0.85, 0.55, 1), "sun_y": 46.0,
		"leaves": 0.0, "rain": 0.0, "fog": 0.1, "storm": 0.0, "fireflies": 0.0, "crystal": 1.0,
		"fly": Color(1, 0.95, 0.6), "fog_color": Color(1.0, 0.85, 0.7)},
]
## Bajada en globo (las zonas van por altura, no por x): el amanecer del final de
## los techos -> humo -> el cielo rojo de la fábrica.
const FABRICA := [
	{"from": -INF, "name": "amanecer",
		"sky_top": Color("5a7ec4"), "sky_bottom": Color("ffd29a"), "world": Color(1.0, 0.95, 0.9),
		"bg": Color(1.0, 0.94, 0.9), "clouds": Color(1.0, 0.86, 0.8, 1), "sun": Color(1.0, 0.85, 0.55, 1), "sun_y": 46.0,
		"leaves": 0.0, "rain": 0.0, "fog": 0.1, "storm": 0.0, "fireflies": 0.0, "crystal": 1.0,
		"fly": Color(1, 0.6, 0.25), "fog_color": Color(1.0, 0.85, 0.7)},
	{"from": 1100.0, "name": "humo",
		"sky_top": Color("5c5a86"), "sky_bottom": Color("e89a72"), "world": Color(0.98, 0.9, 0.88),
		"bg": Color(0.95, 0.86, 0.9), "clouds": Color(0.56, 0.46, 0.54, 1), "sun": Color(1.0, 0.7, 0.45, 0.9), "sun_y": 30.0,
		"leaves": 0.0, "rain": 0.0, "fog": 0.25, "storm": 0.0, "fireflies": 0.4, "crystal": 1.0,
		"fly": Color(1, 0.6, 0.25), "fog_color": Color(0.7, 0.5, 0.48)},
	{"from": 2200.0, "name": "fabrica",
		"sky_top": Color("2e2440"), "sky_bottom": Color("b8543c"), "world": Color(0.94, 0.84, 0.86),
		"bg": Color(0.86, 0.74, 0.8), "clouds": Color(0.36, 0.28, 0.36, 1), "sun": Color(1.0, 0.5, 0.3, 0.6), "sun_y": 24.0,
		"leaves": 0.0, "rain": 0.0, "fog": 0.3, "storm": 0.0, "fireflies": 1.0, "crystal": 1.0,
		"fly": Color(1, 0.55, 0.2), "fog_color": Color(0.6, 0.32, 0.28)},
]
const ZONE_SETS := {"fabrica": FABRICA, "techos": TECHOS, "pueblo": PUEBLO, "pradera_dorada": PRADERA_DORADA, "camino": CAMINO, "pradera": PRADERA, "bosque": BOSQUE, "cueva": CUEVA, "castillo": CASTILLO}
const BLEND_TIME := 3.0
const KEYS := ["sky_top", "sky_bottom", "world", "bg", "clouds", "sun", "sun_y", "leaves", "rain", "fog", "storm", "fireflies", "crystal", "fly", "fog_color", "dark"]

## Conjunto de zonas del nivel: "pradera", "bosque" o "cueva".
@export var preset := "pradera"
## Las zonas cambian con la altura de Sai y no con su x (la bajada en globo).
@export var by_height := false
@export var player_path := NodePath("../sai")
@export var background_path := NodePath("../Fondo")
@export var crystal_path := NodePath("../Fragment")

var ZONES: Array = PRADERA
var zone := -1
var current := {}  # paleta aplicada ahora
var _from := {}
var _to := {}
var _blend := 1.0
var _lightning_timer := 5.0

var player: Node2D
var background: Node
var tint: CanvasModulate
var weather: CanvasLayer
var rain: CPUParticles2D
var leaves: CPUParticles2D
var fireflies: CPUParticles2D
var fog: TextureRect
var flash: ColorRect
var crystal_light: PointLight2D
var player_light: PointLight2D  # luz alrededor de Sai (cuevas)
var vignette: TextureRect  # oscuridad alrededor de Sai en las zonas oscuras
var vig_scale := 1.0


func _ready() -> void:
	ZONES = ZONE_SETS.get(preset, PRADERA)
	player = get_node_or_null(player_path)
	background = get_node_or_null(background_path)
	tint = CanvasModulate.new()
	tint.name = "Tinte"
	add_child(tint)
	_build_weather()
	var crystal := get_node_or_null(crystal_path)
	if crystal:
		crystal_light = PointLight2D.new()
		crystal_light.texture = _radial_texture()
		crystal_light.texture_scale = 2.2
		crystal_light.color = Color(0.55, 0.9, 1.0)
		crystal_light.position = Vector2(0, -2)
		crystal.add_child(crystal_light)
	if player and ZONES.any(func(z): return z.get("dark", 0.0) > 0.0):
		player_light = PointLight2D.new()
		player_light.name = "LuzSai"
		player_light.texture = _radial_texture()
		player_light.texture_scale = 3.4
		player_light.color = Color(1.0, 0.92, 0.82)
		player_light.position = Vector2(0, -6)
		player.add_child.call_deferred(player_light)
		_build_vignette()
	current = ZONES[0].duplicate()


func zone_at(x: float) -> int:
	var idx := 0
	for i in ZONES.size():
		if x >= ZONES[i].from:
			idx = i
	return idx


## Aplica la zona de golpe (sin transición).
func snap_to(x: float) -> void:
	zone = zone_at(x)
	_to = ZONES[zone]
	_from = _to
	_blend = 1.0
	_apply(_to)


func _process(delta: float) -> void:
	if player == null:
		return
	var at := player.global_position.y if by_height else player.global_position.x
	var z := zone_at(at)
	if zone < 0:
		snap_to(at)
	elif z != zone:
		zone = z
		_from = current.duplicate()
		_to = ZONES[z]
		_blend = 0.0
	if _blend < 1.0:
		_blend = minf(1.0, _blend + delta / BLEND_TIME)
		var t := smoothstep(0.0, 1.0, _blend)
		var mix := {}
		for k in KEYS:
			mix[k] = lerp(_from.get(k, 0.0), _to.get(k, 0.0), t)
		_apply(mix)
	_layout()
	_update_vignette(delta)
	_update_storm(delta)
	if crystal_light:
		var pulse := 1.0 + 0.15 * sin(Time.get_ticks_msec() / 300.0)
		crystal_light.energy = current.crystal * pulse


func _apply(p: Dictionary) -> void:
	current = p.duplicate()
	tint.color = p.world
	if background and background.has_method("set_palette"):
		background.set_palette(p.sky_top, p.sky_bottom, p.bg, p.clouds, p.sun, p.sun_y)
	_fade(rain, p.rain)
	_fade(leaves, p.leaves)
	_fade(fireflies, p.fireflies)
	fog.modulate = Color(p.fog_color.r, p.fog_color.g, p.fog_color.b, p.fog)
	fireflies.self_modulate = p.fly
	if player_light:
		player_light.energy = p.get("dark", 0.0) * 1.15
		vignette.modulate.a = clampf((p.get("dark", 0.0) - 0.3) / 0.7, 0.0, 1.0)


func _fade(ps: CPUParticles2D, v: float) -> void:
	ps.modulate.a = clampf(v, 0.0, 1.0)
	ps.emitting = v > 0.05


func _update_storm(delta: float) -> void:
	if current.storm < 0.5:
		return
	_lightning_timer -= delta
	if _lightning_timer > 0.0:
		return
	_lightning_timer = randf_range(4.0, 9.0)
	var t := flash.create_tween()
	t.tween_property(flash, "color:a", 0.75, 0.04)
	t.tween_property(flash, "color:a", 0.1, 0.08)
	t.tween_property(flash, "color:a", 0.55, 0.04)
	t.tween_property(flash, "color:a", 0.0, 0.35)
	# Trueno un poco después del destello.
	var thunder := AudioStreamPlayer.new()
	thunder.stream = preload("res://assets/sounds/explosion.wav")
	thunder.pitch_scale = 0.45
	thunder.volume_db = -12.0
	add_child(thunder)
	get_tree().create_timer(0.35, false).timeout.connect(func():
		if is_instance_valid(thunder):
			thunder.play()
			thunder.finished.connect(thunder.queue_free))


## Capa de clima en espacio de pantalla (sigue a la cámara).
func _build_weather() -> void:
	weather = CanvasLayer.new()
	weather.name = "Clima"
	weather.layer = 1
	add_child(weather)

	fog = TextureRect.new()
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.0))
	g.set_color(1, Color(1, 1, 1, 0.45))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_to = Vector2(0, 1)
	gt.width = 4
	gt.height = 64
	fog.texture = gt
	fog.stretch_mode = TextureRect.STRETCH_SCALE
	fog.set_anchors_preset(Control.PRESET_FULL_RECT)
	fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	weather.add_child(fog)

	rain = CPUParticles2D.new()
	rain.amount = 260
	rain.lifetime = 0.9
	rain.texture = _pixel_texture(1, 5, Color(0.75, 0.85, 1.0, 0.75))
	rain.scale_amount_min = 3.0
	rain.scale_amount_max = 4.0
	rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rain.direction = Vector2(-0.18, 1)
	rain.spread = 2.0
	rain.gravity = Vector2(0, 600)
	rain.initial_velocity_min = 900.0
	rain.initial_velocity_max = 1100.0
	rain.particle_flag_align_y = true
	rain.preprocess = 1.0
	weather.add_child(rain)

	leaves = CPUParticles2D.new()
	leaves.amount = 18
	leaves.lifetime = 9.0
	leaves.texture = _pixel_texture(2, 2, Color.WHITE)
	leaves.scale_amount_min = 3.0
	leaves.scale_amount_max = 5.0
	leaves.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	leaves.direction = Vector2(-1, 0.4)
	leaves.spread = 25.0
	leaves.gravity = Vector2(0, 18)
	leaves.initial_velocity_min = 40.0
	leaves.initial_velocity_max = 90.0
	leaves.angular_velocity_min = -180.0
	leaves.angular_velocity_max = 180.0
	leaves.orbit_velocity_min = -0.02
	leaves.orbit_velocity_max = 0.02
	var lg := Gradient.new()
	lg.set_color(0, Color("e98a2e"))
	lg.set_color(1, Color("8fc94a"))
	lg.add_point(0.5, Color("f2d04b"))
	lg.add_point(0.8, Color("fff6c8"))  # mariposas claras
	leaves.color_initial_ramp = lg
	leaves.preprocess = 9.0
	weather.add_child(leaves)

	fireflies = CPUParticles2D.new()
	fireflies.amount = 40
	fireflies.lifetime = 5.0
	fireflies.texture = _pixel_texture(2, 2, Color.WHITE)
	fireflies.scale_amount_min = 2.0
	fireflies.scale_amount_max = 4.0
	fireflies.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	fireflies.direction = Vector2(0, -1)
	fireflies.spread = 180.0
	fireflies.gravity = Vector2.ZERO
	fireflies.initial_velocity_min = 6.0
	fireflies.initial_velocity_max = 22.0
	fireflies.tangential_accel_min = -12.0
	fireflies.tangential_accel_max = 12.0
	var fg := Gradient.new()
	fg.set_color(0, Color(1, 1, 1, 0))
	fg.set_color(1, Color(1, 1, 1, 0))
	fg.add_point(0.3, Color(1, 1, 1, 1))
	fg.add_point(0.6, Color(1, 1, 1, 0.3))
	fg.add_point(0.8, Color(1, 1, 1, 1))
	fireflies.color_ramp = fg
	fireflies.preprocess = 5.0
	weather.add_child(fireflies)

	flash = ColorRect.new()
	flash.color = Color(1, 1, 1, 0)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	weather.add_child(flash)
	_layout()


## Ajusta las zonas de emisión al tamaño de la pantalla.
func _layout() -> void:
	var size := get_viewport().get_visible_rect().size
	rain.position = Vector2(size.x * 0.55, -40)
	rain.emission_rect_extents = Vector2(size.x * 0.7, 4)
	leaves.position = Vector2(size.x + 40, size.y * 0.4)
	leaves.emission_rect_extents = Vector2(40, size.y * 0.45)
	fireflies.position = size * Vector2(0.5, 0.6)
	fireflies.emission_rect_extents = size * Vector2(0.5, 0.35)


func _pixel_texture(w: int, h: int, c: Color) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(c)
	return ImageTexture.create_from_image(img)


func _radial_texture() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	return t


## Oscuridad en pantalla con un hueco de luz que sigue a Sai. La onda de
## luz (y el resplandor que deja) agranda el hueco un rato.
func _build_vignette() -> void:
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0))
	g.set_color(1, Color(0.01, 0.0, 0.03, 0.97))
	g.add_point(0.16, Color(0, 0, 0, 0))
	g.add_point(0.3, Color(0.01, 0.0, 0.03, 0.75))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 256
	t.height = 256
	vignette = TextureRect.new()
	vignette.name = "Oscuridad"
	vignette.texture = t
	vignette.stretch_mode = TextureRect.STRETCH_SCALE
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.modulate.a = 0.0
	weather.add_child(vignette)
	weather.move_child(vignette, 0)


func _update_vignette(delta: float) -> void:
	if vignette == null:
		return
	var lit := not get_tree().get_nodes_in_group("luz_temporal").is_empty()
	vig_scale = move_toward(vig_scale, 2.6 if lit else 1.0, delta * (4.0 if lit else 0.8))
	var size := get_viewport().get_visible_rect().size
	var side := size.x * 2.2 * vig_scale
	vignette.size = Vector2(side, side)
	var screen := get_viewport().get_canvas_transform() * (player.global_position + Vector2(0, -8))
	vignette.position = screen - vignette.size / 2.0
	# Fuera de la pantalla queda negro: rellena los bordes con el color final.
	vignette.visible = vignette.modulate.a > 0.01
