extends TileMap
var phase = 1
var pause = false 
var mort = false
@onready var boss = $YlhanPhase2
@onready var Music = $MusicPhase2
var tuiles_détruites : Dictionary = {}
const SOURCE_ID_VIDE : int = 1
const COORDS_VIDE_COLLISION : Vector2i = Vector2i(7, 9)
var position_origine : Vector2
@onready var HB = $BossHealthBar/HealthBarBG/HealthBarInterieur/HealthBar
@onready var HBTexte = $BossHealthBar/Label
@onready var HBB = $BossHealthBar/HealthBarBG/HealthBarInterieur/HealthBarBlessure
var gameOverText = "Looks like YOU are FINISHED !!"
@onready var gameOverImage = "res://Assets/Ylhan/GiantBlueSamurai/Faceset.png"
var attaqueBase = 10

signal touchePlayer(nomAttaque)
# Called when the node enters the scene tree for the first time.
func _ready():
	position_origine = position
	HBTexte.text = "Ylhan, La fin de la pause"
	HB.size.x = 24000
	
# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	pass
func Mort():
	boss.visible = false
	boss.pause = true
func restart():
	restaurer_terrain(self,0)
	HBB.size.x = 24000
	HB.size.x = 24000
	boss.position = Vector2 (200,200)
	boss.pause = false
	boss.start()
func secouer(duree : float = 0.2, intensite : float = 8.0) -> void:
	var tween = create_tween()
	for i in range(5):
		var offset = Vector2(
			randf_range(-intensite, intensite),
			randf_range(-intensite, intensite)
		)
		tween.tween_property(self, "position", position_origine + offset, duree / 5.0)
	tween.tween_property(self, "position", position_origine, 0.02)
func faire_flash(duree : float = 0.1) -> void:
	modulate = Color(3.5, 3.5, 3.5, 1.0)
	var tween = create_tween()
	tween.tween_property(self, "modulate", Color.WHITE, duree)
func detruire_et_sauvegarder_tuile(tile_map, layer, coords) :
	var source_actuelle = tile_map.get_cell_source_id(layer, coords)
	var coords_actuelles = tile_map.get_cell_atlas_coords(layer, coords)
	if source_actuelle == -1 or (source_actuelle == SOURCE_ID_VIDE and coords_actuelles == COORDS_VIDE_COLLISION):
		return
	if not tuiles_détruites.has(coords):
		tuiles_détruites[coords] = {
			"source_id": source_actuelle,
			"atlas_coords": coords_actuelles,
			"alternative": tile_map.get_cell_alternative_tile(layer, coords)
		}
	tile_map.set_cell(layer, coords, SOURCE_ID_VIDE, COORDS_VIDE_COLLISION)

func restaurer_terrain(tile_map: TileMap, layer: int = 0) -> void:
	for coords in tuiles_détruites.keys():
		var info = tuiles_détruites[coords]
		tile_map.set_cell(
			layer, 
			coords, 
			info["source_id"], 
			info["atlas_coords"], 
			info["alternative"]
		)
	tuiles_détruites.clear()


func _on_slash_dimensionnel_animation_lancee():
	$Slash_dimensionnel/Node2D/Area2D/Collision.disabled = false
	secouer(0.25, 10.0)
	$Flash.lancer_flash(0.5, 1)
	boss.Audio.stream = boss.DimensioSound
	boss.Audio.play()
	if  $Timer.is_stopped():
		$Timer.start()

func _on_area_2d_body_shape_entered(body_rid, body, body_shape_index, local_shape_index):
	if body == self:
		var coords : Vector2i = get_coords_for_body_rid(body_rid)
		detruire_et_sauvegarder_tuile(self, 0, coords)
	elif body != null and body.is_in_group("Joueur"):
		touchePlayer.emit("SlashDimensionnel")


func _on_ylhan_phase_2_slash_dimensionnel():
	$Slash_dimensionnel.ActivateSlash(true)




func _on_ylhan_phase_2_touche_dawg(nomAttaque):
	touchePlayer.emit(nomAttaque)


func _on_ylhan_phase_2_counter_finished():
	restaurer_terrain(self,0)


func _on_timer_timeout():
	restaurer_terrain(self,0)
