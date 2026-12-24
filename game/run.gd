extends RefCounted

# State is independent of presentation, sampled at 120 Hz.
const SHIFT_SPEED := [0.0, 15.2, 24.0, 33.0, 42.8, 51.0, 62.0]
const EDGE := 3.26
const CAR_LENGTH := 4.33
var route
var s := 0.0
var x := 1.62
var speed := 0.0
var rpm := 980.0
var gear := 1
var steer := 0.0
var heading := 0.0
var slide := 0.0
var throttle := 0.0
var brake := 0.0
var slip := 0.0
var impact := 0.0
var hits := 0
var elapsed := 0.0
var drift_points := 0.0
var grip_time := 0.0
var close_time := 0.0
var rival_s := 9.8
var rival_x := 1.62
var rival_v := 0.0
var rival_brake := 1.0
var rival_yaw := 0.0
var finished := false
var won := false
var rival_finish := INF
var _shifting := 0.0
var _protection := 0.0
var _drift_dir := 0.0
var gap: float:
	get: return rival_s - s

func _init(track) -> void:
	route = track

func _rival(dt: float, demo: bool) -> void:
	var catchup := clampf(1.0 - (gap - 18.0) * 0.009, 0.46, 1.07)
	if demo:
		catchup = 0.829
	var target: float = route.pace(rival_s + 4.0) * catchup
	if not demo and gap > 85:
		target = minf(target, maxf(0.0, speed - 5.0))
	var old := rival_v
	rival_v = move_toward(rival_v, target, dt * (7.7 if target < rival_v else 5.9 - 0.078 * rival_v))
	if rival_finish < INF:
		rival_v = move_toward(old, 0, 8.5 * dt)
	var braking := clampf((old - rival_v) / (dt * 5.5), 0.0, 1.0)
	rival_brake = move_toward(rival_brake, braking, dt * 7.2)
	rival_s = minf(route.length_m + 105.0, rival_s + dt * rival_v)
	if rival_finish == INF and rival_s >= route.length_m:
		rival_finish = elapsed - (rival_s - route.length_m) / maxf(0.1, rival_v)
	var goal: float = route.line(rival_s)
	if absf(gap) < CAR_LENGTH + 0.4:
		goal = clampf(x + signf(rival_x - x) * 2.23, -2.63, 2.63)
	var old_x := rival_x
	rival_x = lerpf(rival_x, goal, 1.0 - exp(-dt * 3.0))
	var angle := atan2(rival_x - old_x, maxf(6.0, rival_v) * dt) + float(route.curve(rival_s)) * 2.15
	rival_yaw = lerpf(rival_yaw, clampf(angle, -0.21, 0.21), 1.0 - exp(-dt * 4.2))

func _transmission(dt: float) -> void:
	_shifting = maxf(0, _shifting - dt)
	if _shifting <= 0.0:
		if gear < 6 and speed > SHIFT_SPEED[gear]:
			gear += 1
			_shifting = 0.16
		elif gear > 1 and speed < SHIFT_SPEED[gear - 1] * 0.83:
			gear -= 1
			_shifting = 0.18
	var target := maxf(980 + throttle * 1540.0, speed * 7740.0 / SHIFT_SPEED[gear])
	rpm = lerpf(rpm, minf(target + slip * 670, 8230), 1.0 - exp(-dt * 15.0))

func _hit(strength: float) -> void:
	if _protection <= 0:
		impact = strength
		_protection = 0.48
		hits += 1
	grip_time = 0.0

func tick(dt: float, axis: float, gas: float, foot: float, hand: bool, demo := false) -> void:
	if finished:
		return
	elapsed += dt
	impact = 0
	_protection -= dt
	_rival(dt, demo)
	if demo:
		var following := lerpf(12.5, 19.0 + 5.4 * sin(elapsed * 0.49), smoothstep(3, 10, elapsed))
		var desired := rival_v + clampf((gap - following) * 0.92, -6, 6)
		gas = clampf((desired - speed) * 0.34 + 0.32, 0, 1)
		foot = clampf((speed - desired) * 0.65, 0, 1)
		axis = clampf(float(route.curve(s + 7)) * 29.0, -1, 1)
	throttle = move_toward(throttle, gas, dt * 7.0)
	brake = move_toward(brake, foot, dt * 9.0)
	steer = move_toward(steer, axis, dt * (5.7 if absf(axis) < 0.05 else 3.85))
	var drive := throttle * (7.45 - 0.073 * speed) * (0.13 if _shifting > 0 else 1.0)
	var resistance := 0.52 + speed * speed * 0.0022 + 1.7 * slip + (5.0 if hand else 0.0)
	speed = clampf(speed + dt * (drive - brake * 12.6 - resistance), 0, 54.0)
	_transmission(dt)
	var k: float = route.curve(s + speed * 0.12)
	var lateral_g := speed * speed * k
	var grip := smoothstep(4.5, 14.0, speed)
	# The heading is relative to the road tangent. Only partial steering
	# assistance is available; excess entry speed pushes the car wide.
	var assist := lerpf(0.87, 0.30, smoothstep(7, 24, absf(lateral_g)))
	var authority := minf(speed * 0.115, minf(1.2, 17.2 / maxf(1.0, speed)))
	var yaw_rate := authority * steer * (1.05 if hand else 1.0)
	yaw_rate -= (1.0 - assist) * k * speed
	var damping := lerpf(4.2, 2.55, absf(steer))
	heading += (yaw_rate - damping * heading) * dt
	heading = clampf(heading, -0.47, 0.47)
	if hand and absf(steer) > 0.27:
		_drift_dir = signf(steer)
	if not hand:
		_drift_dir = move_toward(_drift_dir, 0, dt * 2.65)
	var target_slide := grip * (_drift_dir * 0.30 + steer * (0.026 + 0.06 * brake))
	slide = lerpf(slide, target_slide, 1 - exp(-dt * (5.5 if hand else 8.3)))
	slip = clampf(absf(slide) * 3.3 + (0.23 * grip if hand else 0.0), 0, 1)
	if demo:
		var old := x
		x = lerpf(x, float(route.line(s)), 1.0 - exp(-dt * 3.3))
		heading = atan2(x - old, dt * maxf(speed, 7.0))
		slide = k * 1.5
	else:
		x += speed * dt * sin(heading + slide * 0.19)
	var last_gap := rival_s - s
	s += speed * dt * cos(heading) / maxf(0.8, 1.0 - k * x)
	if absf(x) > EDGE:
		var side := signf(x)
		var severity := clampf(0.24 + absf(heading) * 2.0, 0, 1)
		if _protection <= 0:
			speed *= 1 - severity * 0.48
		speed = maxf(0, speed - 18 * dt)
		_hit(severity)
		x = side * (EDGE - 0.08)
		heading = -side * 0.115
		slide *= 0.32
	if absf(gap) < CAR_LENGTH and absf(rival_x - x) < 1.85:
		if absf(last_gap) >= CAR_LENGTH or absf(gap) > CAR_LENGTH - 0.32:
			if gap >= 0:
				s = rival_s - CAR_LENGTH - 0.15
				speed = maxf(0.0, minf(speed, rival_v) - 2.5)
			else:
				rival_s = s - CAR_LENGTH - 0.2
				rival_v = maxf(0, minf(speed, rival_v) - 1.5)
		else:
			var away := 1.0 if x > rival_x else -1.0
			x = clampf(rival_x + 1.88 * away, -EDGE, EDGE)
			heading = 0.08 * away
		_hit(0.44)
	if absf(slide) > 0.12 and speed > 10 and _protection <= 0:
		grip_time += dt
		drift_points += dt * absf(slide) * speed * 15.0 * (1.0 + minf(2.0, grip_time * 0.6))
	else:
		grip_time = 0.0
	if absf(gap) < 25.0 and speed > 5:
		close_time += dt
	if s >= route.length_m:
		finished = true
		elapsed -= clampf((s - route.length_m) / maxf(0.1, speed), 0, dt)
		won = elapsed < rival_finish
