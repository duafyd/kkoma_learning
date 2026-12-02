extends Control
## A bound activity sheet. Everything drawn here sits behind the touch controls.

var accent := Color("#558b78")

func sheet(rect: Rect2, color: Color, radius: int) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	draw_style_box(style, rect)

func _draw() -> void:
	sheet(Rect2(1, 7, size.x + 4, size.y + 4), Color("#a97f54"), 23)
	sheet(Rect2(0, 2, size.x + 2, size.y + 6), accent.darkened(0.17), 22)
	sheet(Rect2(3, 3, size.x - 6, size.y + 1), Color("#e3cfaa"), 20)
	sheet(Rect2(3, -2, size.x - 6, size.y + 2), Color("#fff4d9"), 20)
	# The short, broken border and binder loops stay outside the play area.
	for x in range(22, int(size.x) - 22, 18):
		draw_line(Vector2(x, size.y - 13), Vector2(x + 8, size.y - 13), Color("#d9c299"), 2, true)
	for x in [60, 104, size.x - 102, size.x - 58]:
		draw_circle(Vector2(x, 9), 6, Color("#ae916a"), true, -1, true)
		draw_arc(Vector2(x - 2, 0), 11, PI, TAU + PI * 0.42, 22, Color("#876b4b"), 5, true)
		draw_arc(Vector2(x - 2, -1), 11, PI, TAU + PI * 0.34, 22, Color("#eed4a4"), 2, true)
