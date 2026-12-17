class_name InkFrame
extends MarginContainer
## Hand-drawn double ink frame around its child (like the outer border of the board).

const INK_COLOR := Color(0.12, 0.1, 0.09, 0.85)
const SHADOW_COLOR := Color(0.12, 0.1, 0.09, 0.3)
const PADDING := 14


func _init() -> void:
	for side in ["left", "top", "right", "bottom"]:
		add_theme_constant_override("margin_" + side, PADDING)


func _draw() -> void:
	var rect := Rect2(Vector2.ONE * 3.0, size - Vector2.ONE * 6.0)
	draw_rect(rect, INK_COLOR, false, 2.6)
	draw_rect(Rect2(rect.position + Vector2(0.9, 0.7), rect.size), SHADOW_COLOR, false, 1.2)
	draw_rect(rect.grow(-5.0), SHADOW_COLOR, false, 1.5)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()
