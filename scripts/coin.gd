extends Area2D

var collected := false
## Identificador de las monedas puestas en el nivel (las que salen de cajas o
## aldeanos no lo tienen).
var coin_id := ""


func _ready() -> void:
	if owner != null and owner != self:
		coin_id = "%s/%s" % [owner.scene_file_path, owner.get_path_to(self)]
		if GameManager.coin_taken(coin_id):
			queue_free()

func _on_body_entered(body):
	if collected:
		return
	collected = true
	if coin_id != "":
		GameManager.mark_coin(coin_id)
	GameManager.add_coin()
	$AnimationPlayer.play("pickup")
	#queue_free()
 
