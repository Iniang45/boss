extends CharacterBody2D

var invincible = false
var VieBoss = 100
var angle = 0

signal toucheDawg(nomAttaque)
const SPEED = 300.0

@export var projectile_scene: PackedScene
@onready var spawn_point: Node2D = $Pivot/Spawn
@onready var BossSprite = $Pivot/YlhanSprite
@onready var Slash = $Pivot/SuperSlash
@onready var Audio = $AudioStreamPlayer
@onready var IsGuarding = false 
@onready var anim_tree: AnimationTree = $AnimationTree
@onready var state_machine: AnimationNodeStateMachinePlayback = $AnimationTree.get("parameters/AnimationNodeStateMachine/playback")
@onready var ChargeSound = preload("res://Assets/Ylhan/SoundEffects/Charge.mp3")
@onready var CounterSound = preload("res://Assets/Ylhan/SoundEffects/Hahahah.mp3")
@onready var MoulinetSound = preload("res://Assets/Ylhan/SoundEffects/Moulinet.mp3")
@onready var SlashLSound = preload("res://Assets/Ylhan/SoundEffects/Slash-L.mp3")
@onready var SlashRSound = preload("res://Assets/Ylhan/SoundEffects/Slash-R.mp3")
@onready var DimensioSound = preload("res://Assets/SoundEffects/Slash.mp3")
signal slash_dimensionnel
signal counter_finished
var pause = false 
var multiplicateur_vitesse: float = 1.0
var tween_hit : Tween
var arbre_combos : Dictionary =  {
	"Idle": {
		"walk": 70,
		"multi_slash": 30
	},
	"walk": {
		"Slash_Moulinet": 20,
		"super_slash_R": 40,
		"super_slash_l": 40,
	},
	"super_slash_R": {
		"RESET": 50,
		"super_slash_l": 50
	},
	"super_slash_l": {
		"Slash_Moulinet": 30,
		"guard": 45,
		"super_slash_R": 35
	},
	"Slash_Moulinet": {
		"RESET": 40,
		"slash_dimensionnel" : 60
	},
	"guard": {
		"RESET": 100
	},
	"RESET": {
		"Idle": 100
	},
	"slash_dimensionnel" : {
		"RESET" : 100
	}
}
func _ready():
	anim_tree.active = false
	velocity = Vector2.ZERO
	
	
func start():
	VieBoss = 100
	anim_tree.active = true 
	state_machine.start("Start")
	choisir_prochaine_etape("RESET")
	anim_tree.set("parameters/TimeScale/scale", 1.0)
func _physics_process(_delta):
	var etat_actuel : String = state_machine.get_current_node()
	if etat_actuel == "walk":
		deplacement(_delta)
	else:
		velocity = Vector2.ZERO
	move_and_slide()

func lookAtPlayer(delta: float = -1.0) -> Node2D:
	var joueur = get_tree().get_first_node_in_group("Joueur")
	if joueur == null:
		return null
		
	# Orientation du Pivot vers le joueur avec le décalage de -90°
	var angle_cible = global_position.angle_to_point(joueur.global_position)
	$Pivot.rotation = lerp_angle($Pivot.rotation, angle_cible + deg_to_rad(-90), 15 * delta)
	
	return joueur
func activer_mode_rapide() -> void:
	multiplicateur_vitesse = 1.35
	anim_tree.set("parameters/TimeScale/scale", 1.3)
func deplacement(delta: float) -> void:
	var joueur = lookAtPlayer(delta)
	if joueur == null:
		velocity = Vector2.ZERO
		return
	var direction = global_position.direction_to(joueur.global_position)
	velocity = direction * 150.0 * multiplicateur_vitesse 
func hitMarker(degatsRecus):
	#fonction permettant de gérer lorsque le boss reçoit des dégats,
	VieBoss -= degatsRecus
	# Si le boss était déjà en train de flasher suite au coup précédent, on interrompt le flash
	if tween_hit and tween_hit.is_running():
		tween_hit.kill()
	# Flash rouge immédiat qui revient au blanc rapidement (0.15s)
	$Pivot/YlhanSprite.modulate = Color(6.0, 6.0, 6.0)
	$Pivot/HitSound.play()
	tween_hit = create_tween()
	tween_hit.tween_property($Pivot/YlhanSprite, "modulate", Color.WHITE, 0.15)

func activateGuard(boolean):
	IsGuarding = boolean
func emitCounterSignal():
	counter_finished.emit()
	Audio.stream = CounterSound
	Audio.play(0.7)
func attackLeft():
	Slash.flip_vertical(false)
	if  BossSprite.frame == 3:
		Slash.activerSlash(true)
		Audio.stream = SlashLSound
		Audio.play(1.0)
		
func attackRight():
	Slash.flip_vertical(true)
	if  BossSprite.frame == 3:
		Slash.activerSlash(true)
		Audio.stream = SlashRSound
		Audio.play(1.0)
	
func slashDimensionnel():
	slash_dimensionnel.emit()
func on_multiSlash(body: Node2D) -> void:
	if body.is_in_group("Joueur"):
		print("Touché !")
		toucheDawg.emit("multiSlash")
func multiSlash():
	var proj = projectile_scene.instantiate()
	var dir_x : float = -1.0 if $Pivot.scale.x < 0 else 1.0
	var joueur = get_tree().get_first_node_in_group("Joueur")
	var direction : Vector2 = Vector2(dir_x, 0)
	proj.body_entered.connect(on_multiSlash)

	proj.global_position = spawn_point.global_position
	if joueur != null:
		# Calcule le vecteur normalisé exact entre le point de tir et le joueur
		proj.direction = spawn_point.global_position.direction_to(joueur.global_position)
	else:
		# Sécurité si le joueur n'est pas trouvé
		dir_x = -1.0 if $Pivot.scale.x < 0 else 1.0
		proj.direction = Vector2(dir_x, 0)
	proj.rotation = proj.direction.angle()

	get_parent().add_child(proj)
func tirer_au_sort_pondere(options: Dictionary) -> String:
	var poids_total : float = 0.0
	for poids in options.values():
		poids_total += poids

	var tirage : float = randf() * poids_total
	var cumul : float = 0.0

	for etat in options.keys():
		cumul += options[etat]
		if tirage <= cumul:
			return etat

	return options.keys()[0]
func choisir_prochaine_etape(etat_actuel: String) -> void:
	if arbre_combos.has(etat_actuel):
		var destination = tirer_au_sort_pondere(arbre_combos[etat_actuel])
		state_machine.travel(destination)
func _on_ylhan_sprite_frame_changed():
		match BossSprite.animation : 
			"attack_left": 
				attackLeft()
			"attack_right":
				attackRight()


func _on_animation_tree_animation_finished(anim_name):
	if not pause:
		choisir_prochaine_etape(anim_name)


func _on_super_slash_body_entered(body):
	toucheDawg.emit("Slash")


func _on_slash_moulinet_body_entered(body):
	toucheDawg.emit("Moulinet")


func _on_corps_body_entered(body):
	toucheDawg.emit("corps")
