extends RefCounted
const Results = preload("res://session_results.gd")
var results := Results.new("triangle-orientation-memory")
## Orientation IDs index this catalog; future versions can extend it.
const ORIENTATIONS: Array[int] = [0, 45, 90, 135, 180, 225]
enum Stage { MENU, COUNTDOWN, PRESENT, RECALL, RESULT }
var stage := Stage.MENU
var sequence: Array[int] = []
var score := 0
var round_number := 0
var sequence_length := 2
var streak := 0
var cursor := 0
var last_correct := false
var difficulty: int:
	get: return sequence_length - 1

func reset() -> void:
	results.reset()
	stage = Stage.MENU
	sequence.clear()
	score = 0
	round_number = 0
	sequence_length = 2
	streak = 0
	cursor = 0

func start_round() -> bool:
	if stage != Stage.MENU and stage != Stage.RESULT:
		return false
	round_number += 1
	sequence.clear()
	for index in range(sequence_length):
		sequence.append(randi_range(0, ORIENTATIONS.size() - 1))
	cursor = 0
	stage = Stage.COUNTDOWN
	return true

func choose(index: int) -> bool:
	if stage != Stage.RECALL or index < 0 or index >= ORIENTATIONS.size():
		return false
	if index != sequence[cursor]:
		results.round_finished(false)
		last_correct = false
		streak = 0
		stage = Stage.RESULT
		return true
	cursor += 1
	if cursor == sequence.size():
		results.round_finished(true)
		last_correct = true
		score += 10
		streak += 1
		if streak == 3:
			sequence_length += 1
			streak = 0
		stage = Stage.RESULT
	return true

func export_session() -> bool:
	return results.finish_memory(score, {"round_number": round_number, "sequence_length": sequence_length,
		"streak": streak, "difficulty": difficulty})
