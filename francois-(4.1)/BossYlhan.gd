extends Node
const PHASE_2_SCENE = preload("res://Scenes/Boss/Ylhan/main_boss_phase_2.tscn")
const PHASE_1_SCENE = preload("res://Scenes/Boss/Ylhan/main_boss_2.tscn")
var transition_en_cours: bool = false
var phase1_instance: Node = null
# Called when the node enters the scene tree for the first time.
func _ready():
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	pass


func _on_main_boss_2_phase_2():
	if transition_en_cours:
		return
	transition_en_cours = true

	# 3. Supprime l'instance exacte de la Phase 1
	if is_instance_valid(phase1_instance):
		phase1_instance.queue_free()
		await phase1_instance.tree_exited

	# 4. Instancie et lance la Phase 2
	var phase2 = PHASE_2_SCENE.instantiate()
	add_child(phase2)


func _on_bulle_pressed():
	$StartUI.queue_free()
	phase1_instance = PHASE_1_SCENE.instantiate()
	phase1_instance.phase2.connect(_on_main_boss_2_phase_2)
	add_child(phase1_instance)
