extends Node
## Estado global del juego (autoload "GameManager"): vidas, monedas,
## niveles, checkpoints, habilidades e historia.

signal coins_changed(value: int)
signal lives_changed(value: int)

const MAX_LIVES := 3
const TITLE_SCENE := "res://scenes/ui/title.tscn"
const STORY_SCENE := "res://scenes/ui/story.tscn"

## Cada nivel: escena, nombre, historia al terminarlo y habilidad que desbloquea.
const LEVELS := [
	{
		"scene": "res://scenes/levels/level_01.tscn",
		"name": "Pradera de Lumen",
		"ability": "double_jump",
		"story_after": "after_level_01",
	},
]

const STORIES := {
	"intro": [
		"Hace mucho tiempo, el Cristal del Alba protegía el reino de Lumen con su luz.",
		"Una noche, Morgrath el Nigromante rompió el cristal en cuatro fragmentos y los escondió por todo el reino.",
		"Con su magia oscura despertó a los muertos y corrompió a las criaturas del bosque.",
		"Sai, un joven caballero, juró recuperar los fragmentos y devolver la luz a Lumen.",
		"Su viaje comienza en la Pradera de Lumen...",
	],
	"after_level_01": [
		"¡Sai encontró el primer fragmento del Cristal del Alba!",
		"El fragmento brilla y llena a Sai de energía: ahora puede hacer DOBLE SALTO.",
		"Pero el camino sigue hacia el Bosque Marchito, donde los muertos vigilan el segundo fragmento...",
		"Continuará...",
	],
	"game_over": [
		"Sai ha caído...",
		"Pero un verdadero caballero nunca se rinde. ¡Inténtalo de nuevo!",
	],
}

var lives := MAX_LIVES
var coins := 0
var current_level := 0
var fragments := 0
var abilities := {"double_jump": false, "dash": false, "charged_attack": false}
var checkpoint_position = null  # Vector2 o null

var _coins_at_level_start := 0
var _story_key := ""
var _after_story := ""


func new_game() -> void:
	lives = MAX_LIVES
	coins = 0
	_coins_at_level_start = 0
	current_level = 0
	fragments = 0
	for k in abilities.keys():
		abilities[k] = false
	checkpoint_position = null
	show_story("intro", LEVELS[0].scene)


func has_ability(ability: String) -> bool:
	return abilities.get(ability, false)


func level_name() -> String:
	return LEVELS[current_level].name


func add_coin() -> void:
	coins += 1
	coins_changed.emit(coins)


func set_checkpoint(pos: Vector2) -> void:
	checkpoint_position = pos


func lose_life() -> void:
	Engine.time_scale = 1
	lives -= 1
	# Las monedas del nivel reaparecen al recargar, así que se descuentan.
	coins = _coins_at_level_start
	lives_changed.emit(lives)
	coins_changed.emit(coins)
	if lives <= 0:
		lives = MAX_LIVES
		checkpoint_position = null
		show_story("game_over", LEVELS[current_level].scene)
	else:
		get_tree().reload_current_scene.call_deferred()


func complete_level() -> void:
	var level: Dictionary = LEVELS[current_level]
	fragments += 1
	if level.has("ability"):
		abilities[level.ability] = true
	checkpoint_position = null
	_coins_at_level_start = coins
	current_level += 1
	var next := TITLE_SCENE
	if current_level < LEVELS.size():
		next = LEVELS[current_level].scene
	else:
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
