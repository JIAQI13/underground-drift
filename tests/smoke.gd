extends SceneTree

const Main := preload("res://game/main.gd")
const Scene := preload("res://game/main.tscn")
const Phase := Main.Phase
const Mode := Main.RaceHUD.Mode

var game: Main
var failures := 0
var checks := 0


func _initialize() -> void:
	_smoke.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", label)


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _tap(code: Key) -> void:
	_key(code, true)
	_key(code, false)


func _step(ticks: int) -> void:
	for i in ticks:
		game._physics_process(1.0 / Engine.physics_ticks_per_second)


func _smoke() -> void:
	game = Scene.instantiate()
	root.add_child(game)
	# Drive the actual controller at fixed dt, independently of headless frame rate.
	game.set_physics_process(false)
	await process_frame
	var hz := Engine.physics_ticks_per_second
	var hud := game.hud
	var engine := game.audio.get_node("Exhaust") as AudioStreamPlayer
	if "--demo" in OS.get_cmdline_user_args():
		_check(game.demo and game.phase == Phase.DRIVING, "CLI direct demo")
		_tap(KEY_V)
	_step(10)
	_check(game.phase == Phase.TITLE and game.sim.elapsed == 0, "stationary title")
	_check(game.stage.camera.current and hud.get_parent().layer == 6, "cockpit and HUD")
	_check("4.178" in hud.lines[0] and engine.volume_linear > 0, "route and idle sound")
	_key(KEY_W, true)
	_check(game.phase == Phase.COUNTDOWN and hud.clock == "3", "W starts countdown")
	_step(hz)
	_check(hud.clock == "2", "second cue")
	_tap(KEY_P)
	_step(hz)
	_check(game.paused and engine.stream_paused, "pause countdown and sound")
	_tap(KEY_ESCAPE)
	_step(hz)
	_check(hud.clock == "1", "resume countdown")
	_step(hz)
	_check(game.phase == Phase.DRIVING and game.sim.elapsed == 0, "launch after three active seconds")
	_step(3 * hz)
	_key(KEY_W, false)
	_check(game.sim.speed > 15 and game.stage.camera.position.z < -5, "held throttle and camera")
	_check(hud.clock == "0:03" and hud.heading.is_empty() and hud.lines.is_empty(), "timer only")
	_key(KEY_A, true)
	_key(KEY_SPACE, true)
	_step(hz / 3)
	_key(KEY_SPACE, false)
	_key(KEY_A, false)
	_check(game.sim.steer < 0 and game.sim.drift_points > 0, "left handbrake slide")
	_key(KEY_RIGHT, true)
	_key(KEY_DOWN, true)
	_step(hz / 3)
	_key(KEY_RIGHT, false)
	_key(KEY_DOWN, false)
	_check(game.sim.steer > 0 and game.sim.brake > 0, "right and foot brake")
	_tap(KEY_H)
	_check(hud.mode == Mode.DETAIL and not hud.lines.is_empty(), "detail")
	_tap(KEY_H)
	_check(hud.mode == Mode.HIDDEN and not hud.visible, "no HUD")
	_tap(KEY_H)
	_check(hud.mode == Mode.TIMER and hud.visible and hud.lines.is_empty(), "restore timer")
	_tap(KEY_M)
	_check(game.muted and engine.stream_paused, "mute")
	var before := game.sim.elapsed
	root.focus_exited.emit()
	root.focus_entered.emit()
	_step(hz)
	_check(game.paused and game.sim.elapsed == before, "focus loss requires explicit resume")
	_tap(KEY_P)
	_check(not game.paused and engine.stream_paused, "mute survives resume")
	_tap(KEY_M)
	_check(not engine.stream_paused, "unmute")
	_tap(KEY_R)
	_check(game.phase == Phase.COUNTDOWN and game.sim.s == 0 and game.sim.elapsed == 0, "retry")
	_step(3 * hz)
	game.sim.s = game.route.length_m - 0.05
	game.sim.rival_s = game.sim.s - 12
	game.sim.speed = 20
	_step(1)
	_check(game.sim.finished and game.phase == Phase.FINISHED and hud.heading == "FINISH", "finish")
	_check("率先过线" in hud.lines[0], "win result")
	_tap(KEY_ENTER)
	_check(game.phase == Phase.COUNTDOWN and not game.sim.finished, "Enter retries")
	_step(3 * hz)
	game.sim.s = game.route.length_m - 0.05
	game.sim.rival_s = game.sim.s + 12
	game.sim.speed = 20
	_step(1)
	_check(game.sim.finished and not game.sim.won and "对手先到" in hud.lines[0], "loss result")
	_tap(KEY_V)
	_check(game.demo and game.phase == Phase.DRIVING, "V starts demo")
	for i in 300:
		if game.sim.finished:
			break
		_step(hz)
		if i == 48:
			_check(hud.clock == "0:49", "camera timestamp")
		await process_frame
	_check(game.sim.finished and game.phase == Phase.FINISHED and "演示结束" in hud.lines[0], "demo result")
	var finish_time := game.sim.elapsed
	_step(hz)
	_check(game.sim.elapsed == finish_time and engine.stream_paused, "finish freezes time and audio")
	print("Demo: %.0f m, %.3f s, %d hits" % [game.sim.s, finish_time, game.sim.hits])
	_tap(KEY_V)
	_check(game.phase == Phase.TITLE and not game.demo, "V returns to seat")
	_tap(KEY_UP)
	_check(game.phase == Phase.COUNTDOWN, "up starts")
	game.queue_free()
	await process_frame
	await create_timer(0.1).timeout
	print("Main smoke: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
