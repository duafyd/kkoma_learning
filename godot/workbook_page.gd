extends "res://subject_card.gd"

signal lesson_done(assisted: bool, visual_help: bool)
signal checkpoint(state: Dictionary)
signal exposure(motion_key: String, voice_key: String, heard: bool)

const BOOK := preload("res://workbook.json")
const HAND_FONT := preload("res://art/workbook/Jua.ttf")
const FreePad := preload("res://free_draw.gd")
var script_data: Dictionary
var state: Dictionary = {}
var reading_cards := false
var restoring_result := false
var canvas: Control
var action_buttons: Array[Button] = []
var intro_index := 0
var intro_phase := true
var current_voice := ""
var pending_voice := ""
var current_picture: Control
var count := 0
var placed: Array = []
var pieces: Array = []
var selected_item := ""
var count_clock: Timer
var count_nodes: Array[Control] = []
var counting_index := 0
var voice_timer: Timer
var help_timer: Timer
var input_origin := Vector2.ZERO
var input_index := -1
var dragging_node: Control
var old_position := Vector2.ZERO
var object_motion: Tween
var object_home := Vector2.ZERO

func start_activity() -> void:
	setup_board("", script_data.title, "")
	$Prompt.hide()
	$PromptCard.hide()
	$Speaker.text = "모모"
	$Replay.text = "다음 장  →"
	$Order.add_theme_font_size_override("font_size", 30)
	$Title.add_theme_font_size_override("font_size", 28)
	$Listen.text = "다시 듣기"
	count_clock = Timer.new()
	count_clock.one_shot = true
	add_child(count_clock)
	count_clock.timeout.connect(count_next)
	voice_timer = Timer.new()
	voice_timer.one_shot = true
	add_child(voice_timer)
	voice_timer.timeout.connect(func(): speak_code(current_voice))
	help_timer = Timer.new()
	help_timer.one_shot = true
	help_timer.wait_time = 7.0
	add_child(help_timer)
	help_timer.timeout.connect(show_demo)
	$Voice.finished.connect(func():
		if not pending_voice.is_empty() and sound_on:
			exposure.emit(script_data.id, pending_voice, true)
			pending_voice = "")
	state = state.duplicate(true)
	helped = bool(state.get("helped", false))
	count = int(state.get("count", script_data.get("start", 0)))
	pieces = state.get("pieces", []).duplicate()
	placed = state.get("placed", []).duplicate()
	intro_phase = not state.get("introduced", false)
	intro_index = clampi(int(state.get("intro", 0)), 0, script_data.items.size() - 1)
	if restoring_result:
		intro_phase = false
	if intro_phase:
		show_intro()
	else:
		show_task()
	if restoring_result:
		finish_page(false)

func reset_canvas() -> void:
	count_clock.stop()
	count_nodes.clear()
	action_buttons.clear()
	current_picture = null
	if object_motion:
		object_motion.kill()
	if is_instance_valid(canvas):
		layer.remove_child(canvas)
		canvas.queue_free()
	canvas = Control.new()
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(canvas)
	help_timer.stop()
	voice_timer.stop()
	dragging_node = null

func label_text(value: String, area: Rect2, font_size := 52) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_override("font", HAND_FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("#315548"))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(label)
	label.position = area.position
	label.size = area.size
	return label

func button(value: String, area: Rect2, action: Callable) -> Button:
	var node := card(value, area, action)
	node.reparent(canvas)
	node.add_theme_font_override("font", HAND_FONT)
	node.add_theme_font_size_override("font_size", 35)
	action_buttons.append(node)
	return node

func icon(key: String, area: Rect2) -> TextureRect:
	var image := TextureRect.new()
	image.texture = load("res://art/workbook/" + BOOK.data.items[key].picture + ".png")
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(image)
	image.position = area.position
	image.size = area.size
	image.pivot_offset = image.size / 2
	return image

func picture_button(key: String, area: Rect2, action: Callable) -> Button:
	var node := button("", area, action)
	node.icon = load("res://art/workbook/" + BOOK.data.items[key].picture + ".png")
	node.expand_icon = true
	node.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.add_theme_constant_override("icon_max_width", int(minf(area.size.x, area.size.y) - 16))
	return node

func speak_code(code: String) -> void:
	pending_voice = ""
	stop_voice()
	if not sound_on:
		return
	var path := "res://sound/lessons/" + code + ".wav"
	if ResourceLoader.exists(path):
		pending_voice = code
		play_cue($Voice, load(path))

func speak_text(text_value: String) -> void:
	if BOOK.data.shared.has(text_value):
		speak_code(BOOK.data.shared[text_value])

func save_state() -> void:
	state["helped"] = helped
	state["id"] = script_data.id
	state["introduced"] = not intro_phase
	state["intro"] = intro_index
	state["count"] = count
	state["pieces"] = pieces.duplicate()
	state["placed"] = placed.duplicate()
	checkpoint.emit(state)

func show_intro() -> void:
	reset_canvas()
	var key: String = script_data.items[intro_index]
	var entry: Dictionary = BOOK.data.items[key]
	$Order.text = entry.label + (" — 영어 이름도 들어 보자!" if subject == "english" else "!")
	if key.begins_with("n") and key.substr(1).is_valid_int():
		var quantity := int(key.substr(1))
		for i in quantity:
			icon("apple", Rect2(668 + i % 10 * 48, 303 + i / 10 * 78, 46, 69))
		if quantity == 0:
			label_text("○", Rect2(730, 315, 190, 130), 90)
	else:
		current_picture = picture_button(key, Rect2(663, 287, 300, 238), repeat_line)
	var displayed: String = entry.label
	if script_data.get("letter", false) or (script_data.mode == "match" and entry.symbol != entry.label):
		displayed = str(script_data.get("symbol", entry.symbol)) + " · " + entry.label
	label_text(displayed, Rect2(514, 526, 603, 85), 64)
	current_voice = entry.get("english_voice", entry.voice) if subject == "english" else entry.voice
	if subject == "english" and entry.has("ko"):
		speak_code(entry.ko)
		if sound_on:
			var path: String = "res://sound/lessons/" + entry.ko + ".wav"
			if ResourceLoader.exists(path):
				var clip: AudioStream = load(path)
				voice_timer.start(clip.get_length() + 0.4)
	else:
		speak_code(current_voice)
	button("한 번 더 ↻", Rect2(475, 604, 270, 63), repeat_line)
	button("같이 해 보자  →", Rect2(780, 604, 392, 63), continue_intro)
	help_timer.start()

func continue_intro() -> void:
	if intro_index + 1 < script_data.items.size():
		intro_index += 1
		save_state()
		show_intro()
	else:
		intro_phase = false
		save_state()
		show_task()

func show_task() -> void:
	reset_canvas()
	if not sound_on:
		state["visual_used"] = true
	$Order.text = script_data.get("prompt", script_data.title)
	current_voice = script_data.get("order_voice", script_data.prompt_voice)
	speak_code(current_voice)
	match script_data.mode:
		"explore": build_explore()
		"count": build_count()
		"quantity", "compare": build_quantity()
		"match", "choose": build_choices()
		"compose": build_compose()
		"pattern": build_pattern()
		"sort": build_sort()
		"orders": build_orders()
		"trace", "free": build_trace()
	help_timer.start()

func build_explore() -> void:
	var key: String = script_data.items[0]
	if key.begins_with("n") and key.substr(1).is_valid_int():
		build_number_card(int(key.substr(1)))
		return
	current_picture = icon(key, Rect2(652, 298, 320, 257))
	object_home = current_picture.position
	var touch := button("", Rect2(652, 298, 320, 257), explore)
	touch.self_modulate.a = 0.0
	var entry: Dictionary = BOOK.data.items[key]
	var symbol: String = script_data.get("symbol", "")
	var text_value: String = symbol if not symbol.is_empty() else entry.label
	label_text(text_value, Rect2(508, 553, 600, 95), 72)
	if script_data.get("letter", false):
		label_text(entry.label, Rect2(454, 478, 182, 64), 28)
	button("또 만져 볼까? ↻", Rect2(450, 295, 185, 80), explore)
	button("다 봤어  ✓", Rect2(990, 580, 202, 74), finish_page.bind(true))

func build_number_card(quantity: int) -> void:
	label_text(str(quantity), Rect2(461, 293, 175, 147), 108)
	if quantity == 0:
		label_text("○", Rect2(720, 304, 250, 130), 100)
		label_text("하나도 없네", Rect2(699, 451, 340, 60), 42)
	else:
		for i in quantity:
			icon("apple", Rect2(658 + i % 10 * 49, 301 + i / 10 * 74, 48, 69))
		for i in quantity:
			label_text("●", Rect2(658 + i % 10 * 49, 466 + i / 10 * 40, 48, 40), 26)
	button("하나씩 세기", Rect2(475, 578, 310, 76), count_card.bind(quantity))
	button("다 봤어  ✓", Rect2(856, 578, 310, 76), finish_page.bind(true))

func count_card(_quantity: int) -> void:
	count_clock.stop()
	count_nodes.clear()
	counting_index = 0
	for node in canvas.get_children():
		if node is TextureRect:
			count_nodes.append(node)
	count_next()
	state["explored"] = true
	save_state()

func count_next() -> void:
	if counting_index >= count_nodes.size():
		return
	var names := ["하나","둘","셋","넷","다섯","여섯","일곱","여덟","아홉","열","열하나","열둘","열셋","열넷","열다섯","열여섯","열일곱","열여덟","열아홉","스물"]
	pulse(count_nodes[counting_index])
	var code: String = BOOK.data.shared[names[counting_index]]
	speak_code(code)
	counting_index += 1
	var length := 0.7
	if sound_on:
		var clip: AudioStream = load("res://sound/lessons/" + code + ".wav")
		length = maxf(length, clip.get_length() + 0.2)
	if counting_index < count_nodes.size():
		count_clock.start(length)

func explore() -> void:
	var key: String = script_data.items[0]
	if key.begins_with("n") and key.substr(1).is_valid_int():
		count_card(int(key.substr(1)))
		return
	var entry: Dictionary = BOOK.data.items[key]
	speak_code(entry.get("letter_voice", entry.voice) if script_data.get("letter", false) else entry.get("english_voice", entry.voice) if subject == "english" else entry.voice)
	if object_motion:
		object_motion.kill()
	current_picture.position = object_home
	current_picture.rotation = 0
	object_motion = create_tween().set_trans(Tween.TRANS_SINE)
	if key in ["ball", "eB"]:
		object_motion.tween_property(current_picture, "position:x", object_home.x + 95, 0.5)
		object_motion.parallel().tween_property(current_picture, "rotation", 0.7, 0.5)
	elif key == "hat":
		object_motion.tween_property(current_picture, "position", Vector2(122, 232), 0.65)
	else:
		object_motion.tween_property(current_picture, "position:y", object_home.y - 47, 0.3)
	object_motion.tween_interval(0.25)
	object_motion.tween_property(current_picture, "position", object_home, 0.55)
	object_motion.parallel().tween_property(current_picture, "rotation", 0.0, 0.55)
	greet()
	state["explored"] = true
	save_state()

func build_count() -> void:
	var target := int(script_data.target)
	label_text("주문  " + str(target) + "개", Rect2(440, 280, 250, 63), 36)
	for i in mini(target, 20):
		label_text("○", Rect2(704 + i % 10 * 43, 280 + i / 10 * 30, 42, 38), 28)
	var key: String = script_data.items[0]
	for i in count:
		picture_button(key, Rect2(463 + i % 10 * 70, 362 + i / 10 * 81, 66, 75), change_count.bind(-1))
	if script_data.get("slots", false) or count == 0:
		for i in mini(target, 10):
			label_text("○", Rect2(463 + i * 70, 362, 66, 75), 46).modulate.a = 0.35
	if count > 0:
		label_text(str(count) + "개", Rect2(470, 527, 180, 60), 45)
	picture_button(key, Rect2(706, 533, 137, 126), change_count.bind(1))
	button("하나 꺼내기", Rect2(447, 594, 250, 65), change_count.bind(-1))
	button("건네기  ✓", Rect2(865, 587, 319, 72), check_count)

func change_count(delta: int) -> void:
	if finished:
		return
	count = clampi(count + delta, 0, 20)
	save_state()
	show_task()
	if delta > 0 and count > 0:
		var names := ["하나","둘","셋","넷","다섯","여섯","일곱","여덟","아홉","열","열하나","열둘","열셋","열넷","열다섯","열여섯","열일곱","열여덟","열아홉","스물"]
		speak_text(names[count - 1])
	play_cue($Chime, POP)
	greet()

func check_count() -> void:
	if count == int(script_data.target):
		finish_page(true)
	else:
		helped = true
		$Order.text = "하나가 더 있네." if count > int(script_data.target) else "조금 더 놓아 볼까?"
		speak_text($Order.text)
		greet()

func build_quantity() -> void:
	var key: String = script_data.items[0]
	if script_data.mode == "quantity":
		for i in int(script_data.target):
			icon(key, Rect2(489 + i % 5 * 128, 290 + i / 5 * 94, 88, 85))
	else:
		for side in script_data.options.size():
			for i in int(script_data.options[side]):
				icon(key, Rect2(478 + side * 372 + i % 3 * 90, 295 + i / 3 * 80, 80, 80))
	var options: Array = script_data.options.duplicate()
	if script_data.mode == "quantity" and bool(state.get("variant", false)):
		options.reverse()
	for i in options.size():
		button(str(options[i]) if script_data.mode == "quantity" else "이쪽!", Rect2(465 + i * 245, 545, 222, 96), answer.bind(str(options[i])))

func build_choices() -> void:
	var key: String = script_data.items[0]
	if script_data.mode == "choose":
		var target: String = script_data.target
		current_voice = BOOK.data.items[target].voice
		speak_code(current_voice)
		if not sound_on or helped or not sound_on:
			icon(target, Rect2(754, 284, 132, 125))
	else:
		if not script_data.get("hide_picture", false) or helped or not sound_on:
			icon(key, Rect2(716, 276, 206, 157))
		if script_data.has("sequence") or script_data.has("symbol"):
			var text_value := str(script_data.get("symbol", ""))
			if script_data.has("sequence"):
				text_value = "   ".join(script_data.sequence)
			label_text(text_value, Rect2(474, 413, 690, 64), 46)
		elif not script_data.get("hide_picture", false) or helped or not sound_on:
			label_text(str(script_data.target), Rect2(470, 420, 690, 62), 48)
	var options: Array = script_data.get("options", script_data.items).duplicate()
	if bool(state.get("variant", false)):
		options.reverse()
	for i in options.size():
		var area := Rect2(474 + i * 350, 493, 310, 147)
		if script_data.mode == "choose":
			picture_button(str(options[i]), area, answer.bind(str(options[i])))
		else:
			button(str(options[i]), area, answer.bind(str(options[i])))

func answer(value: String) -> void:
	if finished:
		return
	if value != str(script_data.target):
		helped = true
		save_state()
		if BOOK.data.items.has(value):
			speak_code(BOOK.data.items[value].voice)
		else:
			speak_text("다시 해 볼까?")
		greet()
		return
	if current_picture:
		pulse(current_picture)
	finish_page(true)

func build_compose() -> void:
	label_text(str(script_data.target), Rect2(684, 275, 300, 72), 60)
	for i in script_data.parts.size():
		var area := Rect2(620 + i * 180, 366, 155, 110)
		if str(script_data.target) == "모":
			area = Rect2(740, 347 + i * 78, 170, 75)
		button(str(pieces[i]) if i < pieces.size() else "○", area, remove_piece.bind(i))
	for i in script_data.options.size():
		button(str(script_data.options[i]), Rect2(464 + i * 240, 529, 216, 108), add_piece.bind(str(script_data.options[i])))

func add_piece(value: String) -> void:
	if pieces.size() >= script_data.parts.size():
		return
	if value != script_data.parts[pieces.size()]:
		helped = true
		speak_text("다시 해 볼까?")
		return
	pieces.append(value)
	save_state()
	show_task()
	if pieces.size() == script_data.parts.size():
		finish_page(true)

func remove_piece(at: int) -> void:
	if not finished and at < pieces.size():
		pieces = pieces.slice(0, at)
		save_state()
		show_task()

func build_pattern() -> void:
	for i in script_data.sequence.size():
		icon(str(script_data.sequence[i]), Rect2(454 + i * 91, 323, 80, 85))
	label_text("?", Rect2(454 + script_data.sequence.size() * 91, 323, 84, 85))
	for i in script_data.options.size():
		picture_button(str(script_data.options[i]), Rect2(560 + i * 310, 490, 240, 160), answer.bind(str(script_data.options[i])))

func build_sort() -> void:
	if placed.size() >= script_data.items.size():
		finish_page(true)
		return
	selected_item = script_data.items[placed.size()]
	current_picture = icon(selected_item, Rect2(732, 286, 175, 160))
	for i in script_data.options.size():
		picture_button(str(script_data.options[i]), Rect2(500 + i * 340, 498, 290, 144), sort_to.bind(str(script_data.options[i])))

func sort_to(value: String) -> void:
	if value != selected_item:
		helped = true
		speak_text("같은 그림을 찾아보자.")
		return
	placed.append(value)
	save_state()
	show_task()

func build_orders() -> void:
	for side in 2:
		var quantity := int(placed[side]) if placed.size() > side else 0
		label_text("주문 " + str(script_data.targets[side]) + "개", Rect2(458 + side * 370, 282, 339, 66), 36)
		for i in quantity:
			icon(script_data.items[side], Rect2(466 + side * 370 + i * 63, 371, 61, 84))
		picture_button(script_data.items[side], Rect2(470 + side * 370, 508, 104, 102), order_change.bind(side, 1))
		button("꺼내기", Rect2(582 + side * 370, 514, 179, 80), order_change.bind(side, -1))
	button("손님에게 건네기  ✓", Rect2(696, 605, 400, 60), check_orders)

func order_change(side: int, delta: int) -> void:
	while placed.size() < 2:
		placed.append(0)
	placed[side] = clampi(int(placed[side]) + delta, 0, 5)
	save_state()
	show_task()

func check_orders() -> void:
	if placed.size() == 2 and int(placed[0]) == int(script_data.targets[0]) and int(placed[1]) == int(script_data.targets[1]):
		finish_page(true)
	else:
		helped = true
		speak_text("다시 해 볼까?")

func build_trace() -> void:
	if script_data.mode == "free":
		var pad := FreePad.new()
		pad.paper = $Listen.get_theme_stylebox("normal")
		canvas.add_child(pad)
		pad.position = Vector2(598, 290)
		pad.size = Vector2(585, 307)
		button("그림 다 그렸어  ✓", Rect2(770, 608, 409, 60), finish_page.bind(true))
	else:
		trace = TraceTwo.new()
		trace.glyph = str(script_data.target)
		trace.workbook_path = true
		trace.forgiving = true
		trace.paper = $Listen.get_theme_stylebox("normal")
		canvas.add_child(trace)
		trace.position = Vector2(648, 286)
		trace.size = Vector2(532, 349)
		trace.completed.connect(func(assisted: bool): helped = assisted; finish_page(true))
		label_text(trace.glyph, Rect2(440, 318, 190, 135), 82)
		button("같이 쓰자", Rect2(442, 555, 190, 79), trace.help_section)

func finish_page(celebrate: bool) -> void:
	if finished:
		return
	finished = true
	var observations := {"explore": "그림과 이름 카드를 만졌어요", "count": "주문만큼 담고 수량을 확인했어요",
		"choose": "그림 단서로 골랐어요" if state.get("visual_used", false) else "이름을 듣고 그림을 골랐어요",
		"match": "견본과 같은 글자를 골랐어요", "compose": "글자 조각을 순서대로 붙였어요",
		"quantity": "사물을 세고 숫자를 골랐어요", "compare": "두 수량을 비교했어요",
		"pattern": "반복되는 줄을 이어 놓았어요", "sort": "같은 그림끼리 나눴어요",
		"orders": "두 주문의 수량을 각각 맞췄어요", "trace": "손가락으로 따라 썼어요", "free": "자유롭게 그렸어요"}
	state["observation"] = observations.get(script_data.mode, "카드를 펼쳤어요")
	save_state()
	help_timer.stop()
	voice_timer.stop()
	$Momo.texture = CHEER
	if celebrate:
		greet()
		play_cue($Done, JINGLE)
	$Replay.show()
	lesson_done.emit(helped, state.get("visual_used", false) or script_data.mode in ["explore", "free"])

func repeat_line() -> void:
	if not is_instance_valid(canvas):
		return
	if intro_phase:
		speak_code(current_voice)
	elif script_data.mode == "explore":
		explore()
	else:
		speak_code(current_voice)
		if current_picture:
			pulse(current_picture)

func toggle_sound() -> void:
	super()
	voice_timer.stop()
	count_clock.stop()
	pending_voice = ""
	if not intro_phase and script_data.mode == "choose" and not finished:
		show_task()

func show_demo() -> void:
	if finished:
		return
	greet()
	if current_picture:
		pulse(current_picture)
	if is_instance_valid(trace):
		trace.replay_guide()

func _input(event: InputEvent) -> void:
	if not is_instance_valid(canvas) or intro_phase or finished or script_data.mode != "count":
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			input_origin = make_input_local(event).position
			for i in action_buttons.size():
				var node := action_buttons[i]
				if node.icon and node.get_global_rect().has_point(input_origin):
					input_index = i
					dragging_node = node
					old_position = node.position
					break
		elif is_instance_valid(dragging_node):
			var end_point: Vector2 = make_input_local(event).position
			var moved := end_point.distance_to(input_origin) > 38
			dragging_node.position = old_position
			dragging_node = null
			if moved:
				var to_tray := Rect2(440, 345, 750, 170).grow(26).has_point(end_point)
				var from_tray := input_origin.y < 520
				if not event.canceled and to_tray != from_tray:
					change_count(1 if to_tray else -1)
				get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and is_instance_valid(dragging_node):
		dragging_node.position = old_position + make_input_local(event).position - input_origin

func reset_drag() -> void:
	super()
	if is_instance_valid(dragging_node):
		dragging_node.position = old_position
	dragging_node = null
	input_index = -1

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT] and is_node_ready():
		voice_timer.stop()
		count_clock.stop()
		pending_voice = ""
	super(what)
