extends "res://subject_card.gd"

const CATALOG := preload("res://activity_catalog.json")
const BAKERY := preload("res://art/bakery.webp")
const PROMPTS := {
	"match":"똑같은 그림을 톡!", "listen":"내가 말한 그림을 톡!",
	"label":"이름표 하나를 톡!", "bundles":"주문표만큼 들어 있는 걸 톡!",
	"listen_bundles":"내가 말한 만큼 있는 걸 톡!", "observe":"어떤 그림일까? 톡 눌러 봐.",
	"fill":"톡 눌러 담거나 옮겨 봐!", "dots":"아래에 점을 하나씩 콕!",
	"trace":"큰 점부터 손가락으로 쓱!", "pattern":"빈칸에 올 그림을 톡!",
	"match_row":"위랑 똑같은 줄을 톡!", "repair":"위랑 다른 그림을 톡!",
	"layout":"그림을 톡, 빈자리도 톡!", "how_many":"하나씩 세고 숫자를 톡!",
	"quantity_choice":"개수가 맞는 그림을 톡!"
}
const CELEBRATIONS := {
	"done": "우와, 해냈다!",
	"done_fill": "딱 맞게 담았네. 고마워!",
	"done_trace": "쓱쓱, 잘 그렸어!",
	"done_find": "찾았다! 잘 봤어."
}
const PawHint := preload("res://paw_hint.gd")
var cue_node: Control
var cue_tween: Tween
var quiet_timer: Timer
var venue := ""
var age := 4
var item_total := 0
var source_count := 0
var incoming := 0
var target_slots: Array[Button] = []
var marked := {}
var selected_item := ""
var task_board: Control
var stock: Button
var container: Button
var stock_line: Label
var order_line: Label
var confirm_fill: Button
var grab_source: Button
var grab_start := Vector2.ZERO
var moving: TextureRect
var quantity_task := false

func start_activity() -> void:
	if venue == "bakery":
		$Orchard.texture = BAKERY
	var title: String = TITLES.get(subject, "빵집" if venue == "bakery" else "과일 가게")
	if kind == "catalog_end":
		setup_board("오늘도 재밌었어! 또 놀자.", title, "")
		$Momo.texture = CHEER
		var offset := 818.0 - 72.0 * prizes.size()
		for i in prizes.size():
			var item: Dictionary = CATALOG.data[prizes[i]]
			var v = item.get("item", item.target)
			var r := Rect2(offset + i * 144, 402, 136, 127)
			if v is Array:
				v = v.front()
			if v is String and sprite(v) != null:
				picture(v, r)
			else:
				caption(str(item.target) if item.target is not Array else "완료", r)
		$Prompt.hide()
		$PromptCard.hide()
		$Replay.text = "또 놀기   →"
		$Replay.show()
		repeat_line()
		return
	lesson = CATALOG.data[kind]
	quantity_task = lesson.task == "fill"
	setup_board(lesson.order, title, PROMPTS[lesson.task])
	if subject in ["hangul", "english", "numbers"]:
		$Replay.text = "다음으로  →"
	$Order.add_theme_font_size_override("font_size", 30)
	$Order.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	match lesson.task:
		"trace": build_catalog_trace()
		"fill": build_fill()
		"dots": build_dots()
		"layout": build_layout()
		"repair": build_repair()
		"pattern", "match_row":
			var sample := Rect2(456, 308, 718, 115)
			if lesson.task == "pattern":
				sample.size.x -= 117
			task_board = picture_row(lesson.row, sample)
			if lesson.task == "pattern":
				focus_item = caption("?", Rect2(1066, 308, 108, 115))
			build_catalog_options()
		_:
			var sample = lesson.get("sample")
			if lesson.task in ["listen", "listen_bundles"]:
				focus_item = card("?", Rect2(692, 301, 250, 112), show_help)
			elif lesson.task == "how_many":
				focus_item = picture_row(copies("apple", int(sample)), Rect2(535, 292, 571, 140))
			elif sample is String and sprite(sample):
				focus_item = picture(sample, Rect2(719, 279, 196, 155))
			elif sample != null:
				focus_item = caption(str(sample), Rect2(573, 308, 491, 115))
			build_catalog_options()
	repeat_line()
	quiet_timer = Timer.new()
	quiet_timer.one_shot = true
	add_child(quiet_timer)
	quiet_timer.timeout.connect(model_gesture)
	quiet_timer.start(5.5)

func clear_gesture() -> void:
	if cue_tween:
		cue_tween.kill()
	if is_instance_valid(cue_node):
		cue_node.hide()
		cue_node.queue_free()
		cue_node = null

func model_gesture() -> void:
	if finished or lesson.is_empty():
		return
	clear_gesture()
	if lesson.task == "trace":
		trace.replay_guide()
		return
	var target: Control
	var destination: Vector2
	var wanted = lesson.target
	match lesson.task:
		"fill":
			target = confirm_fill if item_total == int(lesson.target) else (stock if item_total < int(lesson.target) else container)
		"repair":
			if not marked.has(lesson.position):
				target = target_slots[int(lesson.position)]
		"dots", "layout":
			for i in target_slots.size():
				if marked.has(i):
					continue
				if lesson.task == "dots":
					target = target_slots[i]
				else:
					wanted = lesson.row[i]
					if selected_item == wanted:
						target = target_slots[i]
				break
	if target == null:
		for choice in choices:
			if choice.get_meta("value") == wanted:
				target = choice
				break
	if not is_instance_valid(target) or not target.is_visible_in_tree():
		return
	var point := target.position + target.size * Vector2(0.80, 0.72)
	if quantity_task and target == stock:
		destination = container.get_rect().get_center()
		cue_node = picture(lesson.item, Rect2(point, Vector2(74, 74)))
		point -= cue_node.size * 0.5
		destination -= cue_node.size * 0.5
	else:
		destination = point
		point += Vector2(0, -18)
		cue_node = PawHint.new()
		put(cue_node, Rect2(point, Vector2.ZERO))
	cue_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cue_node.z_index = 4
	cue_node.position = point
	cue_node.modulate.a = 0.0
	cue_tween = create_tween().set_trans(Tween.TRANS_SINE)
	cue_tween.tween_property(cue_node, "modulate:a", 0.92, 0.20)
	cue_tween.tween_property(cue_node, "position", destination, 0.72)
	cue_tween.tween_interval(0.28)
	cue_tween.tween_property(cue_node, "modulate:a", 0.0, 0.28)
	cue_tween.tween_callback(cue_node.queue_free)

func sprite(key: String) -> Texture2D:
	if FRUIT.has(key):
		return FRUIT[key]
	var path_to_art := "res://art/" + key + ".webp"
	if ResourceLoader.exists(path_to_art, "Texture2D"):
		return load(path_to_art)
	return null

func picture(key: String, bounds: Rect2) -> TextureRect:
	var image := TextureRect.new()
	image.texture = sprite(key)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	put(image, bounds)
	return image

func copies(texture_key: String, amount: int) -> Array:
	var items := []
	items.resize(amount)
	items.fill(texture_key)
	return items

func picture_row(items: Array, bounds: Rect2, parent: Control = null) -> Control:
	var row := Control.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if parent:
		parent.add_child(row)
		row.position = bounds.position
		row.size = bounds.size
	else:
		put(row, bounds)
	var step := minf(bounds.size.x / items.size(), bounds.size.y)
	var start := (bounds.size.x - step * items.size()) / 2.0
	for i in items.size():
		var texture := TextureRect.new()
		texture.texture = sprite(items[i])
		texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		texture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(texture)
		texture.position = Vector2(start + i * step, (bounds.size.y - step) / 2)
		texture.size = Vector2(step, step)
	return row

func build_catalog_options() -> void:
	var options: Array = lesson.choices.duplicate()
	if swap_options:
		options.reverse()
	var width := 220 if options.size() == 3 else 316
	for i in options.size():
		var b := card("", Rect2(818 - options.size() * (width + 16) / 2.0 + i * (width + 16), 464, width, 156), pick_option.bind(options[i]))
		draw_option(b, options[i])
		b.set_meta("value", options[i])
		choices.append(b)

func draw_option(b: Button, value: Variant) -> void:
	b.text = ""
	if value is Array:
		var items: Array = value
		if value.size() == 2 and (value[1] is int or value[1] is float):
			items = copies(value[0], int(value[1]))
		picture_row(items, Rect2(Vector2(7, 7), b.size - Vector2(14, 14)), b)
	elif sprite(str(value)) and lesson.task != "label":
		b.icon = sprite(str(value))
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_constant_override("icon_max_width", 122)
	else:
		b.text = str(value)
		b.add_theme_font_size_override("font_size", 33)

func pick_option(value: Variant) -> void:
	if finished:
		return
	if lesson.task == "layout":
		selected_item = str(value)
		for choice in choices:
			choice.modulate = Color("#ffdc99") if choice.get_meta("value") == value else Color.WHITE
		return
	if lesson.task == "repair" and not marked.has(lesson.position):
		return
	if value != lesson.target:
		try_again()
		return
	for choice in choices:
		choice.disabled = true
		if choice.get_meta("value") != value:
			choice.hide()
		else:
			choice.add_theme_stylebox_override("disabled", $Listen.get_theme_stylebox("normal"))
			choice.add_theme_color_override("font_disabled_color", Color("#315548"))
			pulse(choice)
	if lesson.task in ["pattern", "repair"]:
		focus_item.hide()
		var result := picture(str(value), focus_item.get_rect().grow(-10))
		pulse(result)
	if lesson.task == "observe":
		focus_item.hide()
		pulse(picture(str(value), Rect2(719, 279, 196, 155)))
	elif lesson.task == "label":
		pulse(caption(str(value), Rect2(720, 395, 192, 58)))
	complete()

func build_catalog_trace() -> void:
	var original: String = lesson.item
	if not original.is_empty() and int(lesson.count) > 0:
		picture_row(copies(original, int(lesson.count)), Rect2(427, 360, 217, 155))
	elif not original.is_empty():
		picture(original, Rect2(450, 324, 172, 193))
	else:
		caption(lesson.target, Rect2(454, 354, 178, 156))
	trace = TraceTwo.new()
	trace.glyph = lesson.target
	trace.forgiving = age <= 3
	trace.paper = $Listen.get_theme_stylebox("normal")
	put(trace, Rect2(659, 292, 532, 349))
	trace.completed.connect(writing_done)
	help_button = card("같이 쓰자", Rect2(438, 565, 210, 72), trace.help_section)
	help_button.add_theme_font_size_override("font_size", 26)

func build_dots() -> void:
	var n: int = int(lesson.target)
	for i in n:
		var x := 818.0 - n * 110.0 + i * 220
		picture(lesson.item, Rect2(x+25, 298, 160, 160))
		target_slots.append(card("○", Rect2(x+32, 470, 146, 125), stamp.bind(i)))

func stamp(i: int) -> void:
	if finished or marked.has(i):
		return
	marked[i] = true
	target_slots[i].text = "●"
	pulse(target_slots[i])
	play_cue($Chime, POP)
	if marked.size() == target_slots.size():
		complete()

func build_fill() -> void:
	item_total = int(lesson.start)
	source_count = int(lesson.available)
	order_line = caption("", Rect2(495, 295, 239, 76))
	order_line.add_theme_font_size_override("font_size", 27)
	picture_row(copies(lesson.item, int(lesson.target)), Rect2(772, 294, 370, 79))
	container = card("", Rect2(485, 398, 280, 156), take_out)
	container.add_theme_stylebox_override("disabled", $Listen.get_theme_stylebox("normal"))
	container.add_theme_color_override("icon_disabled_color", Color.WHITE)
	container.icon = sprite("bag" if lesson.vessel == "봉투" else "basket")
	container.expand_icon = true
	container.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	container.add_theme_constant_override("icon_max_width", 153)
	stock = card("", Rect2(885, 398, 269, 156), add_one)
	# Pointer input is handled by the tap and drop gesture below. Keep keyboard activation.
	stock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stock.add_theme_stylebox_override("disabled", $Listen.get_theme_stylebox("normal"))
	stock_line = caption("", Rect2(917, 569, 207, 70))
	stock_line.add_theme_font_size_override("font_size", 25)
	confirm_fill = card("다 담았어", Rect2(494, 570, 262, 69), submit_fill)
	confirm_fill.add_theme_font_size_override("font_size", 28)
	refresh_fill()

func refresh_fill() -> void:
	var target: int = int(lesson.target)
	order_line.text = "%s   %d / %d" % [lesson.vessel, item_total, target]
	stock_line.text = "남은 것  %d" % source_count
	stock.disabled = source_count == 0
	container.disabled = item_total == 0
	for holder in [container, stock]:
		for child in holder.get_children():
			holder.remove_child(child)
			child.queue_free()
	var visible_total := maxi(0, item_total - incoming)
	if visible_total > 0:
		picture_row(copies(lesson.item, visible_total), Rect2(12, 12, 256, 65), container)
	if source_count > 0:
		picture_row(copies(lesson.item, source_count), Rect2(12, 8, 245, 140), stock)

func add_one(origin := Vector2.ZERO) -> void:
	if finished or source_count == 0:
		return
	item_total += 1
	source_count -= 1
	animate_delivery(origin if origin != Vector2.ZERO else stock.get_rect().get_center())
	refresh_fill()
	update_fill_prompt()
	play_cue($Chime, POP)
	if item_total == int(lesson.target) and (age == 2 or kind == "F4-M1"):
		submit_fill()

func animate_delivery(origin: Vector2) -> void:
	incoming += 1
	var fruit := picture(lesson.item, Rect2(origin - Vector2(34, 34), Vector2(68, 68)))
	fruit.z_index = 5
	var destination := container.position + Vector2(106, 12)
	var midpoint := fruit.position.lerp(destination, 0.50) - Vector2(0, 30)
	var flight := fruit.create_tween().set_trans(Tween.TRANS_SINE)
	flight.tween_property(fruit, "position", midpoint, 0.15)
	flight.tween_property(fruit, "position", destination, 0.17)
	flight.tween_callback(func():
		fruit.queue_free()
		incoming -= 1
		refresh_fill()
		pulse(container)
	)

func take_out() -> void:
	if finished or item_total == 0:
		return
	item_total -= 1
	source_count += 1
	refresh_fill()
	update_fill_prompt()
	pulse(stock)

func update_fill_prompt() -> void:
	if item_total == int(lesson.target):
		$Prompt.text = "다 담았어! 아래를 톡 눌러 봐."
	elif item_total > int(lesson.target):
		$Prompt.text = "%s를 눌러서 하나씩 빼 봐." % lesson.vessel if lesson.vessel == "봉투" else "바구니를 눌러서 하나씩 빼 봐."
	else:
		$Prompt.text = PROMPTS.fill

func submit_fill() -> void:
	if item_total == int(lesson.target):
		complete()
	else:
		$Prompt.text = "하나씩 더 담아 볼까?" if item_total < int(lesson.target) else "하나씩 빼 볼까?"
		try_again("fill_more" if item_total < int(lesson.target) else "fill_less")

func build_layout() -> void:
	var vertical: bool = lesson.vertical
	var count: int = lesson.row.size()
	var slots := maxi(2, count) if vertical else count
	var left := 818.0 - (count * 216.0 - 14.0) / 2.0
	for i in slots:
		var origin := Vector2(717, 279 + i * 90) if vertical else Vector2(left + 216 * i, 312)
		if i < count:
			picture(lesson.row[i], Rect2(origin, Vector2(80, 80)))
		target_slots.append(card("□", Rect2(origin + Vector2(110, 0), Vector2(92, 80)), place_item.bind(i)))
	build_catalog_options()

func place_item(i: int) -> void:
	if finished or selected_item.is_empty() or marked.has(i):
		return
	if i >= lesson.row.size() or selected_item != lesson.row[i]:
		try_again()
		return
	marked[i] = true
	draw_option(target_slots[i], selected_item)
	pulse(target_slots[i])
	if marked.size() == lesson.row.size():
		complete()

func build_repair() -> void:
	picture_row(lesson.row, Rect2(472, 286, 690, 79))
	var left: float = 818.0 - lesson.row.size() * 105 / 2
	for i in lesson.broken.size():
		var b := card("", Rect2(left + i * 105, 365, 99, 85), find_wrong.bind(i))
		draw_option(b, lesson.broken[i])
		target_slots.append(b)
	build_catalog_options()
	for b in choices:
		b.hide()

func find_wrong(i: int) -> void:
	if finished or marked.has(lesson.position):
		return
	if i != int(lesson.position):
		try_again()
		return
	marked[lesson.position] = true
	focus_item = target_slots[i]
	focus_item.icon = null
	focus_item.text = "?"
	for b in choices:
		b.show()
	$Prompt.text = "여기에 들어갈 그림을 톡!"

func show_help(record_help := true) -> void:
	if finished:
		return
	helped = helped or record_help
	if lesson.task in ["listen", "listen_bundles"]:
		if focus_item.get_child_count() == 0 and focus_item.icon == null:
			draw_option(focus_item, lesson.target)
		$Prompt.text = "위랑 똑같은 그림을 찾아보자."
	elif lesson.task == "trace":
		trace.replay_guide()
	elif quantity_task:
		if item_total == int(lesson.target):
			pulse(confirm_fill)
		else:
			pulse(stock if item_total < int(lesson.target) else container)
	elif lesson.task in ["layout", "repair", "dots"]:
		for slot in target_slots:
			pulse(slot)
	elif lesson.task == "observe" and focus_item:
		var correct_texture: Texture2D = sprite(lesson.target)
		if focus_item.texture != correct_texture:
			var fade := create_tween()
			fade.tween_property(focus_item, "modulate:a", 0.0, 0.17)
			fade.tween_callback(func(): focus_item.texture = correct_texture)
			fade.tween_property(focus_item, "modulate:a", 1.0, 0.22)
	elif focus_item:
		pulse(focus_item)
	elif task_board:
		pulse(task_board)

func try_again(voice_key := "hint") -> void:
	greet()
	show_help()
	model_gesture()
	play_line(voice_key)

func repeat_line() -> void:
	if kind == "catalog_end":
		play_line("finish")
	elif finished:
		play_line(celebration_key())
	else:
		if not sound_on:
			demonstrate()
		if is_instance_valid(quiet_timer):
			model_gesture()
		play_line(lesson.get("voice", kind))

func demonstrate() -> void:
	if finished or lesson.is_empty():
		return
	if lesson.task in ["listen", "listen_bundles"] or quantity_task or lesson.task in ["trace", "dots", "layout", "repair"]:
		show_help(false)
	elif focus_item:
		pulse(focus_item)
	elif task_board:
		pulse(task_board)

func celebration_key() -> String:
	match lesson.task:
		"fill": return "done_fill"
		"trace": return "done_trace"
		"match", "listen", "listen_bundles", "label", "observe": return "done_find"
		_: return "done"

func complete() -> void:
	if finished:
		return
	finished = true
	clear_gesture()
	if quiet_timer:
		quiet_timer.stop()
	var voice_key := celebration_key()
	$Order.text = CELEBRATIONS[voice_key]
	$Momo.texture = CHEER
	greet()
	award_sticker()
	play_cue($Done, JINGLE)
	play_line(voice_key)
	$Prompt.hide()
	$PromptCard.hide()
	$Replay.show()

func award_sticker() -> void:
	var sticker := Panel.new()
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color("#fff1bb")
	paper.border_color = Color("#dca858")
	paper.set_border_width_all(4)
	paper.set_corner_radius_all(52)
	paper.shadow_color = Color(0.28, 0.16, 0.05, 0.16)
	paper.shadow_size = 3
	sticker.add_theme_stylebox_override("panel", paper)
	sticker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	put(sticker, Rect2(844, 125, 102, 102))
	var emblem := TextureRect.new()
	emblem.texture = ICONS.get(subject, APPLE)
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sticker.add_child(emblem)
	emblem.position = Vector2(14, 14)
	emblem.size = Vector2(74, 74)
	sticker.pivot_offset = sticker.size / 2
	sticker.scale = Vector2(0.45, 0.45)
	sticker.rotation = -0.18
	var stamp := sticker.create_tween().set_parallel(true)
	stamp.tween_property(sticker, "scale", Vector2.ONE, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	stamp.tween_property(sticker, "rotation", 0.05, 0.38)

func play_line(key: String) -> void:
	stop_voice()
	if not sound_on:
		return
	var wav := "res://sound/catalog/" + key + ".wav"
	if ResourceLoader.exists(wav):
		play_cue($Voice, load(wav))

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if quiet_timer:
			quiet_timer.stop()
		clear_gesture()
	if not quantity_task or finished or not is_instance_valid(stock) or not event is InputEventMouse:
		return
	var point: Vector2 = make_input_local(event).position
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			reset_drag()
			if source_count > 0 and stock.get_rect().has_point(point):
				grab_source = stock
				grab_start = point
		elif not event.pressed and grab_source:
			var should_add: bool = not event.canceled and (container.get_rect().grow(24).has_point(point) or point.distance_to(grab_start) < 18)
			reset_drag()
			if should_add:
				add_one(point)
			get_viewport().set_input_as_handled()
			return
	elif event is InputEventMouseMotion and grab_source and point.distance_to(grab_start) >= 18:
		if not moving:
			moving = picture(lesson.item, Rect2(point - Vector2(54, 54), Vector2(108, 108)))
			moving.z_index = 5
		moving.position = point - moving.size / 2
	if grab_source:
		get_viewport().set_input_as_handled()

func reset_drag() -> void:
	grab_source = null
	if is_instance_valid(moving):
		moving.hide()
		moving.queue_free()
		moving = null
