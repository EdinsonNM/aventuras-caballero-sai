extends SceneTree
## Reduce los PNG grandes del zombie femenino a una tira pixel art del
## tamaño del juego: assets/sprites/enemies/zombie_female.png
## Orden de la tira: Idle(15) Walk(10) Attack(8) Dead(12).

const SRC := "res://assets/sprites/zombie/female/"
const OUT := "res://assets/sprites/enemies/zombie_female.png"
const ANIMS := [["Idle", 15], ["Walk", 10], ["Attack", 8], ["Dead", 12]]
const TARGET_H := 30.0  # alto del personaje de pie, en píxeles del juego
const REF_H := 520.0  # alto del personaje de pie en los PNG originales
const CELL := Vector2i(44, 34)


func _initialize() -> void:
	var s := TARGET_H / REF_H
	var total := 0
	for a in ANIMS:
		total += a[1]
	var out := Image.create(CELL.x * total, CELL.y, false, Image.FORMAT_RGBA8)
	var i := 0
	for a in ANIMS:
		for n in range(1, a[1] + 1):
			var img := Image.load_from_file(ProjectSettings.globalize_path(SRC + "%s (%d).png" % [a[0], n]))
			img.convert(Image.FORMAT_RGBA8)
			var used := img.get_used_rect()
			var crop := img.get_region(used)
			var w := maxi(1, int(round(used.size.x * s)))
			var h := maxi(1, int(round(used.size.y * s)))
			# Reducción progresiva para no perder detalle.
			while crop.get_width() > w * 2 and crop.get_height() > h * 2:
				crop.resize(crop.get_width() / 2, crop.get_height() / 2, Image.INTERPOLATE_BILINEAR)
			crop.resize(w, h, Image.INTERPOLATE_CUBIC)
			for y in h:
				for x in w:
					var c := crop.get_pixel(x, y)
					c.a = 1.0 if c.a > 0.45 else 0.0
					crop.set_pixel(x, y, c)
			# Mantiene la posición horizontal relativa al centro del lienzo original.
			var cx := (used.position.x + used.size.x * 0.5 - img.get_width() * 0.5) * s
			var dst := Vector2i(i * CELL.x + int(CELL.x * 0.5 + cx - w * 0.5), CELL.y - 1 - h)
			out.blend_rect(crop, Rect2i(Vector2i.ZERO, crop.get_size()), dst)
			i += 1
	out.save_png(ProjectSettings.globalize_path(OUT))
	print("ok ", total, " frames")
	quit()
