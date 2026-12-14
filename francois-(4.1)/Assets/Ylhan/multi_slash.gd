extends Area2D

@export var vitesse : float = 600.0
var direction : Vector2 = Vector2.RIGHT

func _ready():
	$sprite.play("slash")
	for i in range(7):
		if not is_inside_tree():
			return
		$AudioStreamPlayer2D.pitch_scale = randf_range(0.85, 1.2)
		$AudioStreamPlayer2D.play()
		await get_tree().create_timer(0.12).timeout
func _physics_process(delta: float) -> void:
	position += direction * vitesse * delta
	

func _on_visible_on_screen_notifier_2d_screen_exited():
	print("il est sorti")
	queue_free()


func _on_audio_stream_player_2d_finished():
	$AudioStreamPlayer2D.play()
