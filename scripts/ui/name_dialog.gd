class_name NameDialog
extends Control
## "Podepsat se" for Top Ten: "Tvoje jméno", a field for at most 6 characters with
## a counter ("0/6") and "OK" (enabled once something is written). Use from a themed screen:
##   var player_name: String = await NameDialog.ask(self)

signal confirmed(player_name: String)

const DIM_COLOR := Color(0, 0, 0, 0.55)
const INK := Color(0.13, 0.11, 0.09, 1)
const FIELD_COLOR := Color(0.98, 0.97, 0.94, 1)
const FIELD_SIZE := Vector2(170, 46)
const BUTTON_SIZE := Vector2(140, 50)

var _field: LineEdit
var _counter: Label
var _ok: Button


static func ask(parent: Node) -> String:
	var dialog := NameDialog.new()
	parent.add_child(dialog)
	var player_name: String = await dialog.confirmed
	dialog.queue_free()
	return player_name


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
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 16)
	window.add_child(box)

	var title := Label.new()
	title.text = "NAME_TITLE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	box.add_child(title)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	_field = LineEdit.new()
	_field.max_length = TopTen.NAME_LENGTH
	_field.custom_minimum_size = FIELD_SIZE
	_field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_field.add_theme_font_size_override("font_size", 24)
	_field.add_theme_color_override("font_color", INK)
	_field.add_theme_color_override("caret_color", INK)
	var style := StyleBoxFlat.new()
	style.bg_color = FIELD_COLOR
	style.border_color = INK
	style.set_border_width_all(2)
	style.content_margin_left = 8
	style.content_margin_right = 8
	_field.add_theme_stylebox_override("normal", style)
	_field.add_theme_stylebox_override("focus", style)
	_field.text_changed.connect(_on_text_changed)
	_field.text_submitted.connect(_on_submitted)
	row.add_child(_field)
	_counter = Label.new()
	_counter.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_counter.add_theme_font_size_override("font_size", 20)
	row.add_child(_counter)

	_ok = Button.new()
	_ok.text = "BTN_OK"
	_ok.custom_minimum_size = BUTTON_SIZE
	_ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_ok.focus_mode = Control.FOCUS_NONE
	_ok.add_theme_font_size_override("font_size", 20)
	_ok.pressed.connect(_on_ok_pressed)
	box.add_child(_ok)
	_on_text_changed("")
	_field.grab_focus.call_deferred()


func _on_text_changed(_text: String) -> void:
	_counter.text = tr("NAME_COUNTER") % [_field.text.length(), TopTen.NAME_LENGTH]
	_ok.disabled = TopTen.clean_name(_field.text) == ""


func _on_submitted(_text: String) -> void:
	if not _ok.disabled:
		_on_ok_pressed()


func _on_ok_pressed() -> void:
	confirmed.emit(TopTen.clean_name(_field.text))
