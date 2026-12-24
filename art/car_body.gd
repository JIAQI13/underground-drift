extends "car_mesh.gd"

const AXLES := [-1.275, 1.275]
const RADIUS := 0.327
const ARCH := 0.374
const SILL := 0.145
const END := 2.15
const SIDES := [-1.0, 1.0]

var paint := finish(Color("184680"), 0.49, 0.255, true)
var glass := finish(Color("102137"), 0.48, 0.115, true)
var seal := finish(Color("080b11"), 0.04, 0.72)
var graphite := finish(Color("242932"), 0.52, 0.32)
var alloy := finish(Color("a5b7c9"), 0.8, 0.23)
var smoked := finish(Color("390714"), 0.22, 0.19, true)
var running := luminous(Color("b60016"), Color("ff2721"), 3.6)
var stop := luminous(Color("310514"), Color("ff472e"), 0.0)


func build() -> ArrayMesh:
	seal.metallic_specular = 0.13
	stop.metallic_specular = 0.18
	stop.roughness = 0.36
	paint.clearcoat = 0.68
	paint.clearcoat_roughness = 0.28
	_shell()
	_cabin()
	for s in SIDES:
		_flank(s)
	_rear()
	_front()
	return bake()


# Stations are measured along the centreline. The final stations curl around
# both corners; the same map locates the optics and the bumper inserts.
func _belt(z: float) -> float:
	var y := 0.781 + 0.129 * smoothstep(-1.5, 1.48, z)
	y += 0.027 * exp(-pow((z + 1.28) / 0.41, 2))
	y -= 0.163 * smoothstep(1.52, 2.3, -z)
	return y - 0.025 * smoothstep(1.59, END, z)


func _width(z: float, y: float) -> float:
	var flare := exp(-pow((absf(z) - 1.275) / 0.485, 2))
	var w := 0.856 + (0.059 if z > 0.0 else 0.045) * flare
	w -= 0.052 * pow(maxf(absf(z) - 1.68, 0.0) / 0.47, 3)
	var depth := maxf(0.0, _belt(z) - y)
	w -= 0.062 * exp(-depth * 51.0)
	w -= (0.039 - 0.032 * flare) * smoothstep(0.091, 0.37, depth)
	w += 0.006 * smoothstep(0.38, 0.52, depth)
	w -= 0.048 * (1.0 - smoothstep(SILL, 0.309, y))
	return minf(0.915, w)


func _longitudinal(z: float, y: float, t: float) -> float:
	var blend := smoothstep(1.66, END, absf(z))
	if blend == 0.0:
		return z
	var inset := 0.060 * t * t + 0.129 * pow(absf(t), 10)
	if z > 0.0:
		inset += 0.064 * smoothstep(0.55, 0.74, y)
		inset -= 0.034 * smoothstep(0.808, 0.885, y)
		inset += 0.069 * (1.0 - smoothstep(0.17, 0.42, y))
		# Stamped recess, with a bevel around the licence panel.
		var u := absf(t) + 0.43 * (0.5 - y)
		inset += 0.077 * (1.0 - smoothstep(0.405, 0.52, u)) * smoothstep(0.29, 0.38, y) * (1.0 - smoothstep(0.57, 0.634, y))
	else:
		inset += 0.008 + 0.073 * smoothstep(0.318, 0.66, y)
		inset += 0.027 * (1.0 - smoothstep(0.18, 0.29, y))
	return z - signf(z) * inset * blend


func _side(z: float, y: float, s: float, stand := 0.0) -> Vector3:
	return Vector3(s * (_width(z, y) + stand), y, _longitudinal(z, y, 1.0))


func _face(z: float, x: float, y: float, stand := 0.0) -> Vector3:
	var t := x / _width(z, y)
	return Vector3(x, y, _longitudinal(z, y, t) + signf(z) * stand)


func _deck(z: float, t: float) -> Vector3:
	var edge := _belt(z)
	var lift := 0.031 - 0.082 * exp(-pow((z + 1.52) / 0.53, 2))
	var flute := 0.022 * exp(-pow((absf(t) - 0.78) / 0.135, 2))
	var y := edge + (lift * (1.0 - t * t) + flute) * (1.0 - smoothstep(1.78, END, absf(z)))
	if absf(t) == 1.0:
		y = edge
	return Vector3(t * _width(z, edge), y, _longitudinal(z, y, t))


func _shell() -> void:
	var stations := PackedFloat32Array()
	var start := -END
	for axle in AXLES:
		var count := ceili((axle - ARCH - start) / 0.033)
		for i in count:
			stations.append(lerpf(start, axle - ARCH, float(i) / count))
		for i in 48:
			stations.append(axle - ARCH * cos(PI * i / 48.0))
		start = axle + ARCH
	for i in 17:
		stations.append(lerpf(start, END, i / 16.0))
	var deck := []
	for z in stations:
		var row := PackedVector3Array()
		for i in range(-24, 25):
			row.append(_deck(z, i / 24.0))
		deck.append(row)
	grid(paint, deck, Vector3.UP)
	for s in SIDES:
		# Only the centre arches rise above sill height. Split at the feet
		# instead of stretching the last triangle across the tyre opening.
		var panel := []
		for z in stations:
			var d := absf(absf(z) - 1.275)
			var foot := absf(d - ARCH) < 0.00001
			if foot:
				var entering := (absf(z) > AXLES[1]) == (z < 0.0)
				panel.append(_section(z, s, SILL if entering else RADIUS))
				grid(paint, panel, Vector3.RIGHT * s)
				panel = [_section(z, s, RADIUS if entering else SILL)]
			else:
				var low := RADIUS + sqrt(ARCH * ARCH - d * d) if d < ARCH else SILL
				panel.append(_section(z, s, low))
		grid(paint, panel, Vector3.RIGHT * s)
		for axle in AXLES:
			_arch(axle, s)
		var rocker := []
		for i in 33:
			var z := lerpf(-0.897, 0.897, i / 32.0)
			var w := _width(z, 0.22)
			rocker.append(PackedVector3Array([
				Vector3(0.70 * s, 0.107, z), Vector3((w + 0.017) * s, 0.111, z),
				Vector3((w + 0.025) * s, 0.132, z), Vector3((w + 0.022) * s, 0.148, z),
				Vector3((w - 0.023) * s, 0.177, z)]))
		grid(graphite, rocker, Vector3.RIGHT * s)
	box(seal, Vector3(0, 0.235, 0), Vector3(1.21, 0.225, 3.92))
	for z in [-END, END]:
		var rows := []
		for j in 49:
			var y := lerpf(SILL, _belt(z), j / 48.0)
			var row := PackedVector3Array()
			for i in range(-40, 41):
				row.append(_face(z, _width(z, y) * i / 40.0, y))
			rows.append(row)
		grid(paint, rows, Vector3.BACK * signf(z))


func _section(z: float, s: float, low: float) -> PackedVector3Array:
	var row := PackedVector3Array()
	for i in 25:
		var f := i / 24.0
		row.append(_side(z, lerpf(low, _belt(z), 1.0 - pow(1.0 - f, 1.6)), s))
	return row


func _arch(axle: float, s: float) -> void:
	var lip := []
	var lining := []
	for i in range(-1, 50):
		var a := PI * clampi(i, 0, 48) / 48.0
		var z := axle - ARCH * cos(a)
		var y := RADIUS + ARCH * sin(a) if i >= 0 and i <= 48 else SILL
		var p := _side(z, y, s)
		var outer := _side(z - 0.029 * cos(a), y + 0.029 * sin(a), s, 0.001)
		var ridge := p.lerp(outer, 0.19)
		ridge.x = s * minf(absf(ridge.x) + 0.008, 0.915)
		lip.append(PackedVector3Array([p - Vector3.RIGHT * s * 0.015, p, ridge, outer]))
		lining.append(PackedVector3Array([p, Vector3(0.598 * s, y, z)]))
	grid(paint, lip, Vector3.RIGHT * s + Vector3.DOWN * 0.1)
	grid(seal, lining, Vector3.DOWN)
	box(seal, Vector3(0.59 * s, 0.427, axle), Vector3(0.035, 0.563, 0.77))


# Three connected arcs: windscreen, roof and fastback. The outer edges are
# swept forwards/aft less than the centre to give the glass a compound curve.
func _canopy(p: float, t: float) -> Vector3:
	var q: Vector3
	var sweep: float
	if p < 1.0:
		q = Vector3(0.747, 0.805, -0.855).bezier_interpolate(
			Vector3(0.693, 0.975, -0.637), Vector3(0.601, 1.232, -0.336),
			Vector3(0.575, 1.286, -0.142), p)
		sweep = -0.164 * (1.0 - p) - 0.061 * p
	elif p < 2.0:
		q = Vector3(0.575, 1.286, -0.142).bezier_interpolate(
			Vector3(0.548, 1.331, 0.023), Vector3(0.548, 1.319, 0.354),
			Vector3(0.578, 1.269, 0.570), p - 1.0)
		sweep = lerpf(-0.061, 0.047, p - 1.0)
	else:
		q = Vector3(0.578, 1.269, 0.570).bezier_interpolate(
			Vector3(0.608, 1.219, 0.786), Vector3(0.713, 0.994, 1.264),
			Vector3(0.748, 0.913, 1.467), p - 2.0)
		sweep = lerpf(0.047, 0.176, p - 2.0)
	var crown := 1.0 - t * t
	var z := q.z + sweep * crown
	var x := q.x * t
	var y := q.y + 0.026 * crown + 0.010 * (1.0 - pow(t, 6))
	y -= 0.0099 * smoothstep(0.0, 1.0, minf(p, 3.0 - p))
	var end_blend := 1.0 - smoothstep(0.0, 0.34, minf(p, 3.0 - p))
	if end_blend > 0.0:
		var end_z := -0.855 - 0.164 * crown if p < 1.0 else 1.467 + 0.176 * crown
		var end_x := (0.747 if p < 1.0 else 0.748) * t
		var top := _deck(end_z, end_x / _width(end_z, _belt(end_z)))
		var end_h := (0.805 if p < 1.0 else 0.913) + 0.026 * crown + 0.010 * (1.0 - pow(t, 6))
		y += (top.y - end_h - 0.002) * end_blend
	return Vector3(x, y, z)


func _window(p: float, v: float, s: float) -> Vector3:
	var top := _canopy(p, s)
	var w := _width(top.z, _belt(top.z))
	var foot := _deck(top.z, s * minf(0.979, 0.749 / w))
	var point := foot.lerp(top, v)
	point.x += s * 0.025 * sin(v * PI) * smoothstep(0.0, 0.62, minf(p, 3.0 - p))
	point.y -= 0.003 * (1.0 - v)
	return point


func _cabin() -> void:
	for segment in [[0.0, 0.045, seal], [0.045, 0.928, glass], [0.928, 0.964, seal],
			[0.964, 2.01, paint], [2.01, 2.05, seal], [2.05, 2.938, glass], [2.938, 3.0, seal]]:
		var roof := []
		var n := ceili((segment[1] - segment[0]) * 22)
		for i in n + 1:
			var p := lerpf(segment[0], segment[1], float(i) / n)
			var row := PackedVector3Array()
			for j in range(-18, 19):
				row.append(_canopy(p, j / 18.0))
			roof.append(row)
		grid(segment[2], roof, Vector3.UP)
	for s in SIDES:
		# The frames continue into the rear haunch as a wide C pillar.
		for region in [[0.0, 0.115, paint], [0.115, 0.163, seal], [0.163, 1.685, glass],
				[1.685, 1.793, seal], [1.793, 2.397, glass], [2.397, 2.442, seal], [2.442, 3.0, paint]]:
			var panes := []
			var rail := []
			var top_trim := PackedVector3Array()
			var base_trim := PackedVector3Array()
			var n := ceili((region[1] - region[0]) * 29)
			for i in n + 1:
				var p := lerpf(region[0], region[1], float(i) / n)
				var v0 := 0.063 + 0.29 * smoothstep(1.8, 2.44, p)
				var v1 := 0.893 - 0.20 * smoothstep(2.14, 2.44, p)
				var row := PackedVector3Array()
				var frame := PackedVector3Array()
				for j in 9:
					row.append(_window(p, lerpf(v0, v1, j / 8.0), s))
				for j in 5:
					frame.append(_window(p, lerpf(v1, 1.0, j / 4.0), s))
				panes.append(row)
				rail.append(frame)
				top_trim.append(row[-1])
				base_trim.append(row[0])
			grid(region[2], panes, Vector3.RIGHT * s)
			grid(paint, rail, Vector3.RIGHT * s)
			var foot := PackedVector3Array()
			for i in n + 1:
				foot.append(_window(lerpf(region[0], region[1], float(i) / n), 0.0, s))
			grid(paint, [foot, base_trim], Vector3.RIGHT * s)
			if region[2] != paint:
				tube(seal, top_trim, 0.009)
				tube(graphite, base_trim, 0.008)
		var seam := PackedVector3Array()
		for i in 45:
			seam.append(_canopy(3.0 * i / 44.0, s))
		tube(paint, seam, 0.014, 8)
	# Recessed stop strip in a black ceramic border on the rear glass.
	for j in 2:
		var lamp := []
		var half_width := 0.386 if j == 0 else 0.346
		for edge in [-1.0, 1.0]:
			var row := PackedVector3Array()
			for i in range(-12, 13):
				var p: float = 2.72 + edge * (0.071 if j == 0 else 0.046)
				row.append(_canopy(p, half_width * i / 12.0) + Vector3.UP * (0.004 + 0.003 * j))
			lamp.append(row)
		grid(seal if j == 0 else stop, lamp, Vector3.UP)


func _flank(s: float) -> void:
	var cut := PackedVector3Array()
	var corners := [Vector2(-0.801, _belt(-0.801)), Vector2(-0.822, 0.511),
			Vector2(-0.767, 0.283), Vector2(-0.704, 0.224), Vector2(0.463, 0.224),
			Vector2(0.572, 0.263), Vector2(0.701, 0.578), Vector2(0.709, _belt(0.709))]
	for k in corners.size() - 1:
		for j in 13:
			var a: Vector2 = corners[k].lerp(corners[k + 1], j / 13.0)
			cut.append(_side(a.x, a.y, s, 0.001))
	tube(seal, cut, 0.0026)
	var handle := PackedVector3Array()
	for i in 9:
		handle.append(_side(0.431 + 0.017 * i, 0.768 + 0.001 * i, s, 0.003))
	tube(seal, handle, 0.015)
	tube(graphite, handle, 0.016, 10)
	var mirror := Vector3(0.835 * s, 0.927, -0.645)
	tube(graphite, PackedVector3Array([Vector3(0.704 * s, 0.838, -0.73),
			Vector3(0.789 * s, 0.853, -0.662), mirror]), 0.027, 10)
	var shell := []
	for ring in [Vector2(-0.099, 0.04), Vector2(-0.087, 0.58), Vector2(-0.048, 0.95),
			Vector2(-0.014, 1.0), Vector2(0.015, 0.94), Vector2(0.018, 0.84)]:
		var row := PackedVector3Array()
		for i in 24:
			var a := TAU * i / 24.0
			row.append(mirror + Vector3(0.080 * cos(a), 0.047 * sin(a), 0) * ring.y + Vector3.BACK * ring.x)
		shell.append(row)
	grid(paint, shell, Vector3.ZERO, true)
	var lens := PackedVector3Array()
	for v in shell[-1]:
		lens.append(mirror.lerp(v, 0.003) + Vector3.BACK * 0.018)
	grid(alloy, [shell[-1], lens], Vector3.BACK, true)
	var line := PackedVector3Array()
	for i in 43:
		var z := -1.923 + 0.021 * i
		line.append(_deck(z, (0.64 + 0.065 * i / 42.0) * s) + Vector3.UP * 0.001)
	tube(seal, line, 0.0026)


# Each key is [lateral position, lower edge, upper edge]. Resample both
# directions so thin inlays follow even the rolled corners of the fascia.
func _inlay(mat: Material, z: float, keys: Array, offset: float) -> void:
	var rows := []
	var across := 2
	for key in keys:
		across = maxi(across, ceili((key[2] - key[1]) / 0.016))
	for k in keys.size() - 1:
		var a: Array = keys[k]
		var b: Array = keys[k + 1]
		var n := maxi(1, ceili(absf(b[0] - a[0]) / 0.014))
		for i in range(0 if k == 0 else 1, n + 1):
			var t := float(i) / n
			var x := lerpf(a[0], b[0], t)
			var lo := lerpf(a[1], b[1], t)
			var hi := lerpf(a[2], b[2], t)
			var row := PackedVector3Array()
			for j in across + 1:
				row.append(_face(z, x, lerpf(lo, hi, float(j) / across), offset))
			rows.append(row)
	grid(mat, rows, Vector3.BACK * signf(z))


func _rear() -> void:
	# Kicked trailing edge with a dark undercut and a rolled painted lip.
	var spoiler := []
	var shadow := PackedVector3Array()
	for i in range(-36, 37):
		var t := i / 36.0
		var deck := _deck(END, t)
		var h := 1.0 - 0.77 * pow(t, 4)
		var row := PackedVector3Array()
		for yz in [Vector2(-0.010, -0.149), Vector2(0.014, -0.082), Vector2(0.047, -0.017),
				Vector2(0.054, 0.007), Vector2(0.047, 0.019), Vector2(0.028, 0.016),
				Vector2(0.006, -0.004), Vector2(-0.007, -0.009)]:
			row.append(deck + Vector3(0.0, yz.x * h, yz.y * h))
		spoiler.append(row)
		shadow.append(row[-2])
	grid(paint, spoiler, Vector3.BACK)
	tube(seal, shadow, 0.005)
	_inlay(graphite, END, [[-0.57, 0.731, 0.827], [-0.34, 0.753, 0.822],
		[0.0, 0.766, 0.817], [0.34, 0.753, 0.822], [0.57, 0.731, 0.827]], 0.003)
	for s in SIDES:
		_rear_lamp(s)
		var shut := PackedVector3Array()
		for i in 26:
			var y := 0.639 + i * 0.009
			shut.append(_face(END, (0.346 + (y - 0.639) * 0.37) * s, y, 0.001))
		tube(seal, shut, 0.0028)
		_inlay(smoked, END, [[0.536 * s, 0.414, 0.423], [0.726 * s, 0.433, 0.474],
			[0.751 * s, 0.453, 0.476]], 0.005)
		_inlay(running, END, [[0.606 * s, 0.432, 0.436], [0.733 * s, 0.451, 0.461]], 0.008)
		# Two small blades make an abstract, unlettered crest.
		tube(alloy, PackedVector3Array([Vector3(0.052 * s, 0.749, 2.098),
				Vector3(0.016 * s, 0.728, 2.103), Vector3(0, 0.742, 2.103)]), 0.005)
	_plate()
	_diffuser()


func _rear_lamp(s: float) -> void:
	_inlay(seal, END, [[0.285 * s, 0.793, 0.819], [0.388 * s, 0.708, 0.834],
			[0.478 * s, 0.676, 0.841], [0.723 * s, 0.692, 0.848],
			[0.771 * s, 0.733, 0.833]], 0.007)
	_inlay(smoked, END, [[0.310 * s, 0.793, 0.813], [0.401 * s, 0.713, 0.826],
			[0.488 * s, 0.684, 0.832], [0.717 * s, 0.702, 0.838],
			[0.762 * s, 0.738, 0.824]], 0.011)
	_inlay(running, END, [[0.326 * s, 0.797, 0.805], [0.466 * s, 0.787, 0.816],
			[0.646 * s, 0.793, 0.825], [0.727 * s, 0.780, 0.822],
			[0.747 * s, 0.778, 0.810]], 0.016)
	_inlay(running, END, [[0.416 * s, 0.719, 0.722], [0.489 * s, 0.697, 0.720],
			[0.665 * s, 0.709, 0.739], [0.715 * s, 0.730, 0.771],
			[0.747 * s, 0.778, 0.797]], 0.016)
	for i in 6:
		var x := 0.458 + 0.037 * i
		var y := 0.734 + i * 0.003
		_inlay(stop, END, [[s * x, y + 0.019, y + 0.041],
				[s * (x + 0.015), y, y + 0.041], [s * (x + 0.031), y, y + 0.024]], 0.017)
	_inlay(alloy, END, [[s * 0.385, 0.774, 0.779], [s * 0.435, 0.743, 0.777]], 0.016)


func _plate() -> void:
	var enamel := luminous(Color("b8c0b5"), Color("c8dcff"), 0.16)
	enamel.roughness = 0.61
	enamel.metallic_specular = 0.18
	box(seal, Vector3(0, 0.473, 2.079), Vector3(0.418, 0.210, 0.034))
	box(alloy, Vector3(0, 0.473, 2.097), Vector3(0.388, 0.189, 0.007))
	box(enamel, Vector3(0, 0.473, 2.101), Vector3(0.380, 0.177, 0.004))
	box(graphite, Vector3(0, 0.588, 2.111), Vector3(0.342, 0.018, 0.042))
	for s in SIDES:
		box(enamel, Vector3(0.117 * s, 0.577, 2.12), Vector3(0.052, 0.008, 0.015))
		for y in [0.401, 0.541]:
			box(graphite, Vector3(0.17 * s, y, 2.104), Vector3(0.01, 0.01, 0.003))
	# Stamped "47-03", independent of fonts or viewport textures.
	for d in 5:
		var mask: int = [102, 7, 64, 63, 79][d]
		var x := (d - 2) * 0.067
		for bit in 7:
			if (mask & (1 << bit)) == 0:
				continue
			var dx: float = [0, 1, 1, 0, -1, -1, 0][bit]
			var dy: float = [2, 1, -1, -2, -1, 1, 0][bit]
			var size := Vector3(0.046, 0.013, 0.003) if dx == 0 else Vector3(0.013, 0.048, 0.003)
			box(seal, Vector3(x + dx * 0.021, 0.461 + dy * 0.024, 2.105), size)
	box(graphite, Vector3(0, 0.536, 2.104), Vector3(0.143, 0.007, 0.003))


func _diffuser() -> void:
	var steel := finish(Color("dee4e7"), 0.83, 0.19)
	var rows := []
	for i in range(-36, 37):
		var t := i / 36.0
		var x := 0.761 * t
		var h := 0.271 + 0.108 * smoothstep(0.32, 0.63, absf(t)) - 0.122 * smoothstep(0.86, 1.0, absf(t))
		var row := PackedVector3Array()
		for j in 11:
			var y := lerpf(0.109, h, j / 10.0)
			row.append(_face(END, x, y, 0.014))
		rows.append(row)
	grid(graphite, rows, Vector3.BACK)
	for s in SIDES:
		var center := Vector3(0.555 * s, 0.252, END - 0.026)
		lathe(seal, center, [Vector2(0.108, -0.120), Vector2(0.108, -0.016),
				Vector2(0.103, -0.012), Vector2(0.001, -0.011)])
		lathe(steel, center, [Vector2(0.083, -0.019), Vector2(0.081, 0.020),
				Vector2(0.077, 0.026), Vector2(0.069, 0.026), Vector2(0.066, 0.018)])
		lathe(seal, center, [Vector2(0.066, 0.018), Vector2(0.062, 0.003),
				Vector2(0.055, -0.004), Vector2(0.001, -0.005)])
		for x in [0.103, 0.242, 0.374]:
			box(seal, Vector3(x * s, 0.159, 2.002), Vector3(0.019, 0.120, 0.265), Basis(Vector3.RIGHT, -0.13))
	_inlay(seal, END, [[-0.333, 0.207, 0.264], [0.0, 0.193, 0.256], [0.333, 0.207, 0.264]], 0.021)


func _front() -> void:
	var cool := luminous(Color("d3ecff"), Color("bddfff"), 2.4)
	_inlay(graphite, -END, [[-0.51, 0.184, 0.225], [-0.38, 0.167, 0.432],
			[0.0, 0.171, 0.407], [0.38, 0.167, 0.432], [0.51, 0.184, 0.225]], 0.002)
	_inlay(seal, -END, [[-0.491, 0.201, 0.217], [-0.36, 0.184, 0.413],
			[0.0, 0.189, 0.389], [0.36, 0.184, 0.413], [0.491, 0.201, 0.217]], 0.005)
	for i in 5:
		var y := 0.211 + i * 0.034
		var x := 0.464 - i * 0.021
		_inlay(graphite, -END, [[-x, y, y + 0.007], [x, y, y + 0.007]], 0.008)
	for s in SIDES:
		_inlay(seal, -END, [[0.499 * s, 0.244, 0.291], [0.558 * s, 0.208, 0.405],
				[0.711 * s, 0.206, 0.395], [0.739 * s, 0.243, 0.365]], 0.005)
		for i in 3:
			var y := 0.246 + i * 0.052
			_inlay(graphite, -END, [[s * 0.543, y, y + 0.016], [s * 0.717, y + 0.01, y + 0.026]], 0.010)
		_inlay(seal, -END, [[0.252 * s, 0.524, 0.548], [0.471 * s, 0.486, 0.568],
				[0.699 * s, 0.493, 0.623], [0.764 * s, 0.545, 0.614]], 0.005)
		_inlay(cool, -END, [[0.297 * s, 0.535, 0.541], [0.525 * s, 0.545, 0.564],
				[0.712 * s, 0.594, 0.613], [0.751 * s, 0.573, 0.598]], 0.010)
		for x in [0.534, 0.624]:
			var p := _face(-END, s * x, 0.536, 0.010)
			var basis := Basis(Vector3.UP, PI - s * 0.17)
			lathe(alloy, p, [Vector2(0.033, -0.009), Vector2(0.033, 0.004),
					Vector2(0.026, 0.009), Vector2(0.02, 0.008)], 20, basis)
			lathe(cool, p, [Vector2(0.021, 0.007), Vector2(0.001, 0.014)], 20, basis)
	var chin := []
	for i in range(-34, 35):
		var x := 0.764 * i / 34.0
		var nose := _face(-END, x, 0.143, 0.016)
		chin.append(PackedVector3Array([nose + Vector3(0, -0.036, 0.123),
				nose + Vector3(0, -0.022, 0), nose, nose + Vector3(0, 0.01, 0.046)]))
	grid(graphite, chin, Vector3.FORWARD)
