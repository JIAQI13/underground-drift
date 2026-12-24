extends RefCounted

## Generated once, in memory. Only the players (not the PCM) need per-car state.
const RATE := 20000
const REFERENCE_RPM := 3000.0
const OVERLAP := 1000

var exhaust: AudioStreamWAV
var intake: AudioStreamWAV
var road: AudioStreamWAV
var wind: AudioStreamWAV
var rubber: AudioStreamWAV
var squeal: AudioStreamWAV
var shift: AudioStreamWAV
var contact: AudioStreamWAV
var count: AudioStreamWAV
var launch: AudioStreamWAV

var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 0x4D54504B
	_engine()
	road = _surface(1.73, 38.0, 370.0, 0.36)
	wind = _surface(2.31, 195.0, 1500.0, 0.64)
	rubber = _surface(1.07, 440.0, 2300.0, 0.28)
	squeal = _tire()
	shift = _knock(false)
	contact = _knock(true)
	count = _signal(false)
	launch = _signal(true)


func _engine() -> void:
	# 20 complete four-stroke cycles: 80 firings, two per crank revolution.
	var frames := roundi(80.0 * RATE * 30.0 / REFERENCE_RPM)
	var body := PackedFloat32Array()
	var air := PackedFloat32Array()
	body.resize(frames + OVERLAP)
	air.resize(body.size())
	var hiss := 0.0
	var rumble := 0.0
	for i in body.size():
		var cycle := TAU * i / frames
		var fire := 80.0 * cycle + 0.16 * sin(3.0 * cycle) + 0.055 * sin(11.0 * cycle)
		var crank := 0.5 * fire
		# Unequal cylinder filling and a small combustion timing ripple.
		fire += 0.066 * sin(crank) + 0.031 * sin(0.5 * crank)
		var charge := 1.0 + 0.11 * sin(crank + 0.4) + 0.075 * cos(0.5 * crank)
		var pulse := 0.5 + 0.5 * cos(fire - 0.65)
		hiss += 0.31 * (_rng.randf_range(-1.0, 1.0) - hiss)
		rumble += 0.057 * (hiss - rumble)
		var pipe := 0.78 * sin(fire) + 0.54 * sin(2.0 * fire - 0.82)
		pipe += 0.32 * sin(3.0 * fire - 1.44) + 0.21 * sin(4.0 * fire - 0.33)
		body[i] = tanh(charge * pipe + 0.17 * sin(crank + 0.3) + 0.68 * rumble)
		var reed := 0.46 * sin(2.5 * fire) + 0.4 * sin(5.0 * fire + 0.7)
		reed += 0.25 * sin(7.0 * fire - 0.23) + 0.13 * sin(9.0 * fire)
		air[i] = charge * (0.22 + 0.78 * pulse * pulse) * (reed + 1.7 * (hiss - rumble))
	exhaust = _wav(body, true)
	intake = _wav(air, true)


func _surface(seconds: float, low_hz: float, high_hz: float, width: float) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	samples.resize(roundi(seconds * RATE) + OVERLAP)
	var high_cut := 1.0 - exp(-TAU * high_hz / RATE)
	var low_cut := 1.0 - exp(-TAU * low_hz / RATE)
	var grain := 0.0
	var low := 0.0
	var soft := 0.0
	for i in samples.size():
		grain += high_cut * (_rng.randf_range(-1.0, 1.0) - grain)
		low += low_cut * (grain - low)
		soft += high_cut * (grain - low - soft)
		samples[i] = soft
	return _wav(samples, true, width)


func _tire() -> AudioStreamWAV:
	# Two wandering resonances excited by tread noise, not a steady whistle.
	var samples := PackedFloat32Array()
	samples.resize(roundi(1.29 * RATE) + OVERLAP)
	var a := 0.0
	var b := 0.0
	var prev_a := 0.0
	var prev_b := 0.0
	var wander := 0.0
	for i in samples.size():
		var n := _rng.randf_range(-1.0, 1.0)
		wander += 0.003 * (n - wander)
		var hz := 770.0 + 850.0 * wander + 42.0 * sin(i * TAU * 3.7 / RATE)
		var next_a := n + 1.982 * cos(TAU * hz / RATE) * a - 0.991 * 0.991 * prev_a
		var next_b := n + 1.97 * cos(TAU * (1510.0 - 0.43 * hz) / RATE) * b - 0.985 * 0.985 * prev_b
		prev_a = a
		prev_b = b
		a = next_a
		b = next_b
		samples[i] = tanh(0.04 * (a + 0.65 * b))
	return _wav(samples, true, 0.14)


func _knock(crash: bool) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	var seconds := 0.43 if crash else 0.14
	samples.resize(roundi(seconds * RATE))
	var grit := 0.0
	var low := 0.0
	for i in samples.size():
		var t := float(i) / RATE
		var u := t / seconds
		grit += 0.47 * (_rng.randf_range(-1.0, 1.0) - grit)
		low += 0.095 * (grit - low)
		var phase := TAU * (t * (65.0 if crash else 112.0) + 1.6 * (1.0 - exp(-44.0 * t)))
		var hit := (sin(phase) + 0.38 * sin(2.36 * phase) + 1.7 * low) * exp(-8.0 * u)
		var latch := exp(-65.0 * absf(u - 0.23))
		hit += (sin(TAU * 268.0 * t) * 0.34 + grit) * latch
		if crash:
			var chatter := 0.86 + 0.3 * sin(117.0 * t) + 0.24 * sin(219.0 * t)
			hit += (grit - low) * chatter * (1.0 - u) * (1.0 - u)
		samples[i] = hit * smoothstep(0.0, 0.002, t) * (1.0 - smoothstep(0.86, 1.0, u))
	return _wav(samples, false)


func _signal(go: bool) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	var seconds := 0.36 if go else 0.145
	samples.resize(roundi(seconds * RATE))
	var hz := 880.0 if go else 587.33
	for i in samples.size():
		var t := float(i) / RATE
		var phase := TAU * hz * t
		var tone := sin(phase) + 0.13 * sin(2.0 * phase) * exp(-22.0 * t)
		if go:
			tone += 0.29 * sin(1.5 * phase) * smoothstep(0.02, 0.075, t)
		var env := smoothstep(0.0, 0.006, t) * (1.0 - smoothstep(0.24, 1.0, t / seconds))
		samples[i] = tone * env
	return _wav(samples, false)


func _wav(samples: PackedFloat32Array, loop: bool, width: float = 0.0) -> AudioStreamWAV:
	var frames := samples.size()
	if loop:
		# Wrap the filter tail into the head without a recurring dip to silence.
		frames -= OVERLAP
		for i in OVERLAP:
			var weight := smoothstep(0.0, float(OVERLAP - 1), float(i))
			samples[i] = lerpf(samples[frames + i], samples[i], weight)
		samples.resize(frames)
	var peak := 0.001
	for sample in samples:
		peak = maxf(peak, absf(sample))
	var scale := 30000.0 / (peak * (1.0 + width))
	var pcm := PackedByteArray()
	var stereo := width > 0.0
	pcm.resize(frames * (4 if stereo else 2))
	var offset := roundi(frames * 0.37)
	for i in frames:
		var mid := samples[i] * scale
		if stereo:
			# Decorrelated sides cancel on mono downmix.
			var side := samples[(i + offset) % frames] * width * scale
			pcm.encode_s16(i * 4, roundi(mid + side))
			pcm.encode_s16(i * 4 + 2, roundi(mid - side))
		else:
			pcm.encode_s16(i * 2, roundi(mid))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = stereo
	stream.data = pcm
	if loop:
		stream.loop_begin = 0
		stream.loop_end = frames
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	return stream
