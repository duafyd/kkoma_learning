extends Control
## A little paw print taps next to the object without intercepting input.
func _draw() -> void:
	var ink := Color("#b67957")
	var pad := Color("#f2ac84")
	var centers := [Vector2(-13, -8), Vector2(-2, -17), Vector2(11, -13)]
	for at in centers:
		draw_circle(at, 6.5, ink, true, -1, true)
		draw_circle(at, 4.6, pad, true, -1, true)
	draw_circle(Vector2(0, 2), 11, ink, true, -1, true)
	draw_circle(Vector2(0, 2), 8.8, pad, true, -1, true)
