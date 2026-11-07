extends SceneTree
const State = preload("res://game_state.gd")
const Scores = preload("res://high_scores.gd")
var failures := 0
func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var state := State.new()
	for round_index in range(3):
		check(state.start_round(), "Round starts")
		check(state.sequence.size() == 2, "Initial length")
		check(not state.choose(0), "Input blocked during countdown")
		state.stage = State.Stage.RECALL
		for orientation in state.sequence: state.choose(orientation)
	check(state.score == 30 and state.sequence_length == 3 and state.streak == 0, "Three successes raise difficulty")
	state.start_round()
	state.stage = State.Stage.RECALL
	state.choose((state.sequence[0] + 1) % 6)
	check(state.score == 30 and state.streak == 0, "Failure preserves score")
	state.reset()
	check(state.score == 0 and state.sequence_length == 2 and state.round_number == 0, "Reset")
	var repeated := false
	for attempt in range(100):
		state.stage = State.Stage.RESULT
		state.start_round()
		if state.sequence[0] == state.sequence[1]: repeated = true
	check(repeated, "Random generation allows repeats")
	var path := "user://test_scores.cfg"
	if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
	var scores := Scores.new(path)
	check(scores.record("Ada", 30) == OK, "Save score")
	check(scores.record("Bea", 50) == OK, "Save higher score")
	check(scores.record("", 10) == OK, "Save default name")
	check(not scores.qualifies(10), "Third-place tie does not qualify")
	var loaded := Scores.new(path)
	check(loaded.entries.size() == 3 and loaded.entries[0].name == "Bea" and loaded.entries[2].name == "Player", "Load sorted scores")
	DirAccess.remove_absolute(path)
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.scores = Scores.new("user://test_ui_scores.cfg")
	scene.countdown_seconds = 0.03
	scene.triangle_seconds = 0.03
	scene.gap_seconds = 0.03
	scene._start_round()
	check(scene.countdown.text == "3", "Countdown begins at 3")
	await create_timer(0.04).timeout
	check(scene.countdown.text == "2", "Countdown reaches 2")
	await create_timer(0.04).timeout
	check(scene.countdown.text == "1", "Countdown reaches 1")
	check(scene.choices.get_child(0).disabled, "Choices disabled during countdown")
	await create_timer(0.04).timeout
	check(scene.game.stage == State.Stage.PRESENT, "Presentation stage")
	check(scene.choices.get_child(0).disabled, "Choices disabled during presentation")
	await create_timer(0.3).timeout
	check(scene.game.stage == State.Stage.RECALL, "Recall after sequence")
	check(not scene.choices.get_child(0).disabled, "Recall enables choices")
	for orientation in scene.game.sequence: scene._choose(orientation)
	check(scene.game.score == 10 and scene.start.disabled and not scene.start.visible, "UI completes correct recall")
	check(is_equal_approx(scene.next_round_timer.wait_time, 1.5), "Result feedback lasts 1.5 seconds")
	var completed_round: int = scene.game.round_number
	for attempt in range(5):
		scene._choose(0)
		scene._start_round()
	check(scene.game.score == 10 and scene.game.round_number == completed_round, "Result blocks duplicate input and early starts")
	await create_timer(0.1).timeout
	check(scene.game.stage == State.Stage.RESULT, "Success feedback remains visible")
	await create_timer(1.45).timeout
	check(scene.game.round_number == completed_round + 1 and scene.game.stage == State.Stage.COUNTDOWN, "Success automatically starts one countdown")
	await create_timer(0.4).timeout
	check(scene.game.stage == State.Stage.RECALL, "Automatic round reaches recall")
	# Continue across difficulty progression without pressing Start Game again.
	scene.result_seconds = 0.05
	for success in range(2):
		for orientation in scene.game.sequence: scene._choose(orientation)
		await create_timer(0.55).timeout
		check(scene.game.stage == State.Stage.RECALL, "Continuous success returns to recall")
	check(scene.game.score == 30 and scene.game.sequence_length == 3, "Automatic rounds preserve progression")
	for orientation in scene.game.sequence: scene._choose(orientation)
	await create_timer(0.55).timeout
	check(scene.game.streak == 1, "Streak carries between automatic rounds")
	scene._choose((scene.game.sequence[0] + 1) % 6)
	check(scene.game.stage == State.Stage.RESULT and scene.game.score == 40 and scene.game.streak == 0 and scene.game.sequence_length == 3, "Failure resets only streak")
	var failed_round: int = scene.game.round_number
	for attempt in range(5): scene._choose(0)
	await create_timer(0.55).timeout
	check(scene.game.round_number == failed_round + 1 and scene.game.stage == State.Stage.RECALL and scene.game.score == 40, "Failure automatically starts exactly one new round")
	# Restart during the result delay must cancel the automatic transition.
	scene.result_seconds = 0.15
	scene._choose((scene.game.sequence[0] + 1) % 6)
	scene._toggle_mute()
	check(scene.audio.muted and not scene.audio.player.playing and scene.mute.text == "Unmute", "Mute stops audio")
	scene._toggle_mute()
	check(not scene.audio.muted and scene.audio.player.playing, "Unmute restores interaction sound")
	for angle in State.ORIENTATIONS:
		scene.triangle.angle = angle
		var points: PackedVector2Array = scene.triangle.vertices()
		check(((points[0] + points[1] + points[2]) / 3.0).distance_to(scene.triangle.size / 2.0) < 0.001, "Rotation around centroid")
		check((points[0] - scene.triangle.size / 2.0).distance_to(Vector2(0, -42).rotated(deg_to_rad(angle))) < 0.001, "Accurate orientation")
	scene._request_restart()
	check(scene.dialog.visible, "Qualifying score requests name before restart")
	await create_timer(0.2).timeout
	check(scene.game.stage == State.Stage.RESULT and scene.next_round_timer.is_stopped(), "Name dialog cancels automatic transition")
	scene._leave_score()
	await create_timer(0.2).timeout
	check(scene.game.score == 0 and scene.game.stage == State.Stage.MENU, "Restart clears game")
	scene._start_round()
	scene._request_restart()
	await create_timer(0.4).timeout
	check(scene.game.stage == State.Stage.MENU and not scene.triangle.visible, "Restart cancels pending presentation")
	scene._set_choices(true)
	for dimensions in [Vector2i(360, 480), Vector2i(720, 900), Vector2i(1200, 800)]:
		root.size = dimensions
		await process_frame
		await process_frame
		check(scene.choices.size.x <= scene.size.x, "Choices fit viewport width")
		for choice in scene.choices.get_children():
			check(choice.size.x >= 92 and choice.size.y >= 104, "Usable target size")
	scene.queue_free()
	await process_frame
	print("Orientation Memory tests: %d failure(s)" % failures)
	quit(0 if failures == 0 else 1)
