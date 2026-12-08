extends "res://subject_card.gd"

signal step_changed(next_step: int)
signal exposure(motion_key: String, voice_key: String, heard: bool)
signal lesson_done(assisted: bool, visual_help: bool)

const Book := preload("res://lesson_book.json")
const Paw := preload("res://paw_hint.gd")
const FreeDraw := preload("res://free_draw.gd")
const BAKERY := preload("res://art/bakery.webp")
const AREAS := {
	"center": Rect2(664, 317, 310, 306), "left": Rect2(452, 365, 258, 254),
	"right": Rect2(941, 365, 243, 246), "bottom": Rect2(719, 497, 202, 144),
	"a": Rect2(471, 489, 123, 124), "b": Rect2(611, 489, 123, 124),
	"mid": Rect2(751, 489, 123, 124), "c": Rect2(890, 489, 123, 124),
	"d": Rect2(1030, 489, 123, 124), "window": Rect2(752, 430, 133, 121),
	"topleft": Rect2(480, 288, 168, 149), "topright": Rect2(1011, 288, 168, 149),
	"topa": Rect2(471, 319, 123, 120), "topb": Rect2(611, 319, 123, 120),
	"topc": Rect2(890, 319, 123, 120), "overlay": Rect2(530, 426, 112, 118),
	"smallmid": Rect2(758, 416, 120, 120), "momo": Rect2(244, 470, 143, 146)
}
const WORD_LABELS := {"banana문자": "banana", "배두개": "배 두 개"}
const VESSEL := ["basket", "bag", "box", "plate", "bowl", "oven"]
var script_data: Dictionary
var step_index := 0
var reading_cards := false
var restoring_result := false
var props: Dictionary = {}
var step: Dictionary
var stage: Control
var clock: Timer
var nudge: Timer
var cue: Control
var animation: Tween
var cue_animation: Tween
var held_prop: Control
var held_slot := ""
var held_origin := Vector2.ZERO
var finger_start := Vector2.ZERO
var locked := false
var compact_help := false
var listened := false

func start_activity() -> void:
	if subject == "bakery":
		$Orchard.texture = BAKERY
	if subject in ["hangul", "english", "numbers"]:
		var crop := AtlasTexture.new()
		crop.atlas = $Orchard.texture
		crop.region = Rect2(0, 25, 830, 902)
		$Orchard.texture = crop
	setup_board("", script_data.title, "")
	$Title.add_theme_font_size_override("font_size", 23 if script_data.title.length() > 9 else 27)
	$Order.add_theme_font_size_override("font_size", 32)
	$Order.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	$Prompt.hide()
	$PromptCard.hide()
	$Replay.text = "다음 놀이  →"
	clock = Timer.new()
	clock.one_shot = true
	clock.timeout.connect(explain_finished)
	add_child(clock)
	nudge = Timer.new()
	nudge.one_shot = true
	nudge.timeout.connect(show_demo)
	add_child(nudge)
	open_step()
	if restoring_result:
		stop_voice()
		clock.stop()
		locked = true
		var focus: String = step.get("touch", "")
		if props.has(focus) and step.motion != "show":
			var item: Control = props[focus]
			if step.has("result"):
				item.hide()
				item = make_prop(step.result, AREAS[focus])
			if step.motion in ["move", "eat"]:
				item.position = AREAS[step.dest].get_center() - item.size * 0.5
				item.scale = Vector2(0.53, 0.53)
				if step.motion == "eat":
					item.hide()
		finish_lesson()

func open_step() -> void:
	stop_voice()
	clock.stop()
	nudge.stop()
	clear_cue()
	reset_drag()
	if is_instance_valid(stage):
		layer.remove_child(stage)
		stage.queue_free()
	stage = Control.new()
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(stage)
	props.clear()
	trace = null
	step = script_data.steps[step_index]
	locked = false
	listened = false
	$Momo.texture = GuidePose
	for entry in step.get("props", []):
		var parts: PackedStringArray = str(entry).split("@", true, 1)
		props[parts[1]] = make_prop(parts[0], AREAS[parts[1]])
	$Order.text = step.cue[0]
	if step.has("caption"):
		make_word(step.caption, Rect2(703, 559, 236, 65))
	match step.motion:
		"trace", "free":
			open_drawing()
		"show":
			if not step.get("touch", "").is_empty():
				start_model(step.touch)
		_:
			if step.motion == "peel" and script_data.title == "바나나 까먹기":
				var item: Control = props[step.touch]
				pulse(item)
			show_demo()
			nudge.start(5.4)
	play_current()

func make_prop(key: String, area: Rect2) -> Control:
	var texture: Texture2D
	if FRUIT.has(key):
		texture = FRUIT[key]
	else:
		var extra := "res://art/lessons/" + key + ".png"
		var common := "res://art/" + key + ".webp"
		if ResourceLoader.exists(extra):
			texture = load(extra)
		elif ResourceLoader.exists(common):
			texture = load(common)
	var item: Control
	if texture:
		var picture_node := TextureRect.new()
		picture_node.texture = texture
		picture_node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture_node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		item = picture_node
	else:
		return make_word(WORD_LABELS.get(key, key), area)
	item.set_meta("prop", key)
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(item)
	item.position = area.position
	item.size = area.size
	item.pivot_offset = area.size * 0.5
	return item

func make_word(text_value: String, area: Rect2) -> Label:
	var label := Label.new()
	label.text = text_value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", Color("#315548"))
	label.add_theme_font_size_override("font_size", mini(76, int(area.size.x / maxf(1.2, text_value.length() * 0.9))))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(label)
	label.position = area.position
	label.size = area.size
	label.pivot_offset = area.size * 0.5
	return label

func play_current() -> void:
	var length := speak(step.cue[1])
	if step.motion == "show" and not finished:
		listened = sound_on and length > 0.0
		clock.start(maxf(1.15, length + 0.34))

func speak(voice_key: String) -> float:
	stop_voice()
	var path := "res://sound/lessons/" + voice_key + ".wav"
	if sound_on and ResourceLoader.exists(path):
		var clip: AudioStream = load(path)
		play_cue($Voice, clip)
		return clip.get_length()
	return 0.0

func explain_finished() -> void:
	if step.motion != "show" or finished:
		return
	exposure.emit(script_data.title, step.cue[1], listened and sound_on)
	next_step()

func next_step() -> void:
	if step_index + 1 == script_data.steps.size():
		finish_lesson()
		return
	step_index += 1
	step_changed.emit(step_index)
	open_step()

func finish_lesson() -> void:
	finished = true
	clear_cue()
	nudge.stop()
	if reading_cards:
		return
	$Momo.texture = CHEER
	greet()
	if not restoring_result:
		play_cue($Done, JINGLE)
	$Replay.show()
	lesson_done.emit(helped, compact_help)

func start_model(slot: String) -> void:
	if not props.has(slot):
		return
	var item: Control = props[slot]
	if reading_cards and subject == "numbers":
		var waited := 0.0
		for spot in props:
			pulse(props[spot], waited)
			waited += 0.19
	elif slot == "window":
		item.scale = Vector2(0.18, 0.18)
		item.create_tween().tween_property(item, "scale", Vector2.ONE, 0.76).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	elif slot == "a" and script_data.title == "귤 하나, 둘":
		item.position += Vector2(0, -125)
		item.create_tween().tween_property(item, "position", AREAS.a.position, 0.65).set_trans(Tween.TRANS_SINE)
	elif script_data.title == "반죽 꾹" and step_index == 0:
		var press := item.create_tween()
		press.tween_property(item, "scale:y", 0.64, 0.45)
		press.tween_property(item, "scale:y", 1.0, 0.38)
	else:
		pulse(item)
	greet()

func repeat_line() -> void:
	if finished:
		speak(step.cue[1])
	elif step.motion == "show":
		start_model(step.get("touch", ""))
		play_current()
	else:
		speak(step.cue[1])
		show_demo()

func clear_cue() -> void:
	if cue_animation:
		cue_animation.kill()
	if is_instance_valid(cue):
		cue.hide()
		cue.queue_free()
		cue = null

func show_demo() -> void:
	if finished or locked or is_instance_valid(held_prop):
		return
	if trace:
		trace.replay_guide()
		return
	if step.motion == "show":
		start_model(step.get("touch", ""))
		return
	clear_cue()
	var slot: String = step.get("touch", "")
	if not props.has(slot):
		return
	var area: Rect2 = AREAS[slot]
	cue = Paw.new()
	cue.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(cue)
	cue.position = area.get_center() + Vector2(26, 26)
	cue.z_index = 5
	cue.modulate.a = 0.0
	cue_animation = create_tween().set_trans(Tween.TRANS_SINE)
	cue_animation.tween_property(cue, "modulate:a", 0.89, 0.22)
	var dest: String = step.get("dest", "")
	if step.motion == "move" and AREAS.has(dest):
		cue_animation.tween_property(cue, "position", AREAS[dest].get_center(), 0.62)
	else:
		cue_animation.tween_property(cue, "position", cue.position - Vector2(16, 22), 0.40)
	cue_animation.tween_interval(0.21)
	cue_animation.tween_property(cue, "modulate:a", 0.0, 0.24)

func open_drawing() -> void:
	if step.motion == "free":
		var pad := FreeDraw.new()
		pad.paper = $Listen.get_theme_stylebox("normal")
		put(pad, Rect2(588, 303, 532, 349))
		pad.reparent(stage)
		pad.marked.connect(func(): finish_after_mark())
		var next := card("다음으로", Rect2(450, 565, 132, 71), finish_after_mark)
		next.add_theme_font_size_override("font_size", 25)
		next.reparent(stage)
		return
	trace = TraceTwo.new()
	trace.glyph = step.gesture
	trace.forgiving = true
	trace.paper = $Listen.get_theme_stylebox("normal")
	stage.add_child(trace)
	trace.position = Vector2(652, 298)
	trace.size = Vector2(532, 349)
	trace.completed.connect(func(assisted: bool):
		helped = assisted
		finish_after_mark())
	help_button = card("같이 쓰자", Rect2(446, 565, 198, 71), trace.help_section)
	help_button.add_theme_font_size_override("font_size", 25)
	help_button.reparent(stage)

func finish_after_mark() -> void:
	if not locked and not finished:
		locked = true
		next_step()

func reset_drag() -> void:
	if is_instance_valid(held_prop):
		held_prop.position = held_origin
		held_prop.z_index = 0
	held_prop = null
	held_slot = ""

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		reset_drag()
	super(what)

func _input(event: InputEvent) -> void:
	if not is_node_ready() or not is_instance_valid(stage) or locked or not event is InputEventMouse or step.motion in ["trace", "free"]:
		return
	var point: Vector2 = make_input_local(event).position
	if not event is InputEventMouseButton:
		if is_instance_valid(held_prop) and step.motion == "move":
			held_prop.position = held_origin + point - finger_start
			get_viewport().set_input_as_handled()
		return
	if event.button_index != MOUSE_BUTTON_LEFT:
		return
	if event.pressed:
		if finished and not reading_cards:
			return
		var candidates := [step.get("touch", ""), step.get("other", "")]
		if step.motion == "show":
			candidates = props.keys()
		for slot in candidates:
			if props.has(slot) and AREAS[slot].grow(10).has_point(point):
				clear_cue()
				nudge.stop()
				held_slot = slot
				held_prop = props[slot]
				finger_start = point
				held_origin = held_prop.position
				held_prop.z_index = 3
				get_viewport().set_input_as_handled()
				return
	elif is_instance_valid(held_prop):
		var slot := held_slot
		var short_tap := point.distance_to(finger_start) < 35.0
		var destination: String = step.get("dest", "")
		var dropped: bool = step.motion == "move" and AREAS.has(destination) and AREAS[destination].grow(48).has_point(point)
		reset_drag()
		if not event.canceled and (short_tap or dropped):
			act(slot)
		else:
			nudge.start(1.2)
		get_viewport().set_input_as_handled()

func act(slot: String) -> void:
	if step.motion == "show":
		repeat_line()
		return
	if slot != step.touch:
		helped = true
		var item: Control = props[slot]
		var key: String = item.get_meta("prop", "")
		pulse(item)
		speak(Book.data.shared.get(key, Book.data.shared.hint)[1])
		show_demo()
		return
	locked = true
	clear_cue()
	nudge.stop()
	if not sound_on and step.get("listening_task", false):
		compact_help = true
	var item: Control = props[slot]
	var result: String = step.get("result", "")
	if not result.is_empty():
		var previous := item
		item = make_prop(result, AREAS[slot])
		props[slot] = item
		previous.hide()
	animation = create_tween().set_trans(Tween.TRANS_SINE)
	match step.motion:
		"move", "eat":
			var dest: Rect2 = AREAS[step.dest]
			var center := dest.get_center() - item.size * 0.5
			item.z_index = 3
			animation.tween_property(item, "position", center, 0.48).set_ease(Tween.EASE_OUT)
			animation.parallel().tween_property(item, "scale", Vector2(0.53, 0.53), 0.48)
			if step.dest == "momo":
				animation.tween_callback(greet)
			if step.motion == "eat":
				animation.tween_property(item, "modulate:a", 0.0, 0.24)
		"press":
			animation.tween_property(item, "scale", Vector2(1.15, 0.68), 0.28)
			animation.tween_property(item, "scale", Vector2.ONE, 0.27)
		"shine":
			pulse(item)
			show_sparkles(AREAS[step.get("dest", slot)].get_center())
			animation.tween_interval(0.54)
		"beat":
			pulse(item)
			var other: String = step.get("dest", "")
			if props.has(other):
				if script_data.title == "북을 통통":
					props[other].hide()
					props[other] = make_prop("dot", AREAS[other])
				pulse(props[other], 0.20)
			animation.tween_interval(0.46)
		"meow":
			speak(Book.data.shared.meow[1])
			animation.tween_property(item, "position:y", item.position.y - 28, 0.24)
			animation.tween_property(item, "position:y", item.position.y + 28, 0.28)
		_:
			animation.tween_property(item, "rotation", -0.09, 0.12)
			animation.tween_property(item, "rotation", 0.08, 0.14)
			animation.tween_property(item, "rotation", 0.0, 0.17)
	if step.motion != "meow":
		play_cue($Chime, POP)
	animation.tween_interval(0.32 if not sound_on else 0.44)
	animation.tween_callback(next_step)

func show_sparkles(center: Vector2) -> void:
	for i in 5:
		var sparkle := make_word("✦", Rect2(center - Vector2(24, 24), Vector2(48, 48)))
		sparkle.add_theme_color_override("font_color", Color("#da9b45"))
		var fly := sparkle.create_tween().set_parallel()
		var angle := TAU * i / 5.0
		fly.tween_property(sparkle, "position", sparkle.position + Vector2.from_angle(angle) * 80.0, 0.48)
		fly.tween_property(sparkle, "modulate:a", 0.0, 0.48).set_ease(Tween.EASE_IN)
