class_name BoardView
extends Control
## Draws the 9×9 board (hand-drawn grid, fighter and sprout sprites) and turns mouse input
## into cell clicks. Falls back to simple shapes when a sprite is missing.
## Also plays the turn animations (GAME_DESIGN.md, chapter 12): call a `play_*` method
## and await it.

## `cursor` is the mouse position in cell units (1.0 = one cell), needed by the flamethrower.
signal cell_clicked(cell: Vector2i, cursor: Vector2)
## Right mouse button (used by the editor as an eraser).
signal cell_right_clicked(cell: Vector2i)

const CELL_SIZE := 54.0

const FIGHTER_TEXTURE := "res://assets/graphics/characters/fighter.png"
const SPROUT_TEXTURE := "res://assets/graphics/characters/sprout.png"
## Sprout look by count: small 1–3, medium 4–6, big 7–9 (falls back to SPROUT_TEXTURE).
const SPROUT_PHASE_TEXTURES: Array[String] = [
	"res://assets/graphics/characters/sprout_1.png",
	"res://assets/graphics/characters/sprout_2.png",
	"res://assets/graphics/characters/sprout_3.png",
]
## Highest count shown by each phase texture.
const SPROUT_PHASE_LIMITS: Array[int] = [3, 6, 9]
const WILTED_TEXTURE := "res://assets/graphics/characters/sprout_wilted.png"
## Length of every turn animation in seconds.
const ANIMATION_TIME := 0.5
## Part of the wilt animation (from the end) during which the wilted sprout fades out.
const WILT_FADE := 0.35
const LABEL_TEXTURE := "res://assets/graphics/ui/sprout_label.png"

const INK_COLOR := Color(0.12, 0.1, 0.09)
const GRID_COLOR := Color(0.12, 0.1, 0.09, 0.85)
const GRID_SHADOW_COLOR := Color(0.12, 0.1, 0.09, 0.3)
## How far the hand-drawn lines wobble, in pixels.
const GRID_JITTER := 0.5
const RANGE_COLOR := Color(0.95, 0.8, 0.25, 0.3)
const GRENADE_RANGE_COLOR := Color(0.95, 0.8, 0.25, 0.16)
const TARGET_COLOR := Color(0.95, 0.55, 0.15, 0.35)
const TARGET_OUTLINE_COLOR := Color(0.85, 0.4, 0.05, 0.95)
const HOVER_COLOR := Color(0.9, 0.25, 0.08, 0.4)
const HOVER_OUTLINE_COLOR := Color(0.75, 0.12, 0.03, 1.0)
const CAUGHT_COLOR := Color(0.8, 0.1, 0.05)
const AIM_GUIDE_COLOR := Color(0.6, 0.08, 0.02, 0.8)
const AIM_GUIDE_WIDTH := 1.5
## Number label in the bottom-right corner of a sprout cell (fraction of the cell).
const LABEL_SIZE := Vector2(0.38, 0.45)
const LABEL_FONT_SIZE := 15
## Sprites are drawn a bit bigger than the cell (standing on its bottom edge).
const SPRITE_SCALE := 1.12
## Shapes used when a sprite is missing.
const PLAYER_COLOR := Color(0.35, 0.25, 0.15)
const PLAYER_INNER_COLOR := Color(0.85, 0.7, 0.5)
const SPROUT_COLOR := Color(0.3, 0.55, 0.2)
const FALLBACK_FONT_SIZE := 22

var state: GameState
var action: int = Rules.NONE
var interactive: bool = true
## Part of the board that is shown (the tutorial shows small pieces of it).
var view: Rect2i = Rect2i(0, 0, GameState.SIZE, GameState.SIZE)
## Size of one cell in pixels; set `view` and `cell_size` before adding the node.
var cell_size: float = CELL_SIZE
var show_grid: bool = true

var _cursor: Vector2 = Vector2.ZERO
var _hovering: bool = false
var _fighter_texture: Texture2D = _load_texture(FIGHTER_TEXTURE)
var _sprout_texture: Texture2D = _load_texture(SPROUT_TEXTURE)
var _phase_textures: Array[Texture2D] = _load_phase_textures()
var _wilted_texture: Texture2D = _load_texture(WILTED_TEXTURE)
var _label_texture: Texture2D = _load_texture(LABEL_TEXTURE)
var _grid_lines: Array[PackedVector2Array] = []
## Whether each grid line is on the outer border (drawn thicker).
var _grid_borders: Array[bool] = []

## Animation state. `_shown` replaces `state` for the sprout counts while set.
var _shown: GameState = null
var _progress: float = 0.0
var _moving: bool = false
var _move_from: Vector2i = Vector2i.ZERO
var _flights_from: Array[Vector2i] = []
var _flights_to: Array[Vector2i] = []
var _wilted: Array[Vector2i] = []


func _ready() -> void:
	custom_minimum_size = Vector2(view.size) * cell_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_grid()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_cursor = _to_cells(event.position)
		_hovering = true
		queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var cursor: Vector2 = _to_cells(event.position)
		var cell := Vector2i(cursor.floor())
		if interactive and GameState.in_bounds(cell):
			cell_clicked.emit(cell, cursor)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		var cell := Vector2i(_to_cells(event.position).floor())
		if interactive and GameState.in_bounds(cell):
			cell_right_clicked.emit(cell)


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_hovering = false
		queue_redraw()


func _draw() -> void:
	# The paper comes from the background texture, the board only draws ink.
	if state == null:
		if show_grid:
			_draw_grid()
		return
	var outlines := _draw_highlights()
	if show_grid:
		_draw_grid()
	var counts := _shown if _shown != null else state
	var fighter := _fighter_position()
	var fighter_cell := Vector2i(fighter.round())
	for cell in GameState.all_cells():
		if not view.has_point(cell):
			continue
		if cell == fighter_cell:
			_draw_player(fighter)
		var count := counts.get_count(cell)
		if count > 0:
			_draw_sprout(cell, count)
		elif _wilted.has(cell):
			_draw_wilted(cell)
	_draw_flights()
	# Outlines go over the sprites so targets stay visible on top of the sprouts.
	for outline: Array in outlines:
		for cell: Vector2i in outline[0]:
			draw_rect(_cell_rect(cell).grow(-2.0), outline[1], false, outline[2])
	_draw_aim_guide()


## Moves the fighter from `from` to its current cell in `state`.
func play_move(from: Vector2i) -> void:
	_moving = true
	_move_from = from
	await _animate()
	_moving = false
	queue_redraw()


## Shows the wilted sprout on `cells`, fading out (the cells are already empty in `state`).
func play_wilt(cells: Array[Vector2i]) -> void:
	if cells.is_empty():
		return
	_wilted = cells
	await _animate()
	_wilted = []
	queue_redraw()


## Shows the board after doubling, then flies the spreading sprouts to their target cells.
## The counts change to the ones in `state` only after the sprouts land.
func play_spread(grown: GameState, from: Array[Vector2i], to: Array[Vector2i]) -> void:
	_shown = grown
	_flights_from = from
	_flights_to = to
	if not from.is_empty():
		await _animate()
	_shown = null
	_flights_from = []
	_flights_to = []
	queue_redraw()


## Runs `_progress` from 0 to 1 in ANIMATION_TIME with a smooth start and stop.
func _animate() -> void:
	_progress = 0.0
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_method(_set_progress, 0.0, 1.0, ANIMATION_TIME)
	await tween.finished


func _set_progress(value: float) -> void:
	_progress = value
	queue_redraw()


## Fighter position in cells (fractional while moving).
func _fighter_position() -> Vector2:
	if _moving:
		return Vector2(_move_from).lerp(Vector2(state.player), _progress)
	return Vector2(state.player)


func _draw_flights() -> void:
	var texture := _sprout_texture_for(1)
	for i in _flights_from.size():
		var position := Vector2(_flights_from[i]).lerp(Vector2(_flights_to[i]), _progress)
		var rect := _cell_rect_at(position)
		if texture != null:
			draw_texture_rect(texture, _sprite_rect(rect), false)
		else:
			draw_circle(rect.get_center(), cell_size * 0.2, SPROUT_COLOR)


func _draw_wilted(cell: Vector2i) -> void:
	var alpha := clampf((1.0 - _progress) / WILT_FADE, 0.0, 1.0)
	var rect := _cell_rect(cell)
	if _wilted_texture != null:
		draw_texture_rect(_wilted_texture, _sprite_rect(rect), false, Color(1, 1, 1, alpha))
	else:
		draw_circle(rect.get_center(), cell_size * 0.3, Color(SPROUT_COLOR.darkened(0.5), alpha))


## Thin guide showing where the machine gun or the flamethrower is aimed.
func _draw_aim_guide() -> void:
	if not _hovering or not interactive or not Rules.can_use(state, action):
		return
	var aim := Rules.aim_vector(state, _cursor)
	if aim == Vector2.ZERO:
		return
	var center := _to_pixels(Rules.fighter_center(state))
	match action:
		Rules.Action.MACHINE_GUN:
			var step := aim / maxf(absf(aim.x), absf(aim.y))
			var end := center + step * Rules.MACHINE_GUN_LENGTH * cell_size
			draw_line(center, end, AIM_GUIDE_COLOR, AIM_GUIDE_WIDTH, true)
		Rules.Action.FLAMETHROWER:
			var radius := Rules.FLAME_RADIUS * cell_size
			var half := deg_to_rad(Rules.FLAME_ANGLE / 2.0)
			var axis := aim.angle()
			draw_line(center, center + Vector2.from_angle(axis - half) * radius, AIM_GUIDE_COLOR, AIM_GUIDE_WIDTH, true)
			draw_line(center, center + Vector2.from_angle(axis + half) * radius, AIM_GUIDE_COLOR, AIM_GUIDE_WIDTH, true)
			draw_arc(center, radius, axis - half, axis + half, 16, AIM_GUIDE_COLOR, AIM_GUIDE_WIDTH, true)


## Fills the highlighted cells and returns the outlines to draw over the sprites
## as [cells, color, width] items.
func _draw_highlights() -> Array:
	var outlines: Array = []
	if not interactive or not Rules.can_use(state, action):
		return outlines
	var hover_cell := Vector2i(_cursor.floor())
	match action:
		Rules.Action.MOVE:
			var targets := Rules.move_targets(state)
			_fill_cells(targets, TARGET_COLOR)
			outlines.append([targets, TARGET_OUTLINE_COLOR, 2.0])
		Rules.Action.PISTOL:
			_fill_cells(Rules.range_cells(state, Rules.weapon_range(action)), RANGE_COLOR)
			var targets := Rules.pistol_targets(state)
			_fill_cells(targets, TARGET_COLOR)
			outlines.append([targets, TARGET_OUTLINE_COLOR, 2.0])
		Rules.Action.GRENADE:
			_fill_cells(Rules.range_cells(state, Rules.weapon_range(action)), GRENADE_RANGE_COLOR)
	# Machine gun, flamethrower and grenade show their hit area under the cursor.
	if _hovering:
		var area := Rules.target_cells(state, action, hover_cell, _cursor)
		_fill_cells(area, HOVER_COLOR)
		outlines.append([area, HOVER_OUTLINE_COLOR, 3.0])
	return outlines


func _fill_cells(cells: Array[Vector2i], color: Color) -> void:
	for cell in cells:
		draw_rect(_cell_rect(cell), color)


## Precomputes slightly wobbly grid lines so the grid looks drawn by hand.
func _build_grid() -> void:
	_grid_lines.clear()
	_grid_borders.clear()
	var size := Vector2(view.size) * cell_size
	for i in range(0, view.size.x + 1):
		var x := i * cell_size
		_grid_lines.append(_wobbly_line(Vector2(x, 0), Vector2(x, size.y), i * 2))
		_grid_borders.append(i == 0 or i == view.size.x)
	for i in range(0, view.size.y + 1):
		var y := i * cell_size
		_grid_lines.append(_wobbly_line(Vector2(0, y), Vector2(size.x, y), i * 2 + 1))
		_grid_borders.append(i == 0 or i == view.size.y)


func _wobbly_line(from: Vector2, to: Vector2, line_seed: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	var steps := maxi(view.size.x, view.size.y) * 2
	var normal := (to - from).orthogonal().normalized()
	for step in steps + 1:
		var t := float(step) / steps
		var wobble := _noise(line_seed, step) * GRID_JITTER
		points.append(from.lerp(to, t) + normal * wobble)
	return points


## Deterministic pseudo-random value in [-1, 1] (only for the look of the grid).
func _noise(a: int, b: int) -> float:
	var value := sin(a * 12.9898 + b * 78.233) * 43758.5453
	return (value - floorf(value)) * 2.0 - 1.0


func _draw_grid() -> void:
	for i in _grid_lines.size():
		var line := _grid_lines[i]
		var is_border := _grid_borders[i]
		draw_polyline(line, GRID_COLOR, 2.6 if is_border else 1.6, true)
		# A second, lighter stroke next to the line, like a pen going over it twice.
		var shift := Vector2(0.9, 0.7) if is_border else Vector2(0.6, -0.5)
		var shadow := PackedVector2Array()
		for point in line:
			shadow.append(point + shift)
		draw_polyline(shadow, GRID_SHADOW_COLOR, 1.2, true)
	# Outer double border like in the sketch.
	var size := Vector2(view.size) * cell_size
	draw_rect(Rect2(Vector2.ONE * -4.0, size + Vector2.ONE * 8.0), GRID_SHADOW_COLOR, false, 1.5)


func _draw_player(position: Vector2) -> void:
	var rect := _cell_rect_at(position)
	if _fighter_texture != null:
		draw_texture_rect(_fighter_texture, _sprite_rect(rect), false)
		return
	var center := rect.get_center()
	draw_circle(center, cell_size * 0.38, PLAYER_COLOR)
	draw_circle(center, cell_size * 0.2, PLAYER_INNER_COLOR)


func _draw_sprout(cell: Vector2i, count: int) -> void:
	var rect := _cell_rect(cell)
	var center := rect.get_center()
	if cell == state.player:
		draw_arc(center, cell_size * 0.46, 0.0, TAU, 32, CAUGHT_COLOR, 3.0)
	var texture := _sprout_texture_for(count)
	if texture == null or _label_texture == null:
		_draw_sprout_shape(rect, count)
		return
	# The sprout stands a bit to the left to make room for its number label.
	draw_texture_rect(texture,_sprite_rect(rect).grow_individual(_scaled(5.0), 0.0, -_scaled(5.0), 0.0), false)
	var label_size := LABEL_SIZE * cell_size
	var label_rect := Rect2(rect.end - label_size - Vector2(1.0, 1.0), label_size)
	draw_texture_rect(_label_texture, label_rect, false)
	var font_size := roundi(_scaled(LABEL_FONT_SIZE))
	var font := get_theme_default_font()
	var baseline := label_rect.get_center().y \
		+ (font.get_ascent(font_size) - font.get_descent(font_size)) / 2.0
	draw_string(font, Vector2(label_rect.position.x + 1.0, baseline), str(count),
		HORIZONTAL_ALIGNMENT_CENTER, label_rect.size.x, font_size, INK_COLOR)


func _draw_sprout_shape(rect: Rect2, count: int) -> void:
	var center := rect.get_center()
	draw_circle(center, cell_size * 0.36, SPROUT_COLOR)
	var font := get_theme_default_font()
	var baseline := center.y + (font.get_ascent(FALLBACK_FONT_SIZE) - font.get_descent(FALLBACK_FONT_SIZE)) / 2.0
	draw_string(font, Vector2(rect.position.x, baseline), str(count),
		HORIZONTAL_ALIGNMENT_CENTER, cell_size, FALLBACK_FONT_SIZE, Color.WHITE)


func _cell_rect(cell: Vector2i) -> Rect2:
	return _cell_rect_at(Vector2(cell))


## Cell-sized rectangle at a (possibly fractional) cell position.
func _cell_rect_at(position: Vector2) -> Rect2:
	return Rect2(_to_pixels(position), Vector2.ONE * cell_size)


## Pixel length given for the normal cell size, scaled to `cell_size`.
func _scaled(pixels: float) -> float:
	return pixels * cell_size / CELL_SIZE


## Board position in cells -> pixels inside this control (respects `view`).
func _to_pixels(position: Vector2) -> Vector2:
	return (position - Vector2(view.position)) * cell_size


## Pixels inside this control -> board position in cells.
func _to_cells(pixels: Vector2) -> Vector2:
	return pixels / cell_size + Vector2(view.position)


## Phase texture for a sprout count (small / medium / big), or the old single sprite.
func _sprout_texture_for(count: int) -> Texture2D:
	for i in SPROUT_PHASE_LIMITS.size():
		if count <= SPROUT_PHASE_LIMITS[i] and _phase_textures[i] != null:
			return _phase_textures[i]
	return _sprout_texture


static func _load_phase_textures() -> Array[Texture2D]:
	var result: Array[Texture2D] = []
	for path in SPROUT_PHASE_TEXTURES:
		result.append(_load_texture(path))
	return result


static func _load_texture(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		push_warning("Missing sprite, drawing a placeholder: " + path)
		return null
	return load(path) as Texture2D


## Sprite area for a cell: SPRITE_SCALE times the cell, centred, standing on the cell bottom.
func _sprite_rect(cell_rect: Rect2) -> Rect2:
	var sprite_size := cell_rect.size * SPRITE_SCALE
	var origin := Vector2(cell_rect.get_center().x - sprite_size.x / 2.0, cell_rect.end.y - sprite_size.y)
	return Rect2(origin, sprite_size)
