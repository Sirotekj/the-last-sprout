class_name TopTenView
extends Control
## Modal Top Ten table of one campaign: place | name | level | turns | points, free places
## shown as "...", the new entry highlighted, "OK" at the bottom. Use from a themed screen:
##   await TopTenView.open(self, kind, highlight_place)

signal closed

const DIM_COLOR := Color(0, 0, 0, 0.55)
const HIGHLIGHT_COLOR := Color(0.62, 0.12, 0.08, 1)
const FONT_SIZE := 20
const HEADER_FONT_SIZE := 18
const COLUMN_WIDTHS := [44, 120, 90, 80, 80]
const BUTTON_SIZE := Vector2(140, 50)

var _kind: String = Campaign.TYPE
var _highlight: int = 0


## Shows the table `kind` (a campaign source type); `highlight` is the place (1..10) to mark.
static func open(parent: Node, kind: String, highlight: int = 0) -> void:
	var view := TopTenView.new()
	view._kind = kind
	view._highlight = highlight
	parent.add_child(view)
	await view.closed
	view.queue_free()


func _ready() -> void:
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
	box.add_theme_constant_override("separation", 12)
	window.add_child(box)

	var title := Label.new()
	title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var campaign_key := "BTN_MY_CAMPAIGN" if _kind == Campaign.MY_TYPE else "TOP_TEN_CAMPAIGN"
	title.text = tr("TOP_TEN_TITLE") % tr(campaign_key)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	box.add_child(title)

	var grid := GridContainer.new()
	grid.columns = COLUMN_WIDTHS.size()
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 2)
	box.add_child(grid)
	for key in ["", "TOP_TEN_NAME", "TOP_TEN_LEVEL", "TOP_TEN_TURNS", "TOP_TEN_POINTS"]:
		grid.add_child(_cell(tr(key) if key != "" else "", grid.get_child_count(), HEADER_FONT_SIZE, false))
	var table := TopTen.load_table(_kind)
	for place in range(1, TopTen.SIZE + 1):
		var texts: Array[String] = [tr("TOP_TEN_PLACE") % place]
		if place <= table.size():
			texts.append_array(_entry_texts(table[place - 1]))
		else:
			for i in COLUMN_WIDTHS.size() - 1:
				texts.append(tr("TOP_TEN_EMPTY"))
		for i in texts.size():
			grid.add_child(_cell(texts[i], i, FONT_SIZE, place == _highlight))

	var ok := Button.new()
	ok.text = "BTN_OK"
	ok.custom_minimum_size = BUTTON_SIZE
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok.focus_mode = Control.FOCUS_NONE
	ok.add_theme_font_size_override("font_size", 20)
	ok.pressed.connect(func() -> void: closed.emit())
	box.add_child(ok)


func _entry_texts(entry: Dictionary) -> Array[String]:
	var level := str(int(entry.get("level", 0)))
	if int(entry.get("levels", 0)) > 0:
		level = tr("TOP_TEN_LEVEL_OF") % [int(entry.get("level", 0)), int(entry.get("levels", 0))]
	return [str(entry.get("name", "")), level, str(int(entry.get("turns", 0))), str(int(entry.get("points", 0)))]


## One table cell; `column` picks its width and alignment (name left, numbers centered).
func _cell(text: String, column: int, font_size: int, highlighted: bool) -> Label:
	column = column % COLUMN_WIDTHS.size()
	var label := Label.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.text = text
	label.custom_minimum_size = Vector2(COLUMN_WIDTHS[column], 0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if column == 1 else (
		HORIZONTAL_ALIGNMENT_RIGHT if column == 0 else HORIZONTAL_ALIGNMENT_CENTER)
	label.add_theme_font_size_override("font_size", font_size)
	if highlighted:
		label.add_theme_color_override("font_color", HIGHLIGHT_COLOR)
	return label
