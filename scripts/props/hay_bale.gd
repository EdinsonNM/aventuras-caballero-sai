extends Node2D
## Rollo de paja: al caer encima, Sai rebota muy alto. Por delante se pasa
## caminando.

const TEX := preload("res://assets/sprites/meadow/hay.png")
const SND := preload("res://assets/sounds/jump.wav")
const TOP := 17.0  # altura de la paja
const HALF := 17.0
## Del centro de Sai a la planta de los pies.
const FEET := 8.25

## Velocidad del rebote (470 sube unas 7 casillas).
@export var launch := 470.0

var sprite: Sprite2D
var snd: AudioStreamPlayer2D
var _prev_feet := INF
var _anim: Tween


func _ready() -> void:
	add_to_group("paja")
	z_index = 2
	sprite = Sprite2D.new()
	sprite.texture = TEX
	sprite.hframes = 3
	sprite.position = Vector2(0, -13)
	add_child(sprite)
	snd = AudioStreamPlayer2D.new()
	snd.stream = SND
	snd.pitch_scale = 0.7
	add_child(snd)


func _physics_process(_delta: float) -> void:
	var sai := get_tree().get_first_node_in_group("jugador") as CharacterBody2D
	if sai == null:
		return
	var d := sai.global_position - global_position
	var feet := d.y + FEET
	var crossed := _prev_feet <= -TOP + 3.0 and feet >= -TOP
	_prev_feet = feet
	if crossed and absf(d.x) < HALF + 3.0 and sai.velocity.y >= 0.0 and sai.state != sai.State.DEAD:
		_bounce(sai)


func _bounce(sai: CharacterBody2D) -> void:
	sai.bounce()
	sai.velocity.y = -launch
	# Soltar el botón de salto no corta el rebote.
	sai.jump_cut_done = true
	_prev_feet = INF
	snd.play()
	Fx.puff(get_parent(), position + Vector2(0, -TOP), Color(1.0, 0.85, 0.4))
	if _anim:
		_anim.kill()
	_anim = create_tween()
	for f in [1, 2, 0]:
		_anim.tween_callback(sprite.set_frame.bind(f))
		_anim.tween_interval(0.09)
