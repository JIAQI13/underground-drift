extends Node3D

const Route := preload("res://world/pass.gd")
const Run := preload("res://game/run.gd")
const Stage := preload("res://game/stage.gd")
const Powertrain := preload("res://audio/powertrain.gd")
const RaceHUD := preload("res://ui/race_hud.gd")

enum Phase { TITLE, COUNTDOWN, DRIVING, FINISHED }

var route := Route.new()
var sim: Run
var stage := Stage.new()
var audio := Powertrain.new()
var hud := RaceHUD.new()
var phase := Phase.TITLE
var demo := false
var paused := false
var muted := false
var _count_ticks := 0
var _focused := true


func _ready() -> void:
	add_child(stage)
	stage.build(route)
	stage.add_overlay(hud, 6)
	add_child(audio)
	get_window().focus_exited.connect(_focus_changed.bind(false))
	get_window().focus_entered.connect(_focus_changed.bind(true))
	_reset(Phase.DRIVING if "--demo" in OS.get_cmdline_user_args() else Phase.TITLE)


func _reset(next: Phase) -> void:
	sim = Run.new(route)
	phase = next
	demo = next == Phase.DRIVING
	paused = false
	_count_ticks = 3 * Engine.physics_ticks_per_second if phase == Phase.COUNTDOWN else 0
	# Clear the previous run's camera inertia and audio transients without rebuilding the pass.
	stage.pose(sim, 2.0)
	audio.set_quiet(true)
	_refresh()
	if phase == Phase.COUNTDOWN:
		audio.cue(false)


func _focus_changed(focused: bool) -> void:
	# An offline demo render has no driver and may never get window focus.
	if demo and OS.has_feature("movie"):
		return
	_focused = focused
	if not focused and phase in [Phase.COUNTDOWN, Phase.DRIVING]:
		paused = true
	_refresh()


func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo or not _focused:
		return
	match event.keycode:
		KEY_ENTER, KEY_KP_ENTER, KEY_W, KEY_UP:
			if phase in [Phase.TITLE, Phase.FINISHED]:
				_reset(Phase.COUNTDOWN)
		KEY_P, KEY_ESCAPE:
			if phase in [Phase.COUNTDOWN, Phase.DRIVING]:
				paused = not paused
				_refresh()
		KEY_R:
			_reset(Phase.DRIVING if demo else Phase.COUNTDOWN)
		KEY_V:
			_reset(Phase.TITLE if demo else Phase.DRIVING)
		KEY_M:
			muted = not muted
			_refresh()
		KEY_H:
			hud.cycle()
			_refresh()


func _refresh() -> void:
	audio.set_quiet(muted or paused or not _focused or phase == Phase.FINISHED)
	if paused:
		hud.show_pause(demo, muted)
		return
	match phase:
		Phase.TITLE:
			hud.show_title(route.length_m, muted)
		Phase.COUNTDOWN:
			hud.show_countdown(ceili(float(_count_ticks) / Engine.physics_ticks_per_second))
		Phase.DRIVING:
			hud.show_drive(sim, demo, muted)
		Phase.FINISHED:
			hud.show_finish(sim, demo)


func _pressed(key: Key, arrow: Key) -> float:
	return 1.0 if Input.is_key_pressed(key) or Input.is_key_pressed(arrow) else 0.0


func _physics_process(dt: float) -> void:
	if paused or phase == Phase.FINISHED:
		return
	if phase == Phase.COUNTDOWN:
		_count_ticks -= 1
		if _count_ticks % Engine.physics_ticks_per_second == 0:
			if _count_ticks == 0:
				phase = Phase.DRIVING
			audio.cue(phase == Phase.DRIVING)
			_refresh()
	elif phase == Phase.DRIVING:
		if demo:
			sim.tick(dt, 0, 0, 0, false, true)
		else:
			var axis := _pressed(KEY_D, KEY_RIGHT) - _pressed(KEY_A, KEY_LEFT)
			sim.tick(dt, axis, _pressed(KEY_W, KEY_UP), _pressed(KEY_S, KEY_DOWN),
				Input.is_key_pressed(KEY_SPACE))
		if sim.impact > 0.0:
			stage.bump(sim.impact)
			audio.impact(sim.impact)
		stage.pose(sim, dt)
		if sim.finished:
			phase = Phase.FINISHED
			_refresh()
			return
		hud.show_drive(sim, demo, muted)
	audio.feed(sim.rpm, sim.throttle, sim.speed, sim.slip, sim.gear, sim.gap, dt)
