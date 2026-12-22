extends Node2D
## Túnel secreto dentro de una colina de piedra. La entrada está tapada por
## piedra agrietada. Al fondo hay una palanca: al activarla suena la alarma y
## una cadena de explosiones avanza desde el fondo hacia la entrada,
## derrumbando el túnel detrás de Sai. Si Sai sale a tiempo, un último
## estallido sella la entrada y aparece una recompensa fuera. Si se queda
## dentro, el derrumbe lo atrapa.
## Al reaparecer en un checkpoint, si ya se activó, el túnel sigue colapsado.

signal finished(escaped: bool)

const ROCK := Vector2i(8, 1)
const COIN := preload("res://scenes/coin.tscn")

@export var flag := "tunel_secreto"
## Columnas de celdas: la de la entrada (bloques rompibles) y la pared del fondo.
@export var entrance_col := 340
@export var wall_col := 373
## Fila de celdas del suelo (el túnel ocupa las 3 filas de encima).
@export var ground_row := -26
## Velocidad del frente de explosiones (Sai corre a 95 px/s).
@export var front_speed := 90.0
@export var alarm_time := 0.8

var mid: TileMapLayer
var origin := Vector2.ZERO
var running := false
var filled := {}
var _alarm: CanvasLayer


func _ready() -> void:
	var tm: Node2D = get_node("../TileMap")
	origin = tm.position
	mid = tm.get_node("mid")
	var lever := get_node_or_null("Contenido/Palanca")
	if lever:
		lever.activated.connect(_on_lever)
	if GameManager.level_flags.get(flag, false):
		_collapse_all(false)
		_spawn_reward(false)


func col_x(c: int) -> float:
	return origin.x + c * 16 + 8.0


func floor_y() -> float:
	return origin.y + ground_row * 16 + 2.0


func inner_center() -> float:
	return origin.y + (ground_row - 1.5) * 16


func _sai() -> Node2D:
	return get_tree().get_first_node_in_group("jugador")


func sai_inside() -> bool:
	var s := _sai()
	if s == null or s.get("state") == 4:  # muerto
		return false
	var p := s.global_position
	return p.x > col_x(entrance_col) - 12.0 and p.x < col_x(wall_col) - 8.0 \
		and p.y > floor_y() - 56.0 and p.y < floor_y() + 8.0


func _on_lever() -> void:
	if running:
		return
	running = true
	GameManager.level_flags[flag] = true
	_start_alarm()
	Fx.shake(2.0, alarm_time)
	await get_tree().create_timer(alarm_time, false).timeout
	var end := col_x(entrance_col)
	var fx := col_x(wall_col - 1)
	while fx > end:
		_blast(fx, false)
		_collapse_behind(fx)
		await get_tree().create_timer(16.0 / front_speed, false).timeout
		fx -= 16.0
	_blast(end, true)
	await get_tree().create_timer(0.3, false).timeout
	var trapped := sai_inside()
	_collapse_all(true)
	_stop_alarm()
	if trapped:
		_sai().die()
	else:
		_spawn_reward(true)
	running = false
	finished.emit(not trapped)


func _blast(x: float, strong: bool) -> void:
	var pos := Vector2(x, inner_center())
	Fx.explosion(get_parent(), pos, 30.0 if strong else 18.0, strong)
	var snd := AudioStreamPlayer2D.new()
	snd.stream = preload("res://assets/sounds/explosion.wav")
	snd.volume_db = 0.0 if strong else -9.0
	snd.pitch_scale = randf_range(0.8, 1.2)
	snd.global_position = pos
	get_parent().add_child(snd)
	snd.play()
	snd.finished.connect(snd.queue_free)
	var s := _sai()
	if s and absf(s.global_position.x - x) < (28.0 if strong else 20.0) \
			and absf(s.global_position.y - pos.y) < 40.0 and s.has_method("take_hit"):
		s.take_hit(1, pos + Vector2(24, 0))


## Rellena de roca las columnas que ya quedaron detrás del frente.
func _collapse_behind(fx: float) -> void:
	var s := _sai()
	for c in range(entrance_col + 1, wall_col):
		if filled.has(c) or col_x(c) < fx + 8.0:
			continue
		if s and sai_inside() and absf(col_x(c) - s.global_position.x) < 16.0:
			continue
		_fill(c, true)


func _collapse_all(effects: bool) -> void:
	for c in range(entrance_col, wall_col):
		if not filled.has(c):
			_fill(c, effects and c == entrance_col)


func _fill(c: int, effects: bool) -> void:
	filled[c] = true
	for r in range(ground_row - 3, ground_row):
		mid.set_cell(Vector2i(c, r), 0, ROCK)
	for holder in ["Entrada", "Contenido"]:
		var h := get_node_or_null(holder)
		if h == null:
			continue
		for n in h.get_children():
			if n is Node2D and absf(n.global_position.x - col_x(c)) < 9.0:
				n.queue_free()
	if effects:
		Fx.debris(get_parent(), Vector2(col_x(c), inner_center()), Color(0.5, 0.5, 0.55))


## Montoncito de monedas junto a la entrada sellada.
func _spawn_reward(effects: bool) -> void:
	if get_node_or_null("Recompensa"):
		return
	var holder := Node2D.new()
	holder.name = "Recompensa"
	add_child(holder)
	var x0 := col_x(entrance_col) - 18.0
	var y := floor_y()
	var spots := [
		Vector2(0, -8), Vector2(-12, -8), Vector2(-24, -8), Vector2(-36, -8),
		Vector2(-6, -20), Vector2(-18, -20), Vector2(-30, -20), Vector2(-12, -32), Vector2(-24, -32),
	]
	for o in spots:
		var coin: Node2D = COIN.instantiate()
		holder.add_child(coin)
		coin.global_position = Vector2(x0, y) + o
	if effects:
		Fx.puff(get_parent(), Vector2(x0 - 18, y - 16), Color(1, 0.9, 0.4))


func _start_alarm() -> void:
	_alarm = CanvasLayer.new()
	_alarm.layer = 1
	var rect := ColorRect.new()
	rect.color = Color(1, 0.1, 0.05, 0.0)
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_alarm.add_child(rect)
	add_child(_alarm)
	var t := rect.create_tween().set_loops()
	t.tween_property(rect, "color:a", 0.18, 0.25)
	t.tween_property(rect, "color:a", 0.0, 0.25)
	var snd := AudioStreamPlayer.new()
	snd.stream = preload("res://assets/sounds/power_up.wav")
	snd.pitch_scale = 0.5
	snd.volume_db = -4.0
	_alarm.add_child(snd)
	snd.play()


func _stop_alarm() -> void:
	if is_instance_valid(_alarm):
		_alarm.queue_free()
