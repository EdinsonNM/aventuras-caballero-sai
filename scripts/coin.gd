extends Area2D

var collected := false

func _on_body_entered(body):
	if collected:
		return
	collected = true
	GameManager.add_coin()
	$AnimationPlayer.play("pickup")
	#queue_free()
 
