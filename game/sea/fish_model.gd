@tool
extends Node3D
class_name FishModel
## The look of a catch: one of the fish pack's fish (the model in here),
## tinted and swimming. Change its colours here (they show in the editor
## too); its size is the model's scale.
##
## The pack's fish have their parts as materials: Top/Body take
## [member top_color], Bottom/Front/Stripes [member bottom_color], and
## Fins/Outline [member fin_color].

@export var top_color := Color(0.6, 0.65, 0.7):
	set(value):
		top_color = value
		_tint()
@export var bottom_color := Color(0.9, 0.9, 0.9):
	set(value):
		bottom_color = value
		_tint()
@export var fin_color := Color(0.5, 0.55, 0.6):
	set(value):
		fin_color = value
		_tint()
## A faint glow of the top colour (for fish that shine: the ghost shark).
@export var glow := 0.0:
	set(value):
		glow = value
		_tint()
## How fast it swims (its swim animation's speed), and the animation it
## swims with (the model's first if it hasn't one by that name).
@export var swim_speed := 1.0
@export var swim_animation := "Swim"

const PARTS := {"Top": "top", "Body": "top", "Bottom": "bottom", "Front": "bottom", "Stripes": "bottom",
	"Fins": "fin", "Outline": "fin"}

func _ready() -> void:
	_tint()
	if not Engine.is_editor_hint():
		_swim()

func _tint() -> void:
	if not is_inside_tree():
		return
	var colors := {"top": top_color, "bottom": bottom_color, "fin": fin_color}
	for mesh_instance in find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = mesh_instance.mesh
		if not mesh:
			continue
		for surface in mesh.get_surface_count():
			var source := mesh.surface_get_material(surface)
			var part: String = PARTS.get(source.resource_name if source else "", "")
			if part == "":
				continue
			var material := StandardMaterial3D.new()
			material.albedo_color = colors[part]
			material.roughness = 0.8
			if glow > 0.0 and part == "top":
				material.emission_enabled = true
				material.emission = colors[part]
				material.emission_energy_multiplier = glow
			mesh_instance.set_surface_override_material(surface, material)

## Its swim, looping, from a random point (so a school doesn't swim in step).
func _swim() -> void:
	for player in find_children("*", "AnimationPlayer", true, false):
		var names: PackedStringArray = player.get_animation_list()
		if names.is_empty():
			continue
		var swim: String = swim_animation if player.has_animation(swim_animation) else names[0]
		var animation: Animation = player.get_animation(swim)
		animation.loop_mode = Animation.LOOP_LINEAR
		player.play(swim)
		player.speed_scale = swim_speed
		player.seek(randf() * animation.length, true)
