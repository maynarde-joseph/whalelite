extends RefCounted
class_name FishDB
## Every fish whalelite can use: flew's fish_table.csv (data/), one row a
## fish, kept to those whose model is in game/sea/fish_models/. Copy more
## models in from flew and they join the game.

const TABLE := "res://data/fish_table.csv"
const MODELS := "res://game/sea/fish_models/%s.tscn"
const SERPENT_SIZE := 22.0

static var _all: Array[Dictionary] = []
static var _by_id: Dictionary = {}
static var _meshes: Dictionary = {}


static func all() -> Array[Dictionary]:
	if _all.is_empty():
		_read()
	return _all


static func get_fish(id: String) -> Dictionary:
	if _all.is_empty():
		_read()
	return _by_id.get(id, {})


## The fish of a sea (its region) in one archetype.
static func of(sea: int, archetype: String) -> Array[Dictionary]:
	var region: String = Rules.SEAS[sea]["region"]
	var found: Array[Dictionary] = []
	for fish in all():
		if fish["archetype"] == archetype and region in fish["regions"]:
			found.append(fish)
	return found


## Every species that can drop into packs and events in this sea (or any, at
## -1).
static func pool(sea: int) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for fish in all():
		if fish["role"] == "wreck":
			continue
		if sea < 0 or Rules.SEAS[sea]["region"] in fish["regions"]:
			found.append(fish)
	return found


static func _read() -> void:
	var file := FileAccess.open(TABLE, FileAccess.READ)
	if file == null:
		push_error("No fish table at " + TABLE)
		return
	var header := file.get_csv_line()
	while not file.eof_reached():
		var line := file.get_csv_line()
		if line.size() < header.size():
			continue
		var row := {}
		for i in header.size():
			row[header[i]] = line[i]
		var model: String = row["model"]
		if model == "" or not ResourceLoader.exists(MODELS % model):
			continue
		var archetype: String = row["scene"]
		var size := float(row["size"]) if row["size"] != "" else SERPENT_SIZE
		var value := float(row["value"])
		var fish := {
			"id": row["id"], "name": row["name"], "role": row["role"],
			"regions": Array(row["regions"].split(" ", false)), "size": size,
			"value": value, "archetype": archetype, "model": model,
			"tier": Rules.tier_of(value),
		}
		_all.append(fish)
		_by_id[fish["id"]] = fish


## The model scene of a fish (its FishModel: animated, a metre long).
static func model_scene(model: String) -> PackedScene:
	return load(MODELS % model)


## The model as one mesh and its place in the model (for MultiMesh drawing
## and spirits): {"mesh": Mesh, "transform": Transform3D}.
static func mesh_of(model: String) -> Dictionary:
	if _meshes.has(model):
		return _meshes[model]
	var root: Node3D = model_scene(model).instantiate()
	var found := {}
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var instance := node as MeshInstance3D
		if instance.mesh == null:
			continue
		var t := instance.transform
		var parent := instance.get_parent()
		while parent != null and parent != root:
			if parent is Node3D:
				t = (parent as Node3D).transform * t
			parent = parent.get_parent()
		found = {"mesh": instance.mesh, "transform": t}
		break
	root.free()
	_meshes[model] = found
	return found


## How long the model is as it stands (m), nose to tail.
static func model_length(model: String) -> float:
	var m := mesh_of(model)
	if m.is_empty():
		return 1.0
	var aabb: AABB = (m["mesh"] as Mesh).get_aabb()
	var t: Transform3D = m["transform"]
	return maxf(0.1, absf(aabb.size.z * t.basis.get_scale().z))


## The model, animated, scaled to be this long (m), facing -Z.
static func make_model(model: String, length: float) -> Node3D:
	var node: Node3D = model_scene(model).instantiate()
	node.scale = Vector3.ONE * (length / model_length(model))
	return node
