extends CharacterBody2D
#Définition de plusieurs variables et signaux 
@export var speed = 200 
var screen_size 
var screen_size_change
var direction = "up"
var ComboCount = 0
var peutCombo = false
var peutTp = true 
var health = 100
var invincible = false
var attaqueBase = 100.0
var stopWaitAMinute = false
var knockback_velocity := Vector2.ZERO
signal tp
signal hit
signal bossToucheGL
signal mort
var isDead = false
var limit = Vector2(0,0) 
@onready var moi = $PlayerSprite
@onready var timeCombo = $PlayerSprite/AttackSprite/ComboTimer
@onready var attackTimer = $PlayerSprite/AttackTimer
@onready var tpTimer = $PlayerSprite/TpSprite/TpTimer
@onready var CollisionSlash = $Slash/CollisionSlash
@onready var AreaSlash = $Slash
@onready var moiCollision = $PlayerCollision
@onready var RayDark = $Slash/CollisionSlash/RayCast2D
@onready var vieVerte = $Transition/PlayerHB/HBvide/HB
@onready var vieBleu = $Transition/PlayerHB/HBvide/HB2
@onready var Audio = $AudioStreamPlayer2D
var posX = 0 
var posY = 0
var cooldownAttack = false
func _ready():
	screen_size = get_viewport_rect().size
	screen_size_change = screen_size
	CollisionSlash.disabled = true
	#CalculClamp permet d'empécher le joeuur de sortir de la fenêtre
	RayDark.enabled = false
# Called every frame. 'delta' is the elapsed time since the previous frame.
func _physics_process(delta):
	posY = moi.position.y
	posX = moi.position.x
	#var velocity = Vector2.ZERO # The player's movement vector.
	velocity = Vector2.ZERO
	#Gestion du dash
	if stopWaitAMinute:
		set_process_input(false)
	if Input.is_action_just_pressed("tp") and peutTp:
		peutTp = false
		$PlayerSprite/TpSprite/TpCooldown.start()
		vieBleu.visible = true 
		
		# 1. Effet visuel et canalisation (0.2s de préparation)
		$PlayerSprite.modulate = Color(0, 0, 0.90) 
		await get_tree().create_timer(0.1).timeout
		$PlayerSprite.modulate = Color.WHITE

		# 2. Conversion de la direction
		var dir_vector := Vector2.ZERO
		match direction:
			"up": dir_vector = Vector2.UP
			"down": dir_vector = Vector2.DOWN
			"left": dir_vector = Vector2.LEFT
			"right": dir_vector = Vector2.RIGHT

		# 3. Téléportation sécurisée anti-mur
		var distance := 85.0
		var collision = move_and_collide(dir_vector * distance, true)
		if collision:
			global_position += collision.get_travel()
		else:
			global_position += dir_vector * distance
	#Gestion des déplacements
	if Input.is_action_pressed("move_right"):
		velocity.x += 1
		direction = "right"
	if Input.is_action_pressed("move_left"):
		velocity.x -= 1
		direction = "left"
	if Input.is_action_pressed("move_down"):
		velocity.y += 1
		direction = "down"
	if Input.is_action_pressed("move_up"):
		velocity.y -= 1
		direction = "up"
	#Gestion de l'attaque et du combo 
	if Input.is_action_just_pressed("attack"):
		# On bloque toute action tant que la punition (attackTimer) est en cours
		if attackTimer.is_stopped():
			# 2e coup réussi dans la bonne fenêtre
			if peutCombo and ComboCount == 1:
				$PlayerSprite/AttackSprite2.play("slash_down")
				activationCollisions()
				ComboCount = 0
				timeCombo.stop()
				peutCombo = false
			# 1er coup normal
			elif ComboCount == 0:
				$PlayerSprite/AttackSprite.play("slash_up")
				activationCollisions()
				ComboCount = 1
				timeCombo.start()
			# Appui trop tôt (ComboCount == 1 mais peutCombo == false) -> Punition
			else:
				ComboCount = 0
				timeCombo.stop()
				peutCombo = false
				attackTimer.start()
	#Gestion des animations de déplacement 
	if velocity.x > 0:
		$PlayerSprite.animation = "walk_right"

	elif velocity.x < 0:
		$PlayerSprite.animation = "walk_left"

	elif velocity.y > 0 :
		$PlayerSprite.animation = "walk_down"

	elif velocity.y < 0 : 
		$PlayerSprite.animation = "walk_up"
	else : 
		$PlayerSprite.animation = "idle_down"
		match direction :
			"up":
				$PlayerSprite.animation = "idle_up"
				
				
			"down":
				$PlayerSprite.animation = "idle_down"
			"right":
				$PlayerSprite.animation = "idle_right"
				
			"left":
				$PlayerSprite.animation = "idle_left"
	
	if velocity.length() > 0:
		velocity = velocity.normalized() * speed
		$PlayerSprite.play()
	
	else:
		$PlayerSprite.stop()
	if knockback_velocity.length() > 10.0:
		# Pendant le recul, le knockback prend le dessus sur les contrôles
		velocity = knockback_velocity
	taperEnCourant()
	#Permet au personnage de se déplacer selon la vélocité
	move_and_slide()
	for i in get_slide_collision_count():
		var collision = get_slide_collision(i)
		#print("I collided with ", collision.get_collider().name)

	#position += velocity*delta
	position = position.clamp(limit, screen_size_change)
	#Permet de gérer la punition du joueur lorsqu'il appuie trop souvent sur la touche d'attaque
	if timeCombo.time_left > 0 and timeCombo.time_left < 1:
		peutCombo = true
	else:
		peutCombo = false
		if timeCombo.is_stopped() and attackTimer.is_stopped():
			ComboCount = 0
		
	#Emission du signal hit lorsque le joueur touche un boss avec l'attaque 

	vieBleu.size.x = vieVerte.size.x
	peutTaperAffichage()
func _on_tp_cooldown_timeout():
	peutTp = true
	vieBleu.visible=false 
func activationCollisions():
	$RayCastCD.stop() # <-- Réinitialise le cooldown pour que le 2ème coup du combo puisse toucher
	
	CollisionSlash.disabled = false
	RayDark.enabled = true 		
	RayDark.force_raycast_update()
	
	if RayDark.is_colliding() and RayDark.get_collider().name != "Slash":
		print("touche : ", RayDark.get_collider().name)
		hit.emit()
		$RayCastCD.start()
			
	await get_tree().create_timer(0.3).timeout
	CollisionSlash.disabled = true
	RayDark.enabled = false
func peutTaperAffichage() : 
	if not attackTimer.is_stopped(): 
		$Transition/PlayerHB/PeutPasTaper.visible = true
	else:
		$Transition/PlayerHB/PeutPasTaper.visible = false
func hitMarker(degatsRecus, position_attaquant = Vector2.ZERO):
	#Permet de gérer l'intéraction lorsque le joeuur prend des dégats, il deviant incincible pendant quelques temps et est déplacé en arrière de 100pixels
	print("attention hein")
	if invincible : 
		return 
	Audio.play()
	invincible = true 
	health -= degatsRecus
	var affichage_degats = degatsRecus * 7800 / 100
	vieVerte.size.x -= affichage_degats
	if vieVerte.size.x == 392:
		if not isDead :
			mort.emit()
	var dir_repousse := Vector2.ZERO
	if position_attaquant != Vector2.ZERO:
		dir_repousse = (global_position - position_attaquant).normalized()
	else:
		match direction:
			"up": dir_repousse = Vector2.DOWN
			"down": dir_repousse = Vector2.UP
			"right": dir_repousse = Vector2.LEFT
			"left": dir_repousse = Vector2.RIGHT 	
	knockback_velocity = dir_repousse * 450.0
	var tween_knockback := create_tween()
	tween_knockback.tween_property(self, "knockback_velocity", Vector2.ZERO, 0.15)\
		.set_trans(Tween.TRANS_QUAD)\
		.set_ease(Tween.EASE_OUT)
	var tween_visuel := create_tween().set_loops(5)
	tween_visuel.tween_property($PlayerSprite, "modulate", Color(1, 0.3, 0.3, 0.4), 0.1)
	tween_visuel.tween_property($PlayerSprite, "modulate", Color.WHITE, 0.1)
	await get_tree().create_timer(1.0).timeout
	invincible = false
		#print(vieVerte.size.x)
#Permet d'empécher le joueur de sortir de l'ecran en fonction d'où la caméra se trouve, fonction appelée à chaque fois que la caméra bouge
func calculClamp(cam):
	limit = Vector2(screen_size[0]*(int(cam.position.x/900)),screen_size[1]*(int(cam.position.y)/900)) 
	screen_size_change[0] = screen_size[0] + screen_size[0]*(int(cam.position.x)/600) - 20
	screen_size_change[1] = screen_size[1] + screen_size[1]*(int(cam.position.y)/900) - 20
	print(limit,screen_size_change)
func setup(posAsX, posAsY, rotAs, posAs2X, posAs2Y, rotAs2, posCoX, posCoY, rotCo ) :
	
	AreaSlash.rotation_degrees = rotCo
	AreaSlash.position.x = posX + posCoX 
	AreaSlash.position.y = posY + posCoY
	$PlayerSprite/AttackSprite.rotation_degrees = rotAs
	$PlayerSprite/AttackSprite.position.y = posY + posAsY
	$PlayerSprite/AttackSprite.position.x = posX + posAsX
	$PlayerSprite/AttackSprite2.rotation_degrees =rotAs2
	$PlayerSprite/AttackSprite2.position.x = posX+posAs2X
	$PlayerSprite/AttackSprite2.position.y = posY +posAs2Y
	
func taperEnCourant():
	#Fonction permettant de gérer la position de l'attaque en fonction de la direction vers laquelle le joueur se déplace
	if velocity.x > 0:
		if velocity.y < 0 :
			#print("diag_haut_droit")
			setup(-5,-25,-10,-5,-30,-160,-20,0,-45)
		elif velocity.y > 0 :
			#print("diag_bas_droit")
			setup(0,-20,107,0,-20,295,60,-40,70)
		else:
			#print("droite")
			setup(-10,-20,50,0,-20,-126,-10,-30,0)
	elif velocity.x <0 :
		if velocity.y > 0 :
			#print("diag_bas_gauche") 
			setup(-30,-10,160,-30,-10,17,40,40,142) 
		elif velocity.y < 0 :
			#print("diag_haut_gauche")
			setup(-40,-30,-40,-35,-40,109,-60,30,-100)
		else:
			#print("gauche")
			setup(-35,-5,250,-40,-11,62,0,70,199)
	else:
		if velocity.y < 0 :
			#print("haut")
			setup(-20,-40,-32,-20,-45,165,-40,0,-77)
		elif velocity.y > 0 :
			#print("bas")
			setup(-20,-5,141,-15,0,351,60,20,120)

func pause(pause):
	if pause:
		$PlayerCollision.disabled = true 
		visible = false
	else:
		$PlayerCollision.disabled = false
		visible = true	

func restart(positionX,positionY):
	isDead = false
	pause(false)
	health = 100
	attaqueBase = 100.0
	speed = 200
	ComboCount = 0 
	peutTp = true
	
	

	

