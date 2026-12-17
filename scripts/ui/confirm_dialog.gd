class_name ConfirmDialog
extends Control
## Modal yes/no question over a dimmed screen. Use from a themed screen:
##   if await ConfirmDialog.ask(self, text): ...

signal answered(yes: bool)

const DIM_COLOR := Color(0, 0, 0, 0.55)
const TEXT_WIDTH := 460.0
const TEXT_FONT_SIZE := 20
const BUTTON_SIZE := Vector2(140, 50)
const BUTTON_FONT_SIZE := 20

var _text: String = ""


## Shows the question on top of `parent` and returns true for "Ano", false for "Ne".
static func ask(parent: Node, text: String) -> bool:
	var dialog := ConfirmDialog.new()
	dialog._text = text
	parent.add_child(dialog)
	var yes: bool = await dialog.answered
	dialog.queue_free()
	return yes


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
	box.add_theme_constant_override("separation", 18)
	window.add_child(box)
	var label := Label.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.text = _text
	label.custom_minimum_size = Vector2(TEXT_WIDTH, 0)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", TEXT_FONT_SIZE)
	box.add_child(label)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 20)
	box.add_child(buttons)
	buttons.add_child(_button("BTN_YES", true))
	buttons.add_child(_button("BTN_NO", false))


func _button(key: String, yes: bool) -> Button:
	var button := Button.new()
	button.text = key
	button.custom_minimum_size = BUTTON_SIZE
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", BUTTON_FONT_SIZE)
	button.pressed.connect(func() -> void: answered.emit(yes))
	return button
