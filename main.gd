extends Control
const Visuals = preload("res://visuals.gd")
const Triangle = preload("res://triangle.gd")
const State = preload("res://game_state.gd")
const Scores = preload("res://high_scores.gd")
const Sound = preload("res://feedback_audio.gd")
var game := State.new()
var scores := Scores.new()
var audio := Sound.new()
var stats: Label
var instruction: Label
var feedback: Label
var countdown: Label
var triangle: Control
var choices: GridContainer
var start: Button
var restart: Button
var mute: Button
var leaderboard: Label
var dialog: ConfirmationDialog
var player_name: LineEdit
var save_error: Label
var generation := 0
var pending_restart := false
var submitted := false
var countdown_seconds := 1.0
var triangle_seconds := 0.85
var gap_seconds := 0.25
var result_seconds := 1.5
var next_round_timer := Timer.new()

func label(text_value: String, font_size: int = 18) -> Label:
	var node := Label.new()
	node.text = text_value
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.add_theme_font_size_override("font_size", font_size)
	return node

func button(text_value: String, action: Callable) -> Button:
	var node := Button.new()
	node.text = text_value
	node.custom_minimum_size.y = 46
	node.pressed.connect(action)
	return node

var cover := preload("res://presentation/panel.gd").new()

const UI = preload("res://play/kit.gd")
var sequence_bar: Control
var dashboard: Control
var dial: PanelContainer

func _ready() -> void:
	Visuals.apply(self)
	add_child(audio)
	next_round_timer.one_shot = true
	next_round_timer.timeout.connect(_start_round)
	add_child(next_round_timer)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	scroll.add_child(margin)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	margin.add_child(content)
	var toolbar := HBoxContainer.new()
	content.add_child(toolbar)
	var heading := UI.header(toolbar,"Triangle Orientation Memory","SPATIAL MEMORY")
	heading.custom_minimum_size.x = 462
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mute = button("Mute", _toggle_mute)
	toolbar.add_child(mute)
	dashboard = UI.layer(content,60)
	sequence_bar = UI.layer(content,32)
	stats = label("", 14)
	stats.add_theme_color_override("font_color", Color("9cb5c9"))
	content.add_child(stats)
	stats.hide()
	instruction = label("Remember the rotations. Repeat the order.")
	content.add_child(instruction)
	var arena := PanelContainer.new()
	dial = arena
	arena.custom_minimum_size.y = 270
	arena.draw.connect(_draw_dial)
	arena.resized.connect(arena.queue_redraw)
	arena.add_theme_stylebox_override("panel", Visuals.box("1c2a36", "334657"))
	content.add_child(arena)
	triangle = Control.new()
	triangle.set_script(Triangle)
	arena.add_child(triangle)
	countdown = label("Ready", 42)
	countdown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arena.add_child(countdown)
	choices = GridContainer.new()
	choices.columns = 3
	choices.add_theme_constant_override("h_separation", 12)
	choices.add_theme_constant_override("v_separation", 12)
	content.add_child(choices)
	for index in State.ORIENTATIONS.size():
		var choice := button("", _choose.bind(index))
		choice.custom_minimum_size = Vector2(92, 104)
		choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		choice.tooltip_text = "%d° clockwise · key %d" % [State.ORIENTATIONS[index], index + 1]
		choice.accessibility_name = "%d degrees clockwise" % State.ORIENTATIONS[index]
		var icon := Control.new()
		icon.set_script(Triangle)
		icon.angle = State.ORIENTATIONS[index]
		choice.add_child(icon)
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		UI.card(choice,18)
		choice.draw.connect(_keycap.bind(choice,index+1))
		choices.add_child(choice)
	feedback = label("Start with two orientations. Three successes increase the length.", 16)
	feedback.custom_minimum_size.y = 48
	content.add_child(feedback)
	start = button("Start Game", _start_round)
	content.add_child(start)
	restart = button("Restart Game", _request_restart)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation",16)
	content.add_child(actions)
	actions.add_child(restart)
	var finish := button("Finish Game / Save Score", _finish_game)
	actions.add_child(finish)
	var board := PanelContainer.new()
	board.add_theme_stylebox_override("panel", Visuals.box("1c2a36", "334657"))
	content.add_child(board)
	leaderboard = label("", 16)
	board.add_child(leaderboard)
	content.add_child(label("0° points up • rotations clockwise • keys 1–6 or Tab + Enter", 13))
	dialog = ConfirmationDialog.new()
	dialog.title = "New Top 3 High Score"
	dialog.ok_button_text = "Save Score"
	dialog.cancel_button_text = "Skip"
	dialog.dialog_hide_on_ok = false
	dialog.min_size = Vector2i(320, 210)
	add_child(dialog)
	var form := VBoxContainer.new()
	dialog.add_child(form)
	form.add_child(label("Enter your name to save this game's score.", 16))
	player_name = LineEdit.new()
	player_name.placeholder_text = "Player"
	player_name.max_length = 24
	form.add_child(player_name)
	save_error = label("", 14)
	form.add_child(save_error)
	dialog.confirmed.connect(_save_score)
	dialog.canceled.connect(_leave_score)
	player_name.text_submitted.connect(func(_value: String): _save_score())
	_update_board()
	_menu()
	finish.icon = preload("res://presentation/check.svg")
	restart.icon = preload("res://presentation/arrow.svg")
	start.icon = preload("res://presentation/level.svg")
	cover.setup(self, "Triangle Orientation Memory", "Remember each orientation. Repeat the order with the buttons or keys 1–6.", ["Watch","Remember","Repeat"], _start_round, [], false, "Scores & sound")

func _update_stats() -> void:
	UI.metrics(dashboard,[[UI.STEP,"Level",game.difficulty],[UI.SCORE,"Points",game.score],[UI.HIT,"Correct",game.results.correct],[UI.MISS,"Errors",game.results.incorrect],[UI.LOGO,"Round",game.round_number],[UI.STEP,"Streak","%d / 3" % game.streak]])
	stats.text = "SCORE %d  /  ROUND %d  /  DIFFICULTY %d\n%d orientations · %d/3 consecutive successes" % [game.score, game.round_number, game.difficulty, game.sequence_length, game.streak]

func _set_choices(enabled: bool) -> void:
	choices.visible = enabled
	dial.custom_minimum_size.y = 110 if enabled else 270
	dial.queue_redraw()
	for choice in choices.get_children():
		choice.disabled = not enabled
		choice.modulate = Color.WHITE

func _menu() -> void:
	leaderboard.get_parent().show()
	sequence_bar.hide()
	UI.clear_feedback(feedback)
	_update_stats()
	_set_choices(false)
	triangle.hide()
	countdown.text = "Ready"
	countdown.show()
	start.show()
	start.text = "Start Game"
	start.disabled = false
	instruction.text = "Remember the rotations. Repeat the order."
	feedback.text = "Start with two orientations. Three successes increase the length."
	feedback.modulate = Color.WHITE
	start.grab_focus()

func _start_round() -> void:
	if dialog.visible or not next_round_timer.is_stopped() or not game.start_round():
		return
	cover.close()
	leaderboard.get_parent().hide()
	UI.clear_feedback(feedback)
	sequence_bar.show()
	UI.rail(sequence_bar,0,game.sequence.size(),"Memorize")
	audio.play_click()
	generation += 1
	var token := generation
	_update_stats()
	start.disabled = true
	start.hide()
	_set_choices(false)
	triangle.hide()
	feedback.modulate = Color.WHITE
	instruction.text = "Watch the center. Remember each orientation."
	feedback.text = "Selections unlock after the entire sequence."
	countdown.show()
	for number in [3, 2, 1]:
		countdown.text = str(number)
		await get_tree().create_timer(countdown_seconds).timeout
		if token != generation: return
	countdown.hide()
	game.stage = State.Stage.PRESENT
	for index in game.sequence.size():
		UI.rail(sequence_bar,index+1,game.sequence.size(),"Memorize")
		triangle.angle = State.ORIENTATIONS[game.sequence[index]]
		triangle.show()
		feedback.text = "Memorize %d of %d" % [index + 1, game.sequence.size()]
		await get_tree().create_timer(triangle_seconds).timeout
		if token != generation: return
		triangle.hide()
		await get_tree().create_timer(gap_seconds).timeout
		if token != generation: return
	UI.rail(sequence_bar,0,game.sequence.size(),"Recall")
	game.stage = State.Stage.RECALL
	countdown.text = "Your turn"
	countdown.show()
	instruction.text = "Repeat the orientations in the same order."
	feedback.text = "Choose orientation 1 of %d" % game.sequence.size()
	_set_choices(true)
	choices.get_child(0).grab_focus()

func _choose(index: int) -> void:
	if dialog.visible or not game.choose(index): return
	UI.rail(sequence_bar,game.cursor,game.sequence.size(),"Recall")
	for choice in choices.get_children(): choice.modulate = Color.WHITE
	choices.get_child(index).modulate = Color("a8c8df")
	if game.stage == State.Stage.RESULT:
		_set_choices(false)
		_update_stats()
		UI.feedback(feedback,game.last_correct)
		if game.last_correct:
			audio.play_correct()
			countdown.text = "Success!"
			feedback.text = "+10 points! Ready for %d orientations." % game.sequence_length
		else:
			audio.play_wrong()
			countdown.text = "Try again"
			feedback.text = "Incorrect at step %d. Your %d points are kept." % [game.cursor + 1, game.score]
		instruction.text = "Next round starts shortly."
		next_round_timer.start(result_seconds)
	else:
		audio.play_click()
		feedback.text = "Selected %d of %d. Choose orientation %d." % [game.cursor, game.sequence.size(), game.cursor + 1]

func _toggle_mute() -> void:
	audio.set_muted(not audio.muted)
	mute.text = "Unmute" if audio.muted else "Mute"
	if not audio.muted: audio.play_click()

func _request_restart() -> void:
	_end_session(true)

func _finish_game() -> void:
	_end_session(false)

func _end_session(restarting: bool) -> void:
	if dialog.visible: return
	game.export_session()
	audio.play_click()
	generation += 1
	next_round_timer.stop()
	_set_choices(false)
	pending_restart = restarting
	if not submitted and scores.qualifies(game.score):
		start.disabled = true
		player_name.text = ""
		save_error.text = ""
		dialog.popup_centered()
		player_name.grab_focus()
	else:
		_complete_session()

func _save_score() -> void:
	var error := scores.record(player_name.text, game.score)
	if error != OK:
		save_error.text = "Could not save. Try again or choose Skip."
		return
	submitted = true
	_update_board()
	dialog.hide()
	_complete_session()

func _leave_score() -> void:
	dialog.hide()
	_complete_session()

func _complete_session() -> void:
	cover.summary(game.results.correct,game.results.incorrect,game.score)
	game.reset()
	submitted = false
	_menu()
	cover.launch.grab_focus()
	if pending_restart:
		feedback.text = "Game reset. Start Game when ready."
	pending_restart = false

func _update_board() -> void:
	leaderboard.text = "TOP 3 HIGH SCORES"
	for index in range(3):
		var entry: Dictionary = scores.entries[index] if index < scores.entries.size() else {}
		leaderboard.text += "\n%d. %s    %s" % [index + 1, entry.get("name", "—"), str(entry.get("score", "—"))]
	if scores.load_error != OK:
		leaderboard.text += "\nCould not load saved scores."

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and not dialog.visible:
		if event.keycode >= KEY_1 and event.keycode <= KEY_6:
			_choose(event.keycode - KEY_1)
			get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_WM_GO_BACK_REQUEST:
		game.export_session()

func _draw_dial():
	# Concentric, uninterrupted rings give no angular references.
	if choices.visible: return
	var center := dial.size/2
	for radius in [102,112]:
		dial.draw_arc(center,radius,0,TAU,160,Color("3a5368"),1.5,true)
	dial.draw_circle(center,98,Color("192836"))

func _keycap(b: Button, key: int):
	b.draw_style_box(UI.box(Color("1a3043"),UI.LINE,7),Rect2(10,10,26,26))
	UI.text(b,str(key),10,29,14,UI.MUTED,26)
