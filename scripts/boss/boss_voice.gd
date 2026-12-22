extends RefCounted
## Voz y sonidos de los jefes: frases con globo de diálogo (ver
## scripts/ui/boss_dialog.gd) y efectos con un poco de variación de tono.

const DIALOG := preload("res://scripts/ui/boss_dialog.gd")
const DIR := "res://assets/sounds/boss/"


## Sonido de un ataque; `name` es el archivo de assets/sounds/boss sin .wav
## (o una ruta res:// completa).
static func sfx(node: Node, name: String, db := -4.0, pitch := 1.0, vary := 0.08) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = load(name if name.begins_with("res://") else DIR + name + ".wav")
	p.pitch_scale = pitch * randf_range(1.0 - vary, 1.0 + vary)
	p.volume_db = db
	p.bus = "Master"
	var holder: Node = node.get_tree().current_scene
	if holder == null:
		holder = node
	holder.add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


## Muestra una frase del jefe. important = no la tapa una frase ocasional.
static func say(node: Node, who: String, text: String, color: Color, time := 2.6, important := true) -> void:
	DIALOG.get_or_create(node.get_tree()).say(who, text, color, time, important)
