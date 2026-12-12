extends Node
## What lasts between runs (autoload Meta): Tribute, the Temple's upgrades,
## the whales unlocked, the card book, the Daily Dive. Saved as versioned
## JSON, written to a temporary file then renamed.

const PATH := "user://whalelite_meta.json"
const VERSION := 1

var tribute := 0
var upgrades := {}
var whales: Array[String] = ["crowned"]
var whale := "crowned"
## species id -> {"count": int, "shiny": bool}
var book := {}
var daily_done := ""
var runs := 0
var wins := 0
var best_sea := 0
var mouse_sensitivity := 0.003


func _ready() -> void:
	load_save()


func level(id: String) -> int:
	return int(upgrades.get(id, 0))


func note_card(card: Card) -> void:
	if not card.is_fish():
		return
	var entry: Dictionary = book.get(card.species, {"count": 0, "shiny": false})
	entry["count"] = int(entry["count"]) + 1
	entry["shiny"] = bool(entry["shiny"]) or card.shiny
	book[card.species] = entry


func today() -> String:
	var d := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [d["year"], d["month"], d["day"]]


func save() -> void:
	var data := {"version": VERSION, "tribute": tribute, "upgrades": upgrades,
		"whales": Array(whales), "whale": whale, "book": book, "daily_done": daily_done,
		"runs": runs, "wins": wins, "best_sea": best_sea, "mouse": mouse_sensitivity}
	write_json(PATH, data)


func load_save() -> void:
	var data := read_json(PATH)
	if data.is_empty():
		return
	tribute = int(data.get("tribute", 0))
	upgrades = data.get("upgrades", {})
	whales.clear()
	for w in data.get("whales", ["crowned"]):
		whales.append(String(w))
	whale = data.get("whale", "crowned")
	book = data.get("book", {})
	daily_done = data.get("daily_done", "")
	runs = int(data.get("runs", 0))
	wins = int(data.get("wins", 0))
	best_sea = int(data.get("best_sea", 0))
	mouse_sensitivity = float(data.get("mouse", 0.003))


static func write_json(path: String, data: Dictionary) -> void:
	var tmp := path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		push_error("Can't write " + tmp)
		return
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path))


static func read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}
