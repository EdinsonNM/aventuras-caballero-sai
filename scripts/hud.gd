extends CanvasLayer

const Heart := preload("res://scripts/ui/heart.gd")
const Style := preload("res://scripts/ui/menu_style.gd")
const ICONS := {
	GameManager.Weapon.SWORD: preload("res://assets/sprites/merchant/icon_sword.png"),
	GameManager.Weapon.BOW: preload("res://assets/sprites/merchant/icon_bow.png"),
	GameManager.Weapon.FLAIL: preload("res://assets/sprites/merchant/icon_flail.png"),
}
const PauseMenu := preload("res://scripts/ui/pause_menu.gd")

@onready var hearts_box: HBoxContainer = $Margin/Box/Hearts
@onready var lives_label: Label = $Margin/Box/Lives
@onready var coins_label: Label = $Margin/Box/Coins
@onready var level_label: Label = $Margin/Box/Level

var hearts: Array = []
var shields: Array = []
## Fila de corazones azules (escudo) justo debajo de los rojos.
var shield_box: HBoxContainer
## Arma en la mano y flechas; se ve desde que se compra una.
var weapon_box: HBoxContainer
var weapon_icon: TextureRect
var weapon_label: Label


func _ready() -> void:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", -6)
	var box := hearts_box.get_parent()
	var idx := hearts_box.get_index()
	box.remove_child(hearts_box)
	col.add_child(hearts_box)
	shield_box = HBoxContainer.new()
	shield_box.add_theme_constant_override("separation", hearts_box.get_theme_constant("separation"))
	col.add_child(shield_box)
	box.add_child(col)
	box.move_child(col, idx)
	for i in GameManager.HEALTH_CAP:
		var h := Heart.new()
		hearts_box.add_child(h)
		hearts.append(h)
	for i in GameManager.SHIELD_CAP:
		var h := Heart.new()
		h.blue = true
		shield_box.add_child(h)
		shields.append(h)
	_build_weapon(box)
	GameManager.weapon_changed.connect(_update_weapon)
	_update_weapon()
	GameManager.shield_changed.connect(_update_shield)
	_update_shield(GameManager.shield)
	GameManager.lives_changed.connect(_update_lives)
	GameManager.coins_changed.connect(_update_coins)
	GameManager.health_changed.connect(_update_health)
	GameManager.extra_life.connect(_on_extra_life)
	_update_lives(GameManager.lives)
	_update_coins(GameManager.coins)
	_update_health(GameManager.health, GameManager.MAX_HEALTH)
	level_label.text = GameManager.level_title()
	add_child(PauseMenu.new())


func _build_weapon(box: Node) -> void:
	weapon_box = HBoxContainer.new()
	weapon_box.add_theme_constant_override("separation", 8)
	box.add_child(weapon_box)
	box.move_child(weapon_box, coins_label.get_index() + 1)
	weapon_icon = TextureRect.new()
	weapon_icon.custom_minimum_size = Vector2(32, 32)
	weapon_icon.stretch_mode = TextureRect.STRETCH_SCALE
	weapon_box.add_child(weapon_icon)
	weapon_label = Style.label(Style.FONT_BOLD, 16, Color.WHITE)
	weapon_box.add_child(weapon_label)


func _update_weapon() -> void:
	weapon_box.visible = GameManager.has_bow or GameManager.has_flail
	weapon_icon.texture = ICONS[GameManager.weapon]
	weapon_label.visible = GameManager.has_bow
	weapon_label.text = "Flechas: %d" % GameManager.arrows
	var empty := GameManager.weapon == GameManager.Weapon.BOW and GameManager.arrows == 0
	weapon_label.modulate = Color(1.0, 0.5, 0.5) if empty else Color.WHITE


func _update_health(value: int, _max_value: int) -> void:
	for i in hearts.size():
		# Siempre se ven los 3 de base; los extra solo mientras se tienen.
		hearts[i].visible = i < maxi(GameManager.MAX_HEALTH, value)
		var was_full: bool = hearts[i].full
		hearts[i].full = i < value
		if was_full != hearts[i].full:
			hearts[i].pop()


func _update_shield(value: int) -> void:
	for i in shields.size():
		var was: bool = shields[i].visible
		shields[i].visible = i < value
		if shields[i].visible and not was:
			shields[i].pop()
	# Sin escudo la fila no ocupa sitio.
	shield_box.visible = value > 0


func _update_lives(value: int) -> void:
	lives_label.text = "x%d" % value


func _update_coins(value: int) -> void:
	coins_label.text = "Monedas: %d" % value


## +1 vida por juntar monedas: el contador de vidas salta y aparece un
## "+1 VIDA" que sube y se desvanece.
func _on_extra_life() -> void:
	lives_label.pivot_offset = lives_label.size / 2.0
	var t := create_tween()
	lives_label.modulate = Color(0.5, 1.6, 0.6)
	t.tween_property(lives_label, "scale", Vector2(1.8, 1.8), 0.12)
	t.tween_property(lives_label, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
	t.tween_property(lives_label, "modulate", Color.WHITE, 0.4)
	var l := Label.new()
	l.text = "+1 VIDA"
	l.add_theme_font_override("font", lives_label.get_theme_font("font"))
	l.add_theme_font_size_override("font_size", 32)
	l.add_theme_color_override("font_color", Color(0.55, 1.0, 0.45))
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.15, 0.05))
	l.add_theme_constant_override("outline_size", 8)
	add_child(l)
	var vp := get_viewport().get_visible_rect().size
	l.position = Vector2(vp.x / 2.0 - l.get_minimum_size().x / 2.0, vp.y * 0.32)
	l.pivot_offset = l.get_minimum_size() / 2.0
	l.scale = Vector2(0.4, 0.4)
	var f := create_tween()
	f.tween_property(l, "scale", Vector2(1.2, 1.2), 0.18).set_trans(Tween.TRANS_BACK)
	f.tween_property(l, "scale", Vector2.ONE, 0.12)
	f.tween_property(l, "position:y", l.position.y - 50.0, 1.2)
	f.parallel().tween_property(l, "modulate:a", 0.0, 1.2).set_delay(0.5)
	f.tween_callback(l.queue_free)
