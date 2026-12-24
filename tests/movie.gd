extends SceneTree

const Scene := preload("res://game/main.tscn")

func _initialize() -> void:
	_record.call_deferred()

func _record() -> void:
	if not OS.has_feature("movie") or "--demo" not in OS.get_cmdline_user_args():
		printerr("Use --write-movie OUTPUT.avi --script res://tests/movie.gd -- --demo")
		quit(1)
		return
	var game := Scene.instantiate()
	root.add_child(game)
	while not game.sim.finished:
		await process_frame
	# Hold the result card while the movie mixer retires the looping voices.
	for voice in game.audio.get_children():
		if voice is AudioStreamPlayer:
			voice.stop()
	await create_timer(1.0).timeout
	print("Recorded %.3f s, %d contacts." % [game.sim.elapsed, game.sim.hits])
	quit()
