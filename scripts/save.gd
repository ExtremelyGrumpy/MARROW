extends Node
## Persistent settings + local leaderboard (user://).

const SETTINGS_PATH := "user://marrow_settings.json"
const SCORES_PATH := "user://marrow_scores.json"

var settings := {"player_name": "Gladiator", "tint": 0}
var scores: Array = []

func _ready() -> void:
	if FileAccess.file_exists(SETTINGS_PATH):
		var raw := FileAccess.get_file_as_string(SETTINGS_PATH)
		if raw != "":
			var parsed = JSON.parse_string(raw)
			if typeof(parsed) == TYPE_DICTIONARY:
				settings.merge(parsed, true)
	if FileAccess.file_exists(SCORES_PATH):
		var sraw := FileAccess.get_file_as_string(SCORES_PATH)
		if sraw != "":
			var ps = JSON.parse_string(sraw)
			if typeof(ps) == TYPE_ARRAY:
				scores = ps

func save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(settings))

## Adds a run to the leaderboard; returns its 1-based rank.
func add_score(entry: Dictionary) -> int:
	entry["date"] = Time.get_date_string_from_system()
	scores.append(entry)
	scores.sort_custom(func(a, b): return int(a.get("score", 0)) > int(b.get("score", 0)))
	if scores.size() > 40:
		scores.resize(40)
	var f := FileAccess.open(SCORES_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(scores))
	for i in scores.size():
		if scores[i] == entry:
			return i + 1
	return scores.size()

func top(n: int = 10) -> Array:
	var out := []
	for i in mini(n, scores.size()):
		out.append(scores[i])
	return out
