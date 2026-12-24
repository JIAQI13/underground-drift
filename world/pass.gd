extends RefCounted

# Arc length in metres. Each waypoint is [length of transition, exit bearing].
# Positive bearing turns toward the right. Taper curvature at each end.
const BENDS := [
	[68, 0], [106, 34], [92, -23], [85, 13], [130, -47], [63, -48],
	[108, 42], [92, 14], [96, 67], [110, -27], [82, -4], [61, -5],
	[102, -71], [124, 35], [87, 6], [107, 67], [138, -59], [75, -50],
	[85, 15], [95, -25], [102, 38], [94, 8], [100, 15], [109, -55],
	[75, -62], [115, 57], [65, 51], [91, -13], [121, -21], [78, -54],
	[137, 70], [91, 30], [85, 49], [104, -51], [63, -17], [88, -44],
	[108, 61], [67, 56], [99, -14], [80, 17], [109, -63], [107, 21],
	[94, -6], [90, 0]
]
const RUNOUT := 170
const HALF_ROAD := 3.8
var length_m := 0.0
var signs: Array[Vector2] = []
var _centres := PackedVector3Array()
var _yaw := PackedFloat32Array()
var _pace := PackedFloat32Array()
var _frames: Array[Basis] = []

func _init() -> void:
	var angle := 0.0
	var pos := Vector3.ZERO
	var sections := BENDS.duplicate()
	sections.append([RUNOUT, 0])
	for section in sections:
		var dist: int = section[0]
		var target := deg_to_rad(float(section[1]))
		if absf(target - angle) > 0.97:
			signs.append(Vector2(_centres.size() - 28, signf(target - angle)))
		for j in dist:
			var t := float(j) / dist
			var heading := lerpf(angle, target, t - 0.77 * sin(TAU * t) / TAU)
			_centres.append(pos)
			_yaw.append(heading)
			var dir := Vector3(sin(heading), 0, -cos(heading))
			var s := float(_centres.size())
			dir.y = -0.024 + 0.039 * sin(s * 0.008) + 0.019 * cos(s * 0.023) + 0.006 * sin(s * 0.051)
			pos += dir.normalized()
		angle = target
	length_m = _centres.size() - RUNOUT
	_pace.resize(_centres.size())
	for i in _centres.size():
		var forward := (_centres[mini(i + 1, _centres.size() - 1)] - _centres[maxi(i - 1, 0)]).normalized()
		var k := curve(i)
		_frames.append(Basis.looking_at(forward, Vector3.UP).rotated(forward, clampf(k * 2.8, -0.053, 0.053)))
		_pace[i] = minf(33.5, sqrt(10.3 / maxf(absf(k), 0.0001)))
	# Work backwards from each apex to find where braking must begin.
	for i in range(_pace.size() - 2, -1, -1):
		_pace[i] = minf(_pace[i], sqrt(_pace[i + 1] * _pace[i + 1] + 13.2))

func frame(s: float) -> Transform3D:
	var u := clampf(s, 0, _centres.size() - 1.01)
	var i := int(u)
	var f := u - i
	var b := _frames[i].slerp(_frames[i + 1], f)
	return Transform3D(b, _centres[i].lerp(_centres[i + 1], f))

func curve(s: float) -> float:
	var i := clampi(roundi(s), 3, _yaw.size() - 4)
	return (_yaw[i + 3] - _yaw[i - 3]) / 6.0

func pace(s: float) -> float:
	return _pace[clampi(roundi(s), 0, _pace.size() - 1)]

func line(s: float) -> float:
	return clampf(1.36 + 0.31 * sin(s * 0.031) + curve(s + 4) * 71.0, -1.25, 2.27)

func high_side(s: float) -> float:
	return sin(s * 0.005 + 1.2) + 0.33 * cos(s * 0.014)

func point(s: float, lateral: float) -> Vector3:
	var tr := frame(s)
	var p := tr.origin + tr.basis.x * lateral
	var d := absf(lateral) - 4.38
	if d > 0:
		var side := signf(lateral)
		var incline := lerpf(-0.52, 1.19, smoothstep(-0.37, 0.4, side * high_side(s)))
		var bumps := sin(s * 0.35 + lateral) * 0.19 + sin(s * 0.096 - d) * 0.38
		p.y += d * incline + minf(d, 1.0) * bumps
	return p
