class_name Settings
extends RefCounted
## Program settings kept between runs (GAME_DESIGN.md, chapter 9): `user://settings.json`.
## For now only whether the tutorial was already shown.

const PATH := "user://settings.json"
const TUTORIAL_SEEN_KEY := "tutorial_seen"


static func tutorial_seen(path: String = PATH) -> bool:
	return bool(LevelLoader.read_json(path).get(TUTORIAL_SEEN_KEY, false))


static func set_tutorial_seen(path: String = PATH) -> Error:
	var data := LevelLoader.read_json(path)
	data[TUTORIAL_SEEN_KEY] = true
	return LevelLoader.write_json(path, data)
