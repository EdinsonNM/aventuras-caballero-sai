extends "res://scripts/enemies/skeleton.gd"
## Guardia con escudo: patrulla con el escudo bajado. Cuando ve a Sai tarda un
## instante en cubrirse; ya cubierto, el escudo para la espada, las flechas,
## la onda de luz y los pisotones, de frente y por arriba. Se le vence por la
## espalda (tarda en girarse) o antes de que se cubra: al descubrir a Sai o
## justo después de lanzar un tajo. El mangual le rompe el escudo para siempre:
## desde entonces pelea sin cubrirse.

enum Mode { PATROL, RAISE, GUARD, WINDUP, SLASH, OPEN }

const CLANK := preload("res://assets/sounds/castle/escudo_bloquea.wav")
const CRASH := preload("res://assets/sounds/escudo_roto.wav")
## Más arriba de esto (desde los pies) un golpe cuenta como venido de arriba.
const TOP := -22.0
## Altura a la que Sai (su centro) rebota en el escudo levantado.
const SHIELD_TOP := -44.0
const WINDUP_TIME := 0.45
const SLASH_TIME := 0.2
## Lo que queda aturdido, además de open_time, cuando le rompen el escudo.
const BROKEN_STUN := 0.5

const BROKEN_ANIMS := {
	"walk": "bare_walk", "guard": "bare_walk", "alert": "bare_open",
	"open": "bare_open", "windup": "bare_windup", "slash": "bare_slash",
}

## Lo que tarda en levantar el escudo al ver a Sai.
@export var react_time := 0.7
## Lo que tarda en girarse cuando Sai pasa a su espalda.
@export var turn_time := 0.65
## Lo que se queda sin cubrir después de un tajo.
@export var open_time := 0.6
@export var attack_every := 1.6
@export var guard_speed := 12.0

var mode := Mode.PATROL
var shield_broken := false
var _t := 0.0
var _behind := 0.0
var _lost := 0.0
var _cooldown := 0.0
var _contact_grace := 0.0
var _alert_mark: Node2D


func _ready() -> void:
	super._ready()
	_alert_mark = Node2D.new()
	_alert_mark.position = Vector2(0, -44)
	_alert_mark.visible = false
	for r in [[Color.BLACK, Rect2(-2, -1, 4, 11)], [Color(1, 0.85, 0.2), Rect2(-1, 0, 2, 5)], [Color(1, 0.85, 0.2), Rect2(-1, 7, 2, 2)]]:
		var c := ColorRect.new()
		c.color = r[0]
		c.position = r[1].position
		c.size = r[1].size
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_alert_mark.add_child(c)
	add_child(_alert_mark)


func _physics_process(delta: float) -> void:
	_contact_grace -= delta
	super._physics_process(delta)


func ai(delta: float) -> void:
	_t += delta
	_cooldown -= delta
	var p := get_player()
	var to := p.global_position - global_position if p else Vector2(INF, INF)
	match mode:
		Mode.PATROL:
			patrol()
			if absf(to.x) < sight and absf(to.y) < 40.0 and signf(to.x) == float(direction):
				_enter(Mode.RAISE)
		Mode.RAISE:
			_brake(delta)
			play_anim("alert")
			if _t >= react_time:
				_enter(Mode.GUARD)
		Mode.GUARD:
			_guard(delta, to)
		Mode.WINDUP:
			_brake(delta)
			play_anim("windup")
			if _t >= WINDUP_TIME:
				_enter(Mode.SLASH)
				velocity.x = direction * 90.0
				attack_box.monitoring = true
		Mode.SLASH:
			_brake(delta)
			play_anim("slash")
			for b in attack_box.get_overlapping_bodies():
				if b.has_method("take_hit"):
					b.take_hit(1, global_position)
			if _t >= SLASH_TIME:
				attack_box.monitoring = false
				_enter(Mode.OPEN)
		Mode.OPEN:
			_brake(delta)
			play_anim("open")
			if _t >= open_time:
				if p:
					face_towards(p.global_position.x)
				_enter(Mode.RAISE)


func is_guarding() -> bool:
	return not shield_broken and (mode == Mode.GUARD or mode == Mode.WINDUP)


func _guard(delta: float, to: Vector2) -> void:
	# Sai lejos un rato: baja el escudo y vuelve a patrullar.
	_lost = _lost + delta if absf(to.x) > sight * 1.6 or absf(to.y) > 90.0 else 0.0
	if _lost > 1.2:
		_enter(Mode.PATROL)
		return
	var above := (to.y < TOP and absf(to.x) < 26.0) or _contact_grace > 0.0
	_behind = _behind + delta if signf(to.x) == -direction and not above else 0.0
	if _behind >= turn_time:
		_behind = 0.0
		set_direction(-direction)
	if above and not shield_broken:
		_brake(delta)
		play_anim("guard_up")
		return
	play_anim("guard")
	var in_front := signf(to.x) == float(direction)
	var dist := absf(to.x)
	if in_front and dist < 34.0 and absf(to.y) < 20.0 and _cooldown <= 0.0 and _t > 0.5:
		_enter(Mode.WINDUP)
		return
	velocity.x = direction * (speed if shield_broken else guard_speed) if in_front and dist > 26.0 and not should_turn() else 0.0


func _enter(m: Mode) -> void:
	if mode == Mode.SLASH:
		_cooldown = attack_every
	mode = m
	_t = 0.0
	_behind = 0.0
	_lost = 0.0
	_alert_mark.visible = m == Mode.RAISE


func _brake(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)


func take_damage(amount: int, from_pos: Vector2) -> void:
	if dead:
		return
	if _covers(from_pos):
		_block(_from_above(from_pos))
		return
	# Golpe limpio: queda aturdido y descubierto un momento.
	_enter(Mode.OPEN)
	super.take_damage(amount, from_pos)


func _from_above(from_pos: Vector2) -> bool:
	var rel := from_pos - global_position
	return rel.y < TOP and absf(rel.x) < 18.0


## true si el escudo está en medio de un golpe que viene de from_pos.
func _covers(from_pos: Vector2) -> bool:
	return is_guarding() and (_from_above(from_pos) or signf(from_pos.x - global_position.x) == float(direction))


## Golpe de mangual: si da en el escudo lo rompe y devuelve true.
func break_shield(from_pos: Vector2) -> bool:
	if dead or not _covers(from_pos):
		return false
	shield_broken = true
	_enter(Mode.OPEN)
	_t = -BROKEN_STUN
	velocity.x = -direction * 90.0
	_sound(CRASH, 1.0)
	var at := global_position + (Vector2(0, -34) if _from_above(from_pos) else Vector2(direction * 11, -14))
	Fx.hit_spark(get_parent(), at)
	for c in [Color(0.75, 0.17, 0.2), Color(0.98, 0.78, 0.31)]:
		Fx.debris(get_parent(), at, c)
	Fx.flash(sprite, Color(2.2, 2.0, 1.6), 0.12)
	return true


## Sin escudo usa los mismos movimientos, con otros dibujos.
func play_anim(anim: String) -> void:
	super.play_anim(BROKEN_ANIMS.get(anim, anim) if shield_broken else anim)


func die() -> void:
	_alert_mark.visible = false
	super.die()


func _block(above: bool) -> void:
	_sound(CLANK, randf_range(0.9, 1.1))
	Fx.hit_spark(get_parent(), global_position + (Vector2(0, -34) if above else Vector2(direction * 13, -14)))
	Fx.flash(sprite, Color(1.6, 1.6, 2.2), 0.08)
	if above:
		# Sai rebota en el escudo sin hacerse daño: puede caer a su espalda.
		_contact_grace = 0.3
		play_anim("guard_up")
		return
	velocity.x = -direction * 40.0
	var sai := get_player() as CharacterBody2D
	if sai and absf(sai.global_position.x - global_position.x) < 40.0:
		sai.velocity.x = direction * 150.0


func _sound(stream: AudioStream, pitch: float) -> void:
	var s := AudioStreamPlayer2D.new()
	s.stream = stream
	s.pitch_scale = pitch
	add_child(s)
	s.play()
	s.finished.connect(s.queue_free)


## Tocarlo por delante hace daño; por la espalda no, para que un dash que lo
## cruza justo no castigue. El pisotón rebota en el escudo si está cubierto.
func _check_player_contact() -> void:
	if _contact_grace > 0.0:
		return
	# Cubierto, Sai rebota en lo alto del escudo, antes de tocar el cuerpo.
	var p := get_player() as CharacterBody2D
	if p and is_guarding() and p.velocity.y > 40.0:
		var rel := p.global_position - global_position
		if absf(rel.x) < 14.0 and rel.y > SHIELD_TOP and rel.y < -12.0:
			_block(true)
			p.bounce()
			return
	for body in hitbox.get_overlapping_bodies():
		if not body.is_in_group("jugador") or not body.has_method("take_hit"):
			continue
		if body.velocity.y > 40.0 and body.global_position.y < global_position.y - 12.0:
			_contact_grace = 0.3
			take_damage(1, body.global_position)
			body.bounce()
		elif signf(body.global_position.x - global_position.x) == float(direction):
			body.take_hit(contact_damage, global_position)
