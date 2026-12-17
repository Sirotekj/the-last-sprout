class_name MyCampaign
extends RefCounted
## "Moje kampaň": the player's own levels made in the editor (GAME_DESIGN.md, chapter 10).
## Level files live in `user://levels/`, their order in `user://my_campaign.json`
## ({"levels": ["file.json", ...]}). Files missing from the order (e.g. own levels from an
## older version) go to the end by file name; entries without a file are skipped.
## Levels are numbered from 1 in that order.

const DIR := LevelLoader.CUSTOM_DIR
const INDEX_PATH := "user://my_campaign.json"


## Paths of all levels in campaign order.
static func paths(dir: String = DIR, index: String = INDEX_PATH) -> Array[String]:
	var existing := LevelLoader.list_custom(dir)
	var result: Array[String] = []
	var listed: Variant = LevelLoader.read_json(index).get("levels", [])
	if listed is Array:
		for file: Variant in listed:
			var path := dir.path_join(str(file))
			if existing.has(path) and not result.has(path):
				result.append(path)
	for path in existing:
		if not result.has(path):
			result.append(path)
	return result


static func count(dir: String = DIR, index: String = INDEX_PATH) -> int:
	return paths(dir, index).size()


## Path of level `number` (from 1), "" when there is no such level.
static func level_path(number: int, dir: String = DIR, index: String = INDEX_PATH) -> String:
	var list := paths(dir, index)
	return list[number - 1] if number >= 1 and number <= list.size() else ""


static func level_exists(number: int, dir: String = DIR, index: String = INDEX_PATH) -> bool:
	return level_path(number, dir, index) != ""


static func load_level(number: int, dir: String = DIR, index: String = INDEX_PATH) -> GameState:
	var path := level_path(number, dir, index)
	return LevelLoader.load_from_path(path) if path != "" else null


## Position (from 1) of the level stored in `path`, 0 when it is not in the campaign.
static func number_of(path: String, dir: String = DIR, index: String = INDEX_PATH) -> int:
	return paths(dir, index).find(path) + 1


## Adds a new level at the end. Returns its path, or "" on error.
static func add(data: Dictionary, dir: String = DIR, index: String = INDEX_PATH) -> String:
	var order := paths(dir, index)
	var path := LevelLoader.save_custom(data, "", dir)
	if path == "":
		return ""
	order.erase(path)
	order.append(path)
	return path if _write_order(order, index) == OK else ""


## Overwrites the level stored in `path` (its place in the order stays).
static func update(path: String, data: Dictionary, dir: String = DIR, index: String = INDEX_PATH) -> String:
	var order := paths(dir, index)
	var saved := LevelLoader.save_custom(data, path, dir)
	if saved == "":
		return ""
	if not order.has(saved):
		order.append(saved)
	return saved if _write_order(order, index) == OK else ""


## Deletes the level file; the following levels move up by one.
static func remove(path: String, dir: String = DIR, index: String = INDEX_PATH) -> Error:
	var order := paths(dir, index)
	order.erase(path)
	if FileAccess.file_exists(path):
		var error := DirAccess.remove_absolute(path)
		if error != OK:
			return error
	return _write_order(order, index)


static func _write_order(order: Array[String], index: String) -> Error:
	var files: Array[String] = []
	for path in order:
		files.append(path.get_file())
	return LevelLoader.write_json(index, {"levels": files})
