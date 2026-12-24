extends SceneTree

const Track = preload("res://world/pass.gd")
const Run = preload("res://game/run.gd")
const DT := 1.0 / 120
var failures := 0

func check(ok: bool, description: String) -> void:
	if not ok:
		printerr("FAIL: " + description)
		failures += 1

func _initialize() -> void:
	var road := Track.new()
	for i in range(0, int(road.length_m), 4):
		var tr := road.frame(i)
		check(absf(tr.basis.determinant() - 1.0) < 0.001, "road frame")
		check(tr.basis.x.dot(road.point(i, 3) - tr.origin) > 2.99, "right edge")
		var turn := tr.basis.x.dot(-road.frame(i + 1).basis.z)
		check(absf(turn - road.curve(i)) < 0.003, "curvature and steering convention")
	var sim := Run.new(road)
	for i in 330:
		sim.tick(DT, 0, 1, 0, false)
	check(sim.speed > 15 and sim.gear > 1, "acceleration and auto upshift")
	for i in 54:
		sim.tick(DT, -1, 1, 0, true)
	check(sim.x < 1.45 and sim.slide < -0.1 and sim.drift_points > 0, "handbrake left")
	for i in 360:
		sim.tick(DT, 0, 0, 1, false)
	check(absf(sim.slide) < 0.005 and sim.speed == 0, "brake and grip recovery")
	sim = Run.new(road)
	for i in 620:
		sim.tick(DT, 1, 1, 0, false)
	check(sim.hits > 0 and absf(sim.x) <= Run.EDGE, "guardrail")
	sim = Run.new(road)
	sim.speed = 32
	sim.rival_s = 5.0
	for i in 25:
		sim.tick(DT, 0, 1, 0, false)
	check(sim.hits == 1 and sim.gap >= Run.CAR_LENGTH, "rear-end contact")
	sim = Run.new(road)
	sim.x = -1.5
	sim.speed = 31
	for i in 120:
		sim.tick(DT, 0, 1, 0, false)
	check(sim.hits == 0 and sim.gap < 0, "clean pass")
	for leading in [true, false]:
		sim = Run.new(road)
		sim.s = road.length_m - 6
		sim.rival_s = sim.s + (-9.0 if leading else 5.0)
		sim.rival_v = 21.0
		sim.speed = 27.0
		sim.x = -1.2
		for i in 60:
			sim.tick(DT, 0, 1, 0, false)
		check(sim.finished and sim.won == leading, "finish order")
	sim = Run.new(road)
	var max_gap := 0.0
	var min_gap := 100.0
	var braking := 0.0
	for i in 36000:
		sim.tick(DT, 0, 0, 0, false, true)
		min_gap = minf(min_gap, sim.gap)
		max_gap = maxf(max_gap, sim.gap)
		braking += sim.rival_brake * DT
		if sim.finished:
			break
	print("Demo: %.0fm / %.2fs / gap %.1f .. %.1fm / %.1fs brakes / %d contacts" % [
		road.length_m, sim.elapsed, min_gap, max_gap, braking, sim.hits])
	check(sim.finished and sim.hits == 0, "complete uninterrupted demo")
	check(min_gap > 5 and max_gap < 35 and braking > 10, "rival visible and braking")
	var finished_at := sim.elapsed
	sim.tick(DT, 0, 1, 0, false)
	check(finished_at == sim.elapsed, "stop race clock")
	print("Drive tests: ", failures, " failures")
	quit(1 if failures else 0)
