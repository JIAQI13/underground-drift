extends Node

## In-cabin mix. Feed from the driving simulation; no audio buffers on the hot path.
const Bank := preload("res://audio/powertrain_bank.gd")
const SHIFT_TIME := 0.16
static var _bank: Bank

var _exhaust: AudioStreamPlayer
var _intake: AudioStreamPlayer
var _road: AudioStreamPlayer
var _wind: AudioStreamPlayer
var _rubber: AudioStreamPlayer
var _squeal: AudioStreamPlayer
var _rival: AudioStreamPlayer
var _shift: AudioStreamPlayer
var _contact: AudioStreamPlayer
var _signal: AudioStreamPlayer
var _loops: Array[AudioStreamPlayer] = []

var _quiet := false
var _sampled := false
var _fade := 0.0
var _rpm := 900.0
var _load := 0.0
var _speed := 0.0
var _slip := 0.0
var _gear := 0
var _shift_left := 0.0
var _downshift := false
var _last_gap := 0.0
var _relative_speed := 0.0
var _proximity := 0.0
var _scrape := 0.0
var _last_contact_ms := -1000
var _hit_strength := 0.0


func _ready() -> void:
	if _bank == null:
		_bank = Bank.new()
	_exhaust = _player("Exhaust", _bank.exhaust)
	_intake = _player("Intake", _bank.intake)
	_road = _player("Road", _bank.road)
	_wind = _player("Wind", _bank.wind)
	_rubber = _player("Rubber", _bank.rubber)
	_squeal = _player("Squeal", _bank.squeal)
	_rival = _player("Rival", _bank.exhaust)
	_shift = _player("Transmission", _bank.shift)
	_contact = _player("Contact", _bank.contact)
	_signal = _player("Countdown", _bank.count)
	for voice in _loops:
		voice.play()
		voice.stream_paused = _quiet


func _player(label: String, clip: AudioStreamWAV) -> AudioStreamPlayer:
	var voice := AudioStreamPlayer.new()
	voice.name = label
	voice.stream = clip
	voice.volume_linear = 0.0
	add_child(voice)
	if clip.loop_mode == AudioStreamWAV.LOOP_FORWARD:
		_loops.append(voice)
	return voice


func feed(rpm: float, throttle: float, speed_mps: float, slip: float, gear: int, gap_m: float, dt: float) -> void:
	if _quiet or not is_node_ready() or dt <= 0.0:
		return
	var step := minf(dt, 0.1)
	var revs := clampf(rpm, 600.0, 10000.0)
	var speed := absf(speed_mps)
	var gap := clampf(gap_m, -100.0, 100.0) if is_finite(gap_m) else 100.0
	if not _sampled:
		_rpm = revs
		_load = clampf(throttle, 0.0, 1.0)
		_speed = speed
		_slip = clampf(slip, 0.0, 1.0)
		_gear = gear
		_last_gap = gap
		_sampled = true

	_shift_left = maxf(0.0, _shift_left - step)
	if gear != _gear and speed > 1.0 and _shift_left <= 0.0:
		_downshift = gear < _gear
		_shift_left = SHIFT_TIME
		_shift.pitch_scale = 1.13 if _downshift else 0.94
		_shift.volume_linear = 0.052 + 0.026 * _load
		_shift.play()
	_gear = gear

	_fade = move_toward(_fade, 1.0, step * 25.0)
	_rpm = lerpf(_rpm, revs, 1.0 - exp(-38.0 * step))
	_load = lerpf(_load, clampf(throttle, 0.0, 1.0), 1.0 - exp(-32.0 * step))
	_speed = lerpf(_speed, speed, 1.0 - exp(-14.0 * step))
	var grip_rate := 36.0 if slip > _slip else 12.0
	_slip = lerpf(_slip, clampf(slip, 0.0, 1.0), 1.0 - exp(-grip_rate * step))

	_mix_engine()
	_mix_surfaces()
	_mix_rival(gap, step)
	_scrape *= exp(-6.5 * step)


func _mix_engine() -> void:
	var band := smoothstep(850.0, 7600.0, _rpm)
	var cut := smoothstep(0.0, 0.8, _shift_left / SHIFT_TIME)
	var blip := 0.0
	if _downshift:
		blip = sin(PI * _shift_left / SHIFT_TIME)
		cut *= 0.46
	var torque := minf(1.0, _load * (1.0 - cut) + 0.54 * blip)
	var pitch := (_rpm / Bank.REFERENCE_RPM) * (1.0 + 0.044 * blip)
	var body := (0.095 + 0.045 * band + 0.072 * torque) * (1.0 - 0.32 * cut)
	var induction := 0.018 + torque * (0.058 + 0.042 * band)
	_mix(_exhaust, pitch, body)
	_mix(_intake, pitch, induction)


func _mix_surfaces() -> void:
	var pace := clampf(_speed / 55.0, 0.0, 1.0)
	var roll := smoothstep(0.3, 8.0, _speed)
	var slide := _slip * smoothstep(0.7, 5.0, _speed)
	_mix(_road, 0.65 + 0.68 * pace, 0.076 * roll * (0.32 + 0.68 * pace))
	_mix(_wind, 0.83 + 0.33 * pace, 0.08 * pace * pace)
	_mix(_rubber, 0.65 + 0.4 * pace + 0.23 * slide, 0.084 * maxf(sqrt(slide), _scrape))
	_mix(_squeal, 0.78 + 0.17 * pace + 0.18 * slide, 0.052 * smoothstep(0.24, 0.94, slide))


func _mix_rival(gap: float, step: float) -> void:
	# Signed relative speed for the other car; radial speed for the pass-by.
	var relative := clampf((gap - _last_gap) / step, -38.0, 38.0)
	_last_gap = gap
	_relative_speed = lerpf(_relative_speed, relative, 1.0 - exp(-10.0 * step))
	var radial := _relative_speed * gap / sqrt(gap * gap + 9.0)
	var other_speed := clampf(_speed + _relative_speed, 0.0, 60.0)
	var pitch := (0.36 + 0.029 * other_speed) * (343.0 / (343.0 + radial))
	var near := (1.0 - smoothstep(28.0, 65.0, absf(gap))) / (1.0 + 0.006 * gap * gap)
	_proximity = lerpf(_proximity, near, 1.0 - exp(-16.0 * step))
	_mix(_rival, pitch, 0.043 * _proximity)


func _mix(voice: AudioStreamPlayer, pitch: float, gain: float) -> void:
	voice.pitch_scale = pitch
	voice.volume_linear = gain * _fade


## Normalized strength. Repeated contacts sustain friction instead of stacking hits.
func impact(strength: float) -> void:
	if _quiet or not is_node_ready() or strength <= 0.0:
		return
	var amount := clampf(strength, 0.0, 1.0)
	_scrape = maxf(_scrape, sqrt(amount))
	var now := Time.get_ticks_msec()
	var sustained := now - _last_contact_ms < 155
	_last_contact_ms = now
	if sustained and amount < _hit_strength + 0.35:
		return
	_hit_strength = amount
	_contact.pitch_scale = 1.22 - 0.36 * amount
	_contact.volume_linear = 0.20 * sqrt(amount)
	_contact.play()


func cue(go: bool) -> void:
	if _quiet or not is_node_ready():
		return
	_signal.stream = _bank.launch if go else _bank.count
	_signal.volume_linear = 0.115 if go else 0.09
	_signal.play()


func set_quiet(quiet: bool) -> void:
	if _quiet == quiet:
		return
	_quiet = quiet
	if not is_node_ready():
		return
	# Do not mute the global bus or let a stale countdown resume after a pause.
	_shift.stop()
	_signal.stop()
	_contact.stop()
	_shift_left = 0.0
	_last_contact_ms = -1000
	_scrape = 0.0
	_relative_speed = 0.0
	_proximity = 0.0
	_sampled = false
	_fade = 0.0
	for voice in _loops:
		voice.volume_linear = 0.0
		voice.stream_paused = quiet
