extends EnemyBase
## Araña del bosque: cuelga de un hilo bajo una rama. Cuando Sai pasa por
## debajo, baja de golpe, espera un momento y vuelve a subir.

@export var drop := 72.0
@export var drop_speed := 170.0
@export var climb_speed := 45.0
@export var trigger_width := 26.0

enum { HANG, DROP, WAIT, CLIMB }
var mode := HANG
var timer := 0.0
var anchor := Vector2.ZERO
var thread: Line2D
var t := 0.0


func _ready() -> void:
	uses_gravity = false
	turns_at_edges = false
	super._ready()
	anchor = global_position + Vector2(0, -12)
	thread = Line2D.new()
	thread.width = 1.0
	thread.default_color = Color(0.85, 0.85, 0.9, 0.8)
	thread.z_index = -1
	thread.top_level = true
	add_child(thread)
	t = randf() * TAU


func _process(_delta: float) -> void:
	if thread:
		thread.points = PackedVector2Array([anchor, global_position + Vector2(0, -sprite_top())])


func sprite_top() -> float:
	return 18.0


func ai(delta: float) -> void:
	t += delta
	timer -= delta
	var home_y := anchor.y + 12.0
	match mode:
		HANG:
			velocity = Vector2(0, (home_y + sin(t * 2.0) * 2.0 - global_position.y) * 4.0)
			play_anim("idle")
			var p := get_player()
			if p and absf(p.global_position.x - global_position.x) < trigger_width and p.global_position.y > global_position.y and p.global_position.y - global_position.y < drop + 50.0:
				mode = DROP
				play_anim("attack")
		DROP:
			velocity = Vector2(0, drop_speed)
			if global_position.y >= home_y + drop or is_on_floor():
				mode = WAIT
				timer = 0.8
		WAIT:
			velocity = Vector2.ZERO
			play_anim("walk")
			if timer <= 0.0:
				mode = CLIMB
		CLIMB:
			velocity = Vector2(0, -climb_speed)
			play_anim("idle")
			if global_position.y <= home_y:
				mode = HANG
