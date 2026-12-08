extends Control

signal marked

var paper: StyleBox
var strokes: Array[PackedVector2Array] = []
var drawing := false
var finish_timer: Timer

func _ready() -> void:
	finish_timer = Timer.new()
	finish_timer.one_shot = true
	finish_timer.timeout.connect(marked.emit)
	add_child(finish_timer)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		drawing = event.pressed and not event.canceled
		if drawing:
			finish_timer.stop()
			strokes.append(PackedVector2Array([event.position]))
			queue_redraw()
		elif not strokes.is_empty():
			finish_timer.start(1.05)
		accept_event()
	elif event is InputEventMouseMotion and drawing:
		var stroke := strokes.back() as PackedVector2Array
		stroke.append(event.position.clamp(Vector2.ZERO, size))
		strokes[-1] = stroke
		queue_redraw()
		accept_event()

func _draw() -> void:
	draw_style_box(paper, Rect2(Vector2.ZERO, size))
	for stroke in strokes:
		if stroke.size() == 1:
			draw_circle(stroke[0], 9.0, Color("#428979"), true, -1.0, true)
		else:
			draw_polyline(stroke, Color("#428979"), 18.0, true)
