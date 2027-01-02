extends Node
## Estado global del juego (autoload "GameManager"): vidas, monedas,
## niveles, checkpoints, habilidades e historia.

signal coins_changed(value: int)
signal lives_changed(value: int)
signal health_changed(value: int, max_value: int)
signal shield_changed(value: int)
## Cambió el arma en la mano, se compró una o cambiaron las flechas.
signal weapon_changed
## Se ganó una vida extra por juntar monedas.
signal extra_life

const MAX_LIVES := 3
## Cada 50 monedas: +1 vida y el contador vuelve a empezar.
const COINS_PER_LIFE := 50
const LIVES_CAP := 99
## Corazones de Sai dentro de cada vida.
const MAX_HEALTH := 3
## Con pociones se pueden juntar corazones extra hasta aquí.
const HEALTH_CAP := 6
## Corazones azules de escudo (pociones de escudo).
const SHIELD_CAP := 4
## Precios del comerciante.
const BOW_PRICE := 20
const ARROWS_PRICE := 5
const ARROWS_PER_PACK := 5
const FLAIL_PRICE := 35
## Armas de Sai, en el orden en que se cambian.
enum Weapon { SWORD, BOW, FLAIL }
const TITLE_SCENE := "res://scenes/ui/title.tscn"
const STORY_SCENE := "res://scenes/ui/story.tscn"

## Páginas de historia: {"text", "image"} (la imagen es opcional).
## Cada nivel: escena, nombre, historia al terminarlo y habilidad que desbloquea.
## "interlude": tramo entre dos niveles; no lleva número ni da fragmento.
## "no_fragment": nivel con número que tampoco da fragmento.
const LEVELS := [
	{
		"scene": "res://scenes/levels/level_01.tscn",
		"name": "Pradera de Lumen",
		"music": "res://assets/music/time_for_adventure.mp3",
		"ability": "high_jump",
		"story_after": "after_level_01",
	},
	{
		"scene": "res://scenes/levels/level_02.tscn",
		"name": "Bosque Marchito",
		"music": "res://assets/music/bosque_marchito.ogg",
		"ability": "charged_attack",
		"story_after": "after_level_02",
	},
	{
		"scene": "res://scenes/levels/level_03.tscn",
		"name": "Cuevas Púrpura",
		"music": "res://assets/music/cuevas_purpura.ogg",
		"ability": "wall_jump",
		"extra_abilities": ["double_jump"],
		"story_after": "after_level_03",
	},
	{
		"scene": "res://scenes/levels/ride.tscn",
		"name": "Camino al Castillo",
		"music": "res://assets/music/cabalgata.ogg",
		"interlude": true,
	},
	{
		"scene": "res://scenes/levels/level_04.tscn",
		"name": "Castillo de Morgrath",
		"music": "res://assets/music/castillo_morgrath.ogg",
		"boss_music": "res://assets/music/jefe_final.ogg",
		"story_after": "after_level_04",
	},
	{
		"scene": "res://scenes/levels/level_05.tscn",
		"name": "Pradera Dorada",
		"music": "res://assets/music/pradera_dorada.ogg",
		"boss_music": "res://assets/music/robot_gigante.ogg",
		"no_fragment": true,
	},
	{
		"scene": "res://scenes/levels/level_06.tscn",
		"name": "Pueblo de los Tejados",
		"music": "res://assets/music/pueblo_tejados.ogg",
		"boss_music": "res://assets/music/robot_gigante.ogg",
		"no_fragment": true,
	},
	{
		"scene": "res://scenes/levels/level_07.tscn",
		"name": "Techos de la Tormenta",
		"music": "res://assets/music/techos_tormenta.ogg",
		"boss_music": "res://assets/music/dragon_mecanico.ogg",
		"no_fragment": true,
	},
	{
		"scene": "res://scenes/levels/descent.tscn",
		"name": "Bajada a la Fábrica",
		"music": "res://assets/music/bajada_fabrica.ogg",
		"interlude": true,
	},
]
const CREDITS_SCENE := "res://scenes/ui/credits.tscn"

const STORIES := {
	"intro": [
		{"text": "Hace mucho tiempo, el Cristal del Alba protegía el reino de Lumen con su luz.", "image": "res://assets/story/intro_01.png"},
		{"text": "Una noche, Morgrath el Nigromante rompió el cristal en cuatro fragmentos y los escondió por todo el reino.", "image": "res://assets/story/intro_02.png"},
		{"text": "Con su magia oscura despertó a los muertos y corrompió a las criaturas del bosque.", "image": "res://assets/story/intro_03.png"},
		{"text": "Sai, un joven caballero, juró recuperar los fragmentos y devolver la luz a Lumen.", "image": "res://assets/story/intro_04.png"},
		{"text": "Su viaje comienza en la Pradera de Lumen...", "image": "res://assets/story/intro_05.png"},
	],
	"after_level_01": [
		{"text": "¡Sai encontró el primer fragmento del Cristal del Alba!", "image": "res://assets/story/after_01_a.png"},
		{"text": "El fragmento brilla y llena a Sai de energía: ahora salta MÁS ALTO.", "image": "res://assets/story/after_01_b.png"},
		{"text": "Pero el camino sigue hacia el Bosque Marchito, donde los muertos vigilan el segundo fragmento...", "image": "res://assets/story/after_01_c.png"},
		{"text": "¡Adelante, Sai! El Bosque Marchito te espera.", "image": "res://assets/story/after_01_c.png"},
	],
	"after_level_02": [
		{"text": "¡Sai venció al Ent corrupto y la luz volvió al Bosque Marchito!", "image": "res://assets/story/after_02_a.png"},
		{"text": "El segundo fragmento llena su espada de luz: si mantiene el ataque y lo suelta, lanza una ONDA DE LUZ.", "image": "res://assets/story/after_02_b.png"},
		{"text": "Pero Morgrath esconde el tercer fragmento en las Cuevas Púrpura, entre cristales oscuros...", "image": "res://assets/story/after_02_c.png"},
		{"text": "¡Adelante, Sai! Las Cuevas Púrpura te esperan.", "image": "res://assets/story/after_02_c.png"},
	],
	"after_level_03": [
		{"text": "¡Sai derrotó al Gólem Guardián y las cuevas brillan otra vez!", "image": "res://assets/story/after_03_a.png"},
		{"text": "El tercer fragmento le da DOS poderes: DOBLE SALTO, para saltar otra vez en el aire...", "image": "res://assets/story/after_03_b.png"},
		{"text": "...y SALTO DE PARED: pegado a una pared, salta otra vez hacia arriba.", "image": "res://assets/story/after_03_b.png"},
		{"text": "Con tres fragmentos, Sai ve por fin el Castillo de Morgrath, donde se esconde el último...", "image": "res://assets/story/after_03_c.png"},
		{"text": "El camino es largo, pero afuera lo espera Lucero, el caballo más veloz de Lumen. ¡Adelante, Sai!", "image": "res://assets/story/after_03_c.png"},
	],
	"after_level_04": [
		{"text": "¡Sai derrotó a Morgrath el Nigromante! Su magia oscura se deshizo en humo.", "image": "res://assets/story/ending_01.png"},
		{"text": "Sai recuperó el cuarto fragmento. Juntos, los cuatro volvieron a formar el Cristal del Alba.", "image": "res://assets/story/ending_02.png"},
		{"text": "La luz del cristal cubrió todo el reino: la pradera, el bosque y las cuevas volvieron a brillar.", "image": "res://assets/story/ending_03.png"},
		{"text": "Los aldeanos liberados celebraron con flores y fuegos artificiales al valiente caballero.", "image": "res://assets/story/ending_04.png"},
		{"text": "Y así, Sai el caballero trajo de vuelta la luz a Lumen para siempre.", "image": "res://assets/story/ending_04.png"},
		# Da pie al nivel 5, en el otro reino.
		{"text": "Pero en plena fiesta, de la nada, ¡llegó al galope un caballero de otro reino!", "image": "res://assets/story/ending_05.png"},
		{"text": "Traía una carta: \"Valiente Sai, nuestro reino está en peligro. ¡Necesitamos tu ayuda!\"", "image": "res://assets/story/ending_06.png"},
		{"text": "Sai no lo dudó: montó en Lucero y partió con él hacia una nueva aventura...", "image": "res://assets/story/ending_07.png"},
	],
	"game_over": [
		{"text": "Sai ha caído..."},
		{"text": "Pero un verdadero caballero nunca se rinde. ¡Inténtalo de nuevo!"},
	],
}

var lives := MAX_LIVES
var health := MAX_HEALTH
var shield := 0
var coins := 0
## Armas del comerciante: se conservan al morir y al pasar de nivel.
var has_bow := false
var arrows := 0
var has_flail := false
## La que lleva en la mano.
var weapon := Weapon.SWORD
var current_level := 0
var fragments := 0
## El dash se tiene desde el principio; cada fragmento da habilidades nuevas
## (el 3.º da el doble salto y el salto de pared).
const START_ABILITIES := ["dash"]
var abilities := {"double_jump": false, "dash": true, "high_jump": false, "charged_attack": false, "wall_jump": false}
var checkpoint_position = null  # Vector2 o null
## Sai salió caminando del nivel anterior: el siguiente lo recibe caminando.
var walking_in := false
## Cosas del nivel actual que ya pasaron (p. ej. el túnel secreto colapsado).
## Se mantienen al reaparecer en un checkpoint y se borran al cambiar de nivel.
var level_flags := {}

const MUSIC_DB := -6.0
const MUSIC_DEFAULT := "res://assets/music/time_for_adventure.mp3"
const MUSIC_BOSS := "res://assets/music/jefe.ogg"
const MUSIC_VICTORY := "res://assets/music/victoria.ogg"
var music: AudioStreamPlayer  # el que suena ahora
var _music_b: AudioStreamPlayer
var jingle: AudioStreamPlayer
var current_track := ""
var _after_jingle := ""
var _fades := {}

## Canal de audio propio de la música, para poder apagarla desde la pausa.
const MUSIC_BUS := "Musica"
var music_on := true

var _coins_at_level_start := 0
var _lives_at_level_start := MAX_LIVES
var _bow_at_level_start := false
var _arrows_at_level_start := 0
var _flail_at_level_start := false
var _story_key := ""
var _after_story := ""


func _ready() -> void:
	_add_weapon_action()
	# Música global: sigue sonando al morir, recargar o cambiar de escena.
	# Dos reproductores para pasar de una pista a otra con fundido.
	AudioServer.add_bus()
	AudioServer.set_bus_name(AudioServer.bus_count - 1, MUSIC_BUS)
	music = _make_player()
	_music_b = _make_player()
	jingle = _make_player()
	jingle.finished.connect(_on_jingle_finished)


## Cambiar de arma: Q o LB en el mando.
func _add_weapon_action() -> void:
	InputMap.add_action("switch_weapon")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_Q
	InputMap.action_add_event("switch_weapon", key)
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_LEFT_SHOULDER
	InputMap.action_add_event("switch_weapon", pad)


func _make_player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.volume_db = MUSIC_DB
	p.bus = MUSIC_BUS
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(p)
	return p


func set_music_on(on: bool) -> void:
	music_on = on
	AudioServer.set_bus_mute(AudioServer.get_bus_index(MUSIC_BUS), not on)


## Música del título o del nivel actual (al entrar o reaparecer en un nivel
## vuelve la suya, también si se murió peleando con el jefe).
func play_music(track := "") -> void:
	if track == "":
		track = level_music()
	if jingle.playing:
		_after_jingle = track
		return
	play_track(track)


func level_music() -> String:
	return LEVELS[current_level].get("music", MUSIC_DEFAULT)


func boss_music() -> void:
	jingle.stop()
	play_track(LEVELS[current_level].get("boss_music", MUSIC_BOSS), 0.6)


## Jingle de victoria al vencer a un jefe; luego vuelve la música del nivel.
func victory_music() -> void:
	_fade_out(music, 0.4)
	current_track = ""
	jingle.stream = load(MUSIC_VICTORY)
	if "loop" in jingle.stream:
		jingle.stream.loop = false
	jingle.volume_db = MUSIC_DB + 2.0
	jingle.play()
	_after_jingle = level_music()


func _on_jingle_finished() -> void:
	if _after_jingle != "":
		play_track(_after_jingle, 1.5)
		_after_jingle = ""


## Cambia de pista con fundido cruzado; si ya suena esa, no hace nada.
func play_track(path: String, fade := 1.0) -> void:
	if path == current_track and music.playing:
		return
	current_track = path
	var stream: AudioStream = load(path)
	if "loop" in stream:
		stream.loop = true
	var old := music
	music = _music_b
	_music_b = old
	if _fades.has(old):
		_fades[old].kill()
	_fade_out(old, fade)
	music.stream = stream
	if _fades.has(music):
		_fades[music].kill()
	if old.playing and fade > 0.0:
		music.volume_db = -40.0
		var t := create_tween()
		t.tween_property(music, "volume_db", MUSIC_DB, fade)
		_fades[music] = t
	else:
		music.volume_db = MUSIC_DB
	music.play()


func _fade_out(p: AudioStreamPlayer, time: float) -> void:
	if not p.playing:
		return
	if time <= 0.0:
		p.stop()
		return
	var t := create_tween()
	t.tween_property(p, "volume_db", -40.0, time)
	t.tween_callback(p.stop)
	_fades[p] = t


func new_game() -> void:
	lives = MAX_LIVES
	health = MAX_HEALTH
	shield = 0
	coins = 0
	_coins_at_level_start = 0
	_lives_at_level_start = MAX_LIVES
	_bow_at_level_start = false
	_arrows_at_level_start = 0
	_flail_at_level_start = false
	_restore_weapons()
	current_level = 0
	fragments = 0
	for k in abilities.keys():
		abilities[k] = k in START_ABILITIES
	checkpoint_position = null
	level_flags.clear()
	show_story("intro", LEVELS[0].scene)


func has_ability(ability: String) -> bool:
	return abilities.get(ability, false)


func level_name() -> String:
	return LEVELS[current_level].name


## "Nivel 4: Castillo de Morgrath"; los tramos entre niveles, solo el nombre.
func level_title(index := current_level) -> String:
	if LEVELS[index].get("interlude", false):
		return LEVELS[index].name
	var n := 0
	for i in index + 1:
		if not LEVELS[i].get("interlude", false):
			n += 1
	return "Nivel %d: %s" % [n, LEVELS[index].name]


## Vida llena (3 corazones) y sin escudo: al empezar o al perder una vida.
func reset_health() -> void:
	health = MAX_HEALTH
	shield = 0
	health_changed.emit(health, MAX_HEALTH)
	shield_changed.emit(shield)


## Al entrar en un nivel: rellena hasta 3 pero conserva los corazones extra
## y el escudo que se traían.
func refill_health() -> void:
	health = maxi(health, MAX_HEALTH)
	health_changed.emit(health, MAX_HEALTH)
	shield_changed.emit(shield)


## Quita corazones (primero los azules del escudo) y devuelve los rojos que
## quedan.
func damage(amount: int) -> int:
	if shield > 0:
		var used := mini(shield, amount)
		shield -= used
		amount -= used
		shield_changed.emit(shield)
	if amount > 0:
		health = maxi(0, health - amount)
		health_changed.emit(health, MAX_HEALTH)
	return health


## Recupera corazones; con la vida llena suma corazones extra hasta
## HEALTH_CAP. Devuelve false si ya no caben más.
func heal(amount: int) -> bool:
	if health >= HEALTH_CAP:
		return false
	health = mini(HEALTH_CAP, health + amount)
	health_changed.emit(health, MAX_HEALTH)
	return true


## Poción de escudo: corazones azules que se gastan antes que los rojos.
func add_shield(amount: int) -> bool:
	if shield >= SHIELD_CAP:
		return false
	shield = mini(SHIELD_CAP, shield + amount)
	shield_changed.emit(shield)
	return true


func add_coin(amount := 1) -> void:
	coins += amount
	var gained := false
	while coins >= COINS_PER_LIFE:
		coins -= COINS_PER_LIFE
		if lives < LIVES_CAP:
			lives += 1
			gained = true
	coins_changed.emit(coins)
	if gained:
		lives_changed.emit(lives)
		extra_life.emit()
		var snd := AudioStreamPlayer.new()
		snd.stream = preload("res://assets/sounds/power_up.wav")
		snd.volume_db = -2.0
		snd.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(snd)
		snd.finished.connect(snd.queue_free)
		snd.play()


# ====== ARMAS ======

## Compra el arco. Devuelve false si ya lo tiene o no alcanza.
func buy_bow() -> bool:
	if has_bow or not _spend(BOW_PRICE):
		return false
	has_bow = true
	weapon_changed.emit()
	return true


## Compra un paquete de flechas (hace falta el arco).
func buy_arrows() -> bool:
	if not has_bow or not _spend(ARROWS_PRICE):
		return false
	arrows += ARROWS_PER_PACK
	weapon_changed.emit()
	return true


## Compra el mangual. Devuelve false si ya lo tiene o no alcanza.
func buy_flail() -> bool:
	if has_flail or not _spend(FLAIL_PRICE):
		return false
	has_flail = true
	weapon_changed.emit()
	return true


func _spend(price: int) -> bool:
	if coins < price:
		return false
	coins -= price
	coins_changed.emit(coins)
	return true


func use_arrow() -> bool:
	if arrows <= 0:
		return false
	arrows -= 1
	weapon_changed.emit()
	return true


func has_weapon(w: Weapon) -> bool:
	match w:
		Weapon.BOW:
			return has_bow
		Weapon.FLAIL:
			return has_flail
	return true


## Pasa a la siguiente arma que tenga. Solo con la espada no hace nada.
func switch_weapon() -> bool:
	var next := weapon
	while true:
		next = ((next + 1) % Weapon.size()) as Weapon
		if has_weapon(next):
			break
	if next == weapon:
		return false
	equip(next)
	return true


func equip(w: Weapon) -> void:
	weapon = w
	weapon_changed.emit()


## El nivel empieza de cero: las armas y las flechas quedan como al entrar,
## igual que las monedas.
func _restore_weapons() -> void:
	has_bow = _bow_at_level_start
	arrows = _arrows_at_level_start
	has_flail = _flail_at_level_start
	equip(weapon if has_weapon(weapon) else Weapon.SWORD)


## Monedas colocadas en el nivel: una vez recogidas no vuelven al morir.
func coin_taken(id: String) -> bool:
	return level_flags.get("moneda:" + id, false)


func mark_coin(id: String) -> void:
	level_flags["moneda:" + id] = true


func set_checkpoint(pos: Vector2) -> void:
	checkpoint_position = pos


func lose_life() -> void:
	Engine.time_scale = 1
	lives -= 1
	health = MAX_HEALTH
	shield = 0
	# Al morir se conservan las monedas y las vidas ganadas: las monedas ya
	# recogidas del nivel no reaparecen (level_flags), así no se repiten.
	lives_changed.emit(lives)
	if lives <= 0:
		# Fin de partida: el nivel empieza de cero, con sus monedas.
		lives = MAX_LIVES
		coins = _coins_at_level_start
		_lives_at_level_start = MAX_LIVES
		_restore_weapons()
		coins_changed.emit(coins)
		play_music()
		checkpoint_position = null
		level_flags.clear()
		show_story("game_over", LEVELS[current_level].scene)
	else:
		get_tree().reload_current_scene.call_deferred()


## Desde la pausa: el nivel empieza de cero. Las vidas perdidas no vuelven, y
## las ganadas con monedas del nivel tampoco se quedan (las monedas reaparecen).
func restart_level() -> void:
	Engine.time_scale = 1
	coins = _coins_at_level_start
	lives = mini(lives, _lives_at_level_start)
	_restore_weapons()
	checkpoint_position = null
	level_flags.clear()
	reset_health()
	jingle.stop()
	_after_jingle = ""
	get_tree().change_scene_to_file.call_deferred(LEVELS[current_level].scene)


## Desde la pausa: salta a cualquier nivel, con las habilidades y fragmentos
## que Sai tendría al llegar ahí. Lo demás, igual que al reiniciar.
func go_to_level(index: int) -> void:
	for k in abilities.keys():
		abilities[k] = k in START_ABILITIES
	fragments = 0
	for level in LEVELS.slice(0, index):
		_give_rewards(level)
	current_level = index
	restart_level()


## Desde la pausa: abandona la partida (new_game() la empieza de cero).
func quit_to_title() -> void:
	Engine.time_scale = 1
	jingle.stop()
	_after_jingle = ""
	get_tree().change_scene_to_file.call_deferred(TITLE_SCENE)


## Fragmento y habilidades que se ganan al terminar un nivel.
func _give_rewards(level: Dictionary) -> void:
	if not level.get("interlude", false) and not level.get("no_fragment", false):
		fragments += 1
	if level.has("ability"):
		abilities[level.ability] = true
	for a in level.get("extra_abilities", []):
		abilities[a] = true


func complete_level() -> void:
	var level: Dictionary = LEVELS[current_level]
	_give_rewards(level)
	checkpoint_position = null
	level_flags.clear()
	_coins_at_level_start = coins
	_lives_at_level_start = lives
	_bow_at_level_start = has_bow
	_arrows_at_level_start = arrows
	_flail_at_level_start = has_flail
	current_level += 1
	var next := CREDITS_SCENE
	if current_level < LEVELS.size():
		next = LEVELS[current_level].scene
	else:
		# Fin del juego: historia final, créditos y vuelta al título.
		current_level = LEVELS.size() - 1
	show_story(level.get("story_after", ""), next)


func show_story(key: String, then_scene: String) -> void:
	if key == "" or not STORIES.has(key):
		get_tree().change_scene_to_file.call_deferred(then_scene)
		return
	_story_key = key
	_after_story = then_scene
	get_tree().change_scene_to_file.call_deferred(STORY_SCENE)


func story_pages() -> Array:
	return STORIES.get(_story_key, [])


func story_finished() -> void:
	get_tree().change_scene_to_file.call_deferred(_after_story)
