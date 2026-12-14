extends "res://Scenes/Boss/main_boss_1.gd"

var tween_barre : Tween
var firstBarreDown = false
# Called when the node enters the scene tree for the first time.
func _ready():
	Cinematiques[0].phase = 2
	moi.invincible = true 
	
	lancementCinematique(Cinematiques[0],"Phase2")
	connectSignals(BossScene)
	connectSignals(moi)
	connectSignals($Node/Camera2D/gameOver)
# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	pass
func perteVieBoss(valeur, phase = 1):
	var affichageDegats = valeur * 2400.0 / 100.0

	# Si le joueur enchaîne deux coups très vite, on termine l'animation précédente
	# pour que le calcul de largeur reste toujours exact
	if tween_barre and tween_barre.is_running():
		tween_barre.custom_step(10.0)

	# Première barre (HB)
	if HB.size.x > 1200.0:
		HB.visible = true
		var cible = max(HB.size.x - affichageDegats, 1200.0)
		animer_barre(HB, cible, cible <= 1200.0)
		if cible <= 1200.0 and not firstBarreDown:
			firstBarreDown = true
			if is_instance_valid(BossScene.boss):
				BossScene.boss.activer_mode_rapide()
				var tween_musique := create_tween()
				tween_musique.tween_property(BossScene.Music, "pitch_scale", 1.10, 0.5)
	# Deuxième barre (HBB) une fois HB vidée
	else:
		HB.visible = false
		var cible = max(HBB.size.x - affichageDegats*1.5, 1188.0)
		animer_barre(HBB, cible, cible <= 1188.0)
		if cible <= 1188.0:
			BossScene.Mort()
func animer_barre(barre: Control, cible: float, masquer_a_la_fin: bool) -> void:
	barre.modulate = Color(2.5, 2.5, 2.5) # Flash blanc sur la barre à l'impact
	tween_barre = create_tween().set_parallel(true)
	tween_barre.tween_property(barre, "size:x", cible, 0.25)\
		.set_trans(Tween.TRANS_CUBIC)\
		.set_ease(Tween.EASE_OUT)
	tween_barre.tween_property(barre, "modulate", Color.WHITE, 0.2)

	if masquer_a_la_fin:
		tween_barre.chain().tween_callback(func(): barre.visible = false)
func _on_player_hit():
	#Fonction s'activant lorsque le joueur touche le boss avec son attaque
	print("omaera")
	if BossScene.boss.IsGuarding:
		print("attaque counter")
		BossScene.boss.state_machine.travel("counter")
		moi.hitMarker(BossScene.attaqueBase, BossScene.boss.position)
		
		return 
	BossScene.boss.hitMarker(moi.attaqueBase/2)
	if not BossScene.mort:
			perteVieBoss(moi.attaqueBase/2)
	


func _on_tile_map_ylhan_2_touche_player(nomAttaque):
	
	if not moi.invincible:
		$Flash.lancer_flash(0.12, 0.45, Color.WHITE)
		$Player/PlayerSprite.modulate = Color(6.0, 6.0, 6.0)
		var tween_joueur := $Player/PlayerSprite.create_tween()
		tween_joueur.tween_property($Player/PlayerSprite, "modulate", Color.WHITE, 0.15)

		# 3. Micro-freeze de 0.05s (le 4e paramètre 'true' ignore le ralenti pour le timer)
		Engine.time_scale = 0.05
		await get_tree().create_timer(0.05, true, false, true).timeout
		Engine.time_scale = 1.0
	moi.hitMarker(BossScene.attaqueBase, BossScene.boss.position)
	if nomAttaque == "SlashDimensionnel":
		BossScene.gameOverText = "you better dodge this or else..."
		mort()
		moi.isDead = true
	


func _on_player_mort():
	mort()
	
