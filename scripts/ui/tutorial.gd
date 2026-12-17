class_name Tutorial
extends Control
## The tutorial (GAME_DESIGN.md, chapter 8): 8 modal windows over a dimmed screen, each with
## a text, a framed picture or looping animation and an "OK" button to go on.
## Pictures are drawn by BoardView and ActionPanel, so they match the game.
## Add it to a themed screen; it emits `finished` and frees itself after the last window.

signal finished

const STEP_COUNT := 8
const TEXT_KEY := "TUTORIAL_%d"
const DIM_COLOR := Color(0, 0, 0, 0.65)
const TEXT_WIDTH := 470.0
const TEXT_FONT_SIZE := 20
const BUTTON_SIZE := Vector2(220, 50)
const BUTTON_FONT_SIZE := 20
const SCORE_FONT_SIZE := 24
const SCORE_MARGIN := 12
const CARDS_WIDTH := 256.0
## Example ammo shown on the weapon cards (step 4).
const EXAMPLE_AMMO := {
	GameState.AMMO_MACHINE_GUN: 12,
	GameState.AMMO_FLAMETHROWER: 8,
	GameState.AMMO_GRENADE: 6,
}
## Looping animations: pauses and the cross-fade between repeats, in seconds.
const HOLD_TIME := 0.9
const END_HOLD_TIME := 1.2
const FADE_TIME := 0.4

var _step: int = 0
var _text: Label
var _picture_holder: InkFrame
## Bumped on every step so loops of the previous picture stop.
var _generation: int = 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var dim := ColorRect.new()
	dim.color = DIM_COLOR
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var window := PanelContainer.new()
	center.add_child(window)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	window.add_child(box)

	_text = Label.new()
	_text.custom_minimum_size = Vector2(TEXT_WIDTH, 0)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.add_theme_font_size_override("font_size", TEXT_FONT_SIZE)
	box.add_child(_text)

	_picture_holder = InkFrame.new()
	_picture_holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(_picture_holder)

	var ok := Button.new()
	ok.text = "BTN_OK"
	ok.custom_minimum_size = BUTTON_SIZE
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok.focus_mode = Control.FOCUS_NONE
	ok.add_theme_font_size_override("font_size", BUTTON_FONT_SIZE)
	ok.pressed.connect(_on_ok_pressed)
	box.add_child(ok)

	_show_step(0)


func _on_ok_pressed() -> void:
	if _step + 1 < STEP_COUNT:
		_show_step(_step + 1)
		return
	_generation += 1
	finished.emit()
	queue_free()


func _show_step(step: int) -> void:
	_step = step
	_generation += 1
	_text.text = TEXT_KEY % (step + 1)
	for child in _picture_holder.get_children():
		child.queue_free()
	match step:
		0: _picture_holder.add_child(_board(_world_state(), Rect2i(0, 0, 9, 9), 30.0))
		1: _picture_holder.add_child(_board(_single_state(true), Rect2i(4, 4, 1, 1), 110.0, false))
		2: _picture_holder.add_child(_cards([Rules.Action.MOVE]))
		3: _picture_holder.add_child(_cards([Rules.Action.PISTOL, Rules.Action.MACHINE_GUN,
			Rules.Action.FLAMETHROWER, Rules.Action.GRENADE]))
		4: _picture_holder.add_child(_board(_single_state(false), Rect2i(4, 4, 1, 1), 110.0, false))
		5:
			var board := _board(GameState.new(), Rect2i(3, 3, 3, 3), 64.0)
			_picture_holder.add_child(board)
			_loop_spreading(board, _generation)
		6:
			var board := _board(GameState.new(), Rect2i(2, 2, 4, 4), 56.0)
			_picture_holder.add_child(board)
			_loop_overcrowding(board, _generation)
		7: _picture_holder.add_child(_score_labels())


func _board(state: GameState, view: Rect2i, cell_size: float, grid: bool = true) -> BoardView:
	var board := BoardView.new()
	board.view = view
	board.cell_size = cell_size
	board.show_grid = grid
	board.interactive = false
	board.state = state
	board.ready.connect(func() -> void: board.mouse_filter = Control.MOUSE_FILTER_IGNORE)
	return board


func _cards(actions: Array) -> Control:
	var panel := ActionPanel.new()
	panel.actions = actions
	panel.display_only = true
	panel.custom_minimum_size = Vector2(CARDS_WIDTH, 0)
	var state := GameState.new()
	for key: String in EXAMPLE_AMMO:
		state.ammo[key] = EXAMPLE_AMMO[key]
	panel.ready.connect(func() -> void: panel.refresh(state, Rules.NONE, true))
	return panel


func _score_labels() -> Control:
	var box := VBoxContainer.new()
	for text in [tr("KILLS") % 0, tr("TURN") % 1, tr("TOTAL_KILLS") % 0]:
		var label := Label.new()
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		label.text = text
		label.add_theme_font_size_override("font_size", SCORE_FONT_SIZE)
		box.add_child(label)
	var margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, SCORE_MARGIN)
	margin.add_child(box)
	return margin


## Step 1: the fighter in the middle, sprouts everywhere except right next to him.
func _world_state() -> GameState:
	var state := GameState.new()
	state.player = Vector2i(4, 4)
	for cell in GameState.all_cells():
		var distance := (cell - state.player).abs()
		if maxi(distance.x, distance.y) > 1:
			state.set_count(cell, (cell.x * 7 + cell.y * 4) % GameState.MAX_COUNT + 1)
	return state


## Steps 2 and 5: only the fighter, or only a sprout with 1, on the shown cell (4,4).
func _single_state(fighter: bool) -> GameState:
	var state := GameState.new()
	if fighter:
		state.player = Vector2i(4, 4)
	else:
		state.player = Vector2i(0, 0)  # Outside the shown cell.
		state.set_count(Vector2i(4, 4), 1)
	return state


## Step 6: 4 → 8 → 16 in the middle of a 3×3 area; 9 stay and 7 spread to the neighbors.
func _loop_spreading(board: BoardView, generation: int) -> void:
	while true:
		var state := GameState.new()
		state.player = Vector2i(0, 0)  # Outside the shown area, never reached.
		state.set_count(Vector2i(4, 4), 4)
		board.state = state
		board.queue_redraw()
		if not await _fade(board, 1.0, generation) or not await _wait(board, HOLD_TIME, generation):
			return
		Rules.sprout_turn(state, _rng)  # 4 → 8, no overflow yet.
		board.queue_redraw()
		if not await _wait(board, HOLD_TIME, generation):
			return
		var report := TurnReport.new()
		Rules.sprout_turn(state, _rng, report)  # 8 → 16: 9 stay, 7 spread.
		await board.play_spread(report.grown, report.spread_from, report.spread_to)
		if not await _wait(board, END_HOLD_TIME, generation) or not await _fade(board, 0.0, generation):
			return


## Step 7: a 4×4 block full of 9s; the middle 2×2 dies out like overcrowding in the game.
func _loop_overcrowding(board: BoardView, generation: int) -> void:
	var middle: Array[Vector2i] = [Vector2i(3, 3), Vector2i(4, 3), Vector2i(3, 4), Vector2i(4, 4)]
	while true:
		var state := GameState.new()
		state.player = Vector2i(0, 0)  # Outside the shown area.
		for y in range(2, 6):
			for x in range(2, 6):
				state.set_count(Vector2i(x, y), GameState.MAX_COUNT)
		board.state = state
		board.queue_redraw()
		if not await _fade(board, 1.0, generation) or not await _wait(board, HOLD_TIME, generation):
			return
		for cell in middle:
			state.set_count(cell, 0)
		await board.play_wilt(middle)
		if not await _wait(board, END_HOLD_TIME, generation) or not await _fade(board, 0.0, generation):
			return


## Waits; returns false when the picture is gone (another step is shown). The timer lives
## in the picture, so a removed picture never resumes the loop.
func _wait(board: BoardView, seconds: float, generation: int) -> bool:
	if generation != _generation or not is_instance_valid(board):
		return false
	var timer := Timer.new()
	timer.one_shot = true
	board.add_child(timer)
	timer.start(seconds)
	await timer.timeout
	timer.queue_free()
	return generation == _generation


## Fades the picture in (1.0) or out (0.0); returns false when the picture is gone.
func _fade(board: BoardView, alpha: float, generation: int) -> bool:
	if generation != _generation or not is_instance_valid(board):
		return false
	var tween := board.create_tween()
	tween.tween_property(board, "modulate:a", alpha, FADE_TIME)
	await tween.finished
	return generation == _generation
