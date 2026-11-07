extends SceneTree
## Capture the real recall interface after playing the countdown and presentation.
func _initialize() -> void:
	call_deferred("capture")

func capture() -> void:
	root.size = Vector2i(720, 1100)
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene._start_round()
	while scene.game.stage != scene.State.Stage.RECALL:
		await process_frame
	await RenderingServer.frame_post_draw
	var error := root.get_texture().get_image().save_png("res://screenshots/gameplay.png")
	if error != OK:
		push_error("Could not save gameplay screenshot: %s" % error_string(error))
	quit(0 if error == OK else 1)
