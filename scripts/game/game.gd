extends Control
## Game screen: connects the action panel and the board to the rules and runs the turn loop
## (player action → win check → sprout turn → loss check). What to play comes from
## the App autoload (campaign level, saved game or a level from the editor).

enum Dialog { MENU, LEVEL_WON, GAME_WON, LOST, LEVEL_ERROR }

const DIALOG_MESSAGES := {
	Dialog.MENU: "MSG_MENU",
	Dialog.LEVEL_WON: "MSG_LEVEL_WON",
	Dialog.GAME_WON: "MSG_GAME_WON",
	Dialog.LOST: "MSG_LOST",
	Dialog.LEVEL_ERROR: "MSG_LEVEL_ERROR",
}
const FIRST_LEVEL := 1

@onready var _title: Label = $Title
@onready var _menu_button: Button = $MenuButton
@onready var _board: BoardView = $Board
@onready var _panel: ActionPanel = $ActionPanel
@onready var _kills_label: Label = $KillsLabel
@onready var _turn_label: Label = $TurnLabel
@onready var _total_kills_label: Label = $TotalKillsLabel
@onready var _overlay: Control = $Overlay
@onready var _message: Label = $Overlay/Dialog/Box/Message
@onready var _continue_button: Button = $Overlay/Dialog/Box/ContinueButton
@onready var _save_button: Button = $Overlay/Dialog/Box/SaveButton
@onready var _help_button: Button = $Overlay/Dialog/Box/HelpButton
@onready var _top_ten_button: Button = $Overlay/Dialog/Box/TopTenButton
@onready var _next_button: Button = $Overlay/Dialog/Box/NextButton
@onready var _restart_button: Button = $Overlay/Dialog/Box/RestartButton
@onready var _quit_button: Button = $Overlay/Dialog/Box/QuitButton

var _state: GameState = GameState.new()
## The level as it was at its start, for "play again".
var _start: GameState = null
var _source: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _selected: int = Rules.NONE
var _game_over: bool = false
## True while the turn animations play; input is ignored meanwhile.
var _busy: bool = false
var _dialog: int = Dialog.MENU


func _ready() -> void:
	_rng.randomize()
	_panel.action_selected.connect(_on_action_selected)
	_board.cell_clicked.connect(_on_cell_clicked)
	_menu_button.pressed.connect(_on_menu_pressed)
	_continue_button.pressed.connect(_hide_dialog)
	_save_button.pressed.connect(_on_save_pressed)
	_help_button.pressed.connect(_on_help_pressed)
	_top_ten_button.pressed.connect(_on_top_ten_pressed)
	_next_button.pressed.connect(_on_next_pressed)
	_restart_button.pressed.connect(_on_restart_pressed)
	_quit_button.pressed.connect(_on_quit_pressed)

	var request: Dictionary = App.game_request
	if request.is_empty():
		# Scene started directly from the Godot editor: play the first campaign level.
		var source := Campaign.source_for(FIRST_LEVEL)
		var first := Campaign.load_level(source)
		request = {"state": first, "start": first.duplicate_state() if first != null else null,
			"source": source}
	_source = request["source"]
	_start = request["start"]
	_begin(request["state"])
	if request.get("tutorial", false):
		Settings.set_tutorial_seen()
		_show_tutorial()


func _begin(state: GameState) -> void:
	_busy = false
	_selected = Rules.NONE
	_game_over = false
	_hide_dialog()
	if state == null:
		_state = GameState.new()
		_end_game(Dialog.LEVEL_ERROR)
	else:
		_state = state
	_refresh()


## Number of the played level in its campaign (official or "Moje kampaň"), 0 otherwise.
func _campaign_level() -> int:
	return Campaign.level_number(_source)


func _on_action_selected(action: int) -> void:
	if _busy or _game_over or not Rules.can_use(_state, action):
		return
	_selected = action
	_refresh()


func _on_cell_clicked(cell: Vector2i, cursor: Vector2) -> void:
	if _busy or _game_over or _overlay.visible or _selected == Rules.NONE:
		return
	var before := _state.duplicate_state()
	if Rules.perform(_state, _selected, cell, cursor) == Rules.INVALID:
		return
	_busy = true
	_refresh()
	# Player's action: the fighter walks, or the destroyed sprouts wilt.
	if _state.player != before.player:
		await _board.play_move(before.player)
	else:
		await _board.play_wilt(_emptied_cells(before, _state))
	if Rules.is_won(_state):
		var level := _campaign_level()
		var has_next := level > 0 and Campaign.level_exists(Campaign.next_source(_source, _state))
		_busy = false
		if level > 0 and not has_next:
			# The last level of a campaign: no "play again", straight to Top Ten.
			_game_over = true
			_selected = Rules.NONE
			_refresh()
			_finish_campaign()
			return
		_end_game(Dialog.LEVEL_WON if has_next else Dialog.GAME_WON)
		_refresh()
		return
	# Sprout turn: instant growth, spreading flight, then overcrowded cells wilt.
	var report := TurnReport.new()
	var lost := Rules.sprout_turn(_state, _rng, report)
	await _board.play_spread(report.grown, report.spread_from, report.spread_to)
	await _board.play_wilt(report.overcrowded)
	_busy = false
	if lost:
		_end_game(Dialog.LOST)
	elif not Rules.can_use(_state, _selected):
		_selected = Rules.NONE
	_refresh()


## Cells that had sprouts in `before` and are empty in `after`.
static func _emptied_cells(before: GameState, after: GameState) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for cell in GameState.all_cells():
		if before.get_count(cell) > 0 and after.get_count(cell) == 0:
			result.append(cell)
	return result


func _end_game(dialog: int) -> void:
	_game_over = true
	_selected = Rules.NONE
	_show_dialog(dialog)


func _refresh() -> void:
	var level := _campaign_level()
	if level > 0 and not Campaign.is_my_campaign(_source):
		_title.text = tr("LEVEL_TITLE") % level
	elif _state.level_name.strip_edges() != "":
		_title.text = _state.level_name
	else:
		_title.text = tr("MY_LEVEL_DEFAULT") % level if level > 0 else tr("EDITOR_UNTITLED")
	_kills_label.text = tr("KILLS") % _state.kills
	_turn_label.text = tr("TURN") % _state.turn
	_total_kills_label.visible = Campaign.is_campaign(_source)
	_total_kills_label.text = tr("TOTAL_KILLS") % Campaign.total_kills(_source, _state)
	_board.state = _state
	_board.action = _selected
	_board.interactive = not _game_over and not _busy
	_board.queue_redraw()
	_panel.refresh(_state, _selected, not _game_over)


func _on_menu_pressed() -> void:
	if not _busy:
		_show_dialog(Dialog.MENU)


func _show_dialog(dialog: int) -> void:
	_dialog = dialog
	_message.text = tr(DIALOG_MESSAGES[dialog])
	_continue_button.visible = dialog == Dialog.MENU
	_save_button.visible = dialog == Dialog.MENU
	_help_button.visible = dialog == Dialog.MENU
	_top_ten_button.visible = dialog == Dialog.MENU and Campaign.is_campaign(_source)
	_next_button.visible = dialog == Dialog.LEVEL_WON
	_restart_button.visible = _start != null
	_overlay.visible = true


func _hide_dialog() -> void:
	_overlay.visible = false


func _on_help_pressed() -> void:
	_hide_dialog()
	_show_tutorial()


## The tutorial goes over the whole screen and blocks it until its last "OK".
func _show_tutorial() -> void:
	add_child(Tutorial.new())


func _on_save_pressed() -> void:
	var error := SaveGame.save(_state, _start, _source)
	_message.text = tr("MSG_SAVED") if error == OK else tr("MSG_SAVE_FAILED")


func _on_next_pressed() -> void:
	App.start_campaign(Campaign.next_source(_source, _state))


func _on_restart_pressed() -> void:
	if _start != null:
		_begin(_start.duplicate_state())


func _on_quit_pressed() -> void:
	if _source.get("type") == App.SOURCE_EDITOR:
		App.open_editor()
	elif Campaign.is_campaign(_source) and _dialog != Dialog.LEVEL_ERROR:
		_hide_dialog()
		_finish_campaign()
	else:
		App.go_to_menu()


## End of a campaign playthrough: sign in when the result makes it to Top Ten, show the
## table and go to the main menu. A playthrough finished again only updates its entry.
func _finish_campaign() -> void:
	_busy = true
	_board.interactive = false
	var kind := str(_source.get("type"))
	var entry := TopTen.entry_for(_source, _state, _game_over)
	var table := TopTen.load_table(kind)
	if TopTen.placement(table, entry) > 0 and TopTen.find_run(table, Campaign.run_id(_source)).is_empty():
		entry["name"] = await NameDialog.ask(self)
	var place := TopTen.submit(kind, entry)
	await TopTenView.open(self, kind, place)
	App.go_to_menu()


func _on_top_ten_pressed() -> void:
	_overlay.visible = false
	await TopTenView.open(self, str(_source.get("type")))
	_overlay.visible = true
