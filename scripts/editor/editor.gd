extends Control
## Level editor screen (GAME_DESIGN.md, chapter 11): makes the levels of "Moje kampaň".
## The edited level lives in App.editor_state, so it survives trying it out in the game
## screen; App.editor_saved_data is the level as last saved or opened (unsaved changes).

enum Tool { FIGHTER, SPROUT, ERASER }

const LIST_ROW_HEIGHT := 44.0
const LIST_FONT_SIZE := 18
const LIST_BUTTON_WIDTH := 96.0

@onready var _board: BoardView = $Board
@onready var _menu_button: Button = $MenuButton
@onready var _level_picker: Button = $Panel/LevelPicker
@onready var _fighter_tool: Button = $Panel/Tools/FighterTool
@onready var _sprout_tool: Button = $Panel/Tools/SproutTool
@onready var _eraser_tool: Button = $Panel/Tools/EraserTool
@onready var _count_value: Label = $Panel/CountRow/Value
@onready var _count_minus: Button = $Panel/CountRow/Minus
@onready var _count_plus: Button = $Panel/CountRow/Plus
@onready var _ammo_rows: Dictionary = {
	GameState.AMMO_MACHINE_GUN: $Panel/MachineGunRow,
	GameState.AMMO_FLAMETHROWER: $Panel/FlamethrowerRow,
	GameState.AMMO_GRENADE: $Panel/GrenadeRow,
}
@onready var _name_edit: LineEdit = $Panel/NameEdit
@onready var _new_button: Button = $Panel/Buttons/NewButton
@onready var _save_button: Button = $Panel/Buttons/SaveButton
@onready var _play_button: Button = $Panel/PlayButton
@onready var _status: Label = $Panel/Status
@onready var _overlay: Control = $Overlay
@onready var _level_list: VBoxContainer = $Overlay/Dialog/Box/Scroll/LevelList
@onready var _cancel_button: Button = $Overlay/Dialog/Box/CancelButton

var _state: GameState
var _tool: int = Tool.SPROUT
var _count: int = 1


func _ready() -> void:
	if App.editor_state == null:
		_reset_to_new_level()
	_state = App.editor_state

	_level_picker.pressed.connect(_open_level_list)
	_fighter_tool.pressed.connect(_select_tool.bind(Tool.FIGHTER))
	_sprout_tool.pressed.connect(_select_tool.bind(Tool.SPROUT))
	_eraser_tool.pressed.connect(_select_tool.bind(Tool.ERASER))
	_count_minus.pressed.connect(_change_count.bind(-1))
	_count_plus.pressed.connect(_change_count.bind(1))
	for key: String in _ammo_rows:
		var row: Control = _ammo_rows[key]
		row.get_node("Minus").pressed.connect(_change_ammo.bind(key, -1))
		row.get_node("Plus").pressed.connect(_change_ammo.bind(key, 1))
	_name_edit.text = _state.level_name
	_name_edit.text_changed.connect(_on_name_changed)
	_board.cell_clicked.connect(_on_cell_clicked)
	_board.cell_right_clicked.connect(_on_cell_right_clicked)
	_menu_button.pressed.connect(_on_menu_pressed)
	_new_button.pressed.connect(_on_new_pressed)
	_save_button.pressed.connect(_on_save_pressed)
	_play_button.pressed.connect(_on_play_pressed)
	_cancel_button.pressed.connect(_overlay.hide)
	_overlay.hide()
	_set_status("")
	_refresh()


func _reset_to_new_level() -> void:
	App.editor_state = EditorRules.new_level()
	App.editor_custom_path = ""
	App.editor_saved_data = App.editor_state.to_level_dict()


## Clears the editor for a new level: empty board, no name, count 1, no ammo.
func _start_new_level() -> void:
	_reset_to_new_level()
	_state = App.editor_state
	_name_edit.text = ""
	_count = 1


func _open_level(state: GameState, path: String) -> void:
	App.editor_state = state
	App.editor_custom_path = path
	App.editor_saved_data = state.to_level_dict()
	_state = state
	_name_edit.text = state.level_name


func _refresh() -> void:
	_board.state = _state
	_board.action = Rules.NONE
	_board.interactive = true
	_board.queue_redraw()
	_fighter_tool.set_pressed_no_signal(_tool == Tool.FIGHTER)
	_sprout_tool.set_pressed_no_signal(_tool == Tool.SPROUT)
	_eraser_tool.set_pressed_no_signal(_tool == Tool.ERASER)
	_count_value.text = str(_count)
	for key: String in _ammo_rows:
		var row: Control = _ammo_rows[key]
		var value: Label = row.get_node("Value")
		value.text = str(_state.get_ammo(key))
	_refresh_picker()


## The picker shows the open level ("3. Name", or "Nový level" when not saved yet).
func _refresh_picker() -> void:
	var number := MyCampaign.number_of(App.editor_custom_path) if App.editor_custom_path != "" else 0
	if number > 0:
		var level_name := _state.level_name.strip_edges()
		if level_name == "":
			level_name = tr("MY_LEVEL_DEFAULT") % number
		_level_picker.text = tr("EDITOR_PICK_ITEM") % [number, level_name]
	else:
		_level_picker.text = tr("EDITOR_NEW_LEVEL")
	_level_picker.disabled = MyCampaign.count() == 0


func _set_status(text: String) -> void:
	_status.text = text


func _has_unsaved_changes() -> bool:
	return JSON.stringify(_state.to_level_dict()) != JSON.stringify(App.editor_saved_data)


## Asks before throwing away unsaved changes; true when it is fine to go on.
func _confirm_discard() -> bool:
	if not _has_unsaved_changes():
		return true
	return await ConfirmDialog.ask(self, tr("EDITOR_CONFIRM_DISCARD"))


## Warnings added to a question about changing "Moje kampaň": its Top Ten has results,
## or the change deletes a saved game of it. "" when there is nothing to warn about.
func _change_warnings() -> String:
	var text := ""
	if TopTen.has_entries(Campaign.MY_TYPE):
		text += "\n" + tr("EDITOR_TOP_TEN_WARNING")
	if SaveGame.is_my_campaign():
		text += "\n" + tr("EDITOR_SAVE_GAME_WARNING")
	return text


func _select_tool(tool: int) -> void:
	_tool = tool
	_refresh()


func _change_count(delta: int) -> void:
	_count = clampi(_count + delta, 1, GameState.MAX_COUNT)
	_tool = Tool.SPROUT
	_refresh()


func _change_ammo(key: String, delta: int) -> void:
	EditorRules.set_ammo(_state, key, _state.get_ammo(key) + delta)
	_refresh()


func _on_name_changed(text: String) -> void:
	_state.level_name = text
	_refresh_picker()


func _on_cell_clicked(cell: Vector2i, _cursor: Vector2) -> void:
	match _tool:
		Tool.FIGHTER:
			EditorRules.place_player(_state, cell)
		Tool.SPROUT:
			EditorRules.place_sprouts(_state, cell, _count)
		Tool.ERASER:
			EditorRules.erase(_state, cell)
	_refresh()


func _on_cell_right_clicked(cell: Vector2i) -> void:
	EditorRules.erase(_state, cell)
	_refresh()


func _on_menu_pressed() -> void:
	if not await _confirm_discard():
		return
	if _has_unsaved_changes():
		# The changes are thrown away: the editor opens a new level next time.
		App.editor_state = null
	App.go_to_menu()


func _on_new_pressed() -> void:
	if not await _confirm_discard():
		return
	_start_new_level()
	_set_status("")
	_refresh()


func _on_save_pressed() -> void:
	var error := EditorRules.check(_state, false)
	if error != "":
		_set_status(tr(error))
		return
	var deletes_game := SaveGame.is_my_campaign()
	var warnings := _change_warnings()
	if warnings != "" and not await ConfirmDialog.ask(self, tr("EDITOR_CONFIRM_SAVE") + warnings):
		return
	var path := App.editor_custom_path
	var number := MyCampaign.number_of(path) if path != "" else 0
	if number == 0:
		path = ""
		number = MyCampaign.count() + 1
	if _name_edit.text.strip_edges() == "":
		_name_edit.text = tr("MY_LEVEL_DEFAULT") % number
	_state.level_name = _name_edit.text.strip_edges()
	var data := _state.to_level_dict()
	path = MyCampaign.add(data) if path == "" else MyCampaign.update(path, data)
	if path == "":
		_set_status(tr("EDITOR_ERR_WRITE"))
		return
	if deletes_game:
		SaveGame.delete()
	_set_status(tr("EDITOR_SAVED") % _state.level_name)
	# After saving, the editor always starts a new level.
	_start_new_level()
	_refresh()


func _on_play_pressed() -> void:
	var error := EditorRules.check(_state, false)
	if error != "":
		_set_status(tr(error))
		return
	App.play_from_editor(_state)


func _open_level_list() -> void:
	for child in _level_list.get_children():
		child.queue_free()
	var paths := MyCampaign.paths()
	for i in paths.size():
		_level_list.add_child(_level_row(i + 1, paths[i]))
	if paths.is_empty():
		var empty := Label.new()
		empty.text = "EDITOR_NO_LEVELS"
		_level_list.add_child(empty)
	_overlay.show()


## One row of the level list: "N. name" with "Upravit" and "Smazat".
func _level_row(number: int, path: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var label := Label.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.text = tr("EDITOR_PICK_ITEM") % [number, _level_name(path, number)]
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.add_theme_font_size_override("font_size", LIST_FONT_SIZE)
	row.add_child(label)
	row.add_child(_list_button("BTN_EDIT", _on_edit_pressed.bind(path)))
	row.add_child(_list_button("BTN_DELETE", _on_delete_pressed.bind(path, number)))
	return row


func _list_button(key: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = key
	button.theme_type_variation = &"SmallButton"
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(LIST_BUTTON_WIDTH, LIST_ROW_HEIGHT)
	button.add_theme_font_size_override("font_size", LIST_FONT_SIZE - 1)
	button.pressed.connect(action)
	return button


func _level_name(path: String, number: int) -> String:
	var level_name := LevelLoader.read_name(path).strip_edges()
	return level_name if level_name != "" else tr("MY_LEVEL_DEFAULT") % number


func _on_edit_pressed(path: String) -> void:
	if not await _confirm_discard():
		return
	_overlay.hide()
	var loaded := LevelLoader.load_from_path(path)
	if loaded == null:
		_set_status(tr("EDITOR_ERR_INVALID"))
		return
	_open_level(loaded, path)
	_set_status(tr("EDITOR_LOADED") % loaded.level_name)
	_refresh()


func _on_delete_pressed(path: String, number: int) -> void:
	var level_name := _level_name(path, number)
	var question := tr("EDITOR_CONFIRM_DELETE") % level_name + _change_warnings()
	if not await ConfirmDialog.ask(self, question):
		return
	var deletes_game := SaveGame.is_my_campaign()
	if MyCampaign.remove(path) != OK:
		_set_status(tr("EDITOR_ERR_DELETE"))
		return
	if deletes_game:
		SaveGame.delete()
	_set_status(tr("EDITOR_DELETED") % level_name)
	if path == App.editor_custom_path:
		# The open level is gone: switch to a new, empty level.
		_start_new_level()
	_refresh()
	if MyCampaign.count() == 0:
		_overlay.hide()
	else:
		_open_level_list()
