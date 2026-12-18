class_name TopTen
extends RefCounted
## Top Ten tables (GAME_DESIGN.md, chapter 8): one for each campaign, stored in
## `user://top_ten.json` as {"campaign": [entry, ...], "my_campaign": [...]}.
## Entry: {"name", "level", "levels", "turns", "points", "run", "time"}; "levels" is the
## number of levels of "Moje kampaň" when written (0 for the official campaign).
## Order: more points first, then fewer turns, then the older entry.
## One playthrough (run) has one entry at most; finishing it again updates the entry.

const PATH := "user://top_ten.json"
const SIZE := 10
const NAME_LENGTH := 6


## Entry for the result of a playthrough; the name is filled in later.
static func entry_for(source: Dictionary, state: GameState, finished: bool) -> Dictionary:
	return {
		"name": "",
		"level": Campaign.level_number(source),
		"levels": Campaign.level_count(source) if Campaign.is_my_campaign(source) else 0,
		"turns": Campaign.total_turns(source, state, finished),
		"points": Campaign.total_kills(source, state),
		"run": Campaign.run_id(source),
		"time": int(Time.get_unix_time_from_system()),
	}


## Sorted entries of the table `kind` (a campaign source type).
static func load_table(kind: String, path: String = PATH) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var entries: Variant = LevelLoader.read_json(path).get(kind, [])
	if entries is Array:
		for entry: Variant in entries:
			if entry is Dictionary:
				result.append(entry)
	result.sort_custom(is_before)
	return result


static func is_before(a: Dictionary, b: Dictionary) -> bool:
	if int(a.get("points", 0)) != int(b.get("points", 0)):
		return int(a.get("points", 0)) > int(b.get("points", 0))
	if int(a.get("turns", 0)) != int(b.get("turns", 0)):
		return int(a.get("turns", 0)) < int(b.get("turns", 0))
	return int(a.get("time", 0)) < int(b.get("time", 0))


## The entry of the same playthrough already in the table, or {}.
static func find_run(table: Array[Dictionary], run: String) -> Dictionary:
	if run == "":
		return {}
	for entry in table:
		if str(entry.get("run", "")) == run:
			return entry
	return {}


## Place (1..SIZE) the entry would get, 0 when it does not make it (0 points never do).
static func placement(table: Array[Dictionary], entry: Dictionary) -> int:
	if int(entry.get("points", 0)) <= 0:
		return 0
	var others := table.duplicate()
	var old := find_run(table, str(entry.get("run", "")))
	if not old.is_empty():
		others.erase(old)
		entry = entry.duplicate()
		entry["time"] = old.get("time", entry.get("time", 0))
	var place := 1
	for other: Dictionary in others:
		if is_before(other, entry):
			place += 1
	return place if place <= SIZE else 0


## Writes the entry into the table `kind` (replacing the entry of the same playthrough,
## whose name and time it keeps). Returns its place, 0 when it did not make it.
static func submit(kind: String, entry: Dictionary, path: String = PATH) -> int:
	var table := load_table(kind, path)
	var place := placement(table, entry)
	if place == 0:
		return 0
	entry = entry.duplicate()
	var old := find_run(table, str(entry.get("run", "")))
	if not old.is_empty():
		table.erase(old)
		entry["time"] = old.get("time", entry.get("time", 0))
		if str(entry.get("name", "")) == "":
			entry["name"] = old.get("name", "")
	entry["name"] = clean_name(str(entry.get("name", "")))
	table.append(entry)
	table.sort_custom(is_before)
	table.resize(mini(table.size(), SIZE))
	var data := LevelLoader.read_json(path)
	data[kind] = table
	if LevelLoader.write_json(path, data) != OK:
		return 0
	return table.find(entry) + 1


static func clean_name(player_name: String) -> String:
	return player_name.strip_edges().left(NAME_LENGTH)


static func has_entries(kind: String, path: String = PATH) -> bool:
	return not load_table(kind, path).is_empty()
