extends Node3D

const Veg := preload("res://world/veg_meshes.gd")
const CHUNK := 64.0
const END_EXTRA := 50.0
const MIN_SPACING := 1.68
const RANGES := [176.0, 176.0, 166.0, 146.0, 120.0, 106.0, 76.0, 74.0, 60.0]

var _rng := RandomNumberGenerator.new()
var _library: Array[ArrayMesh] = []
var _reach: Array[PackedFloat32Array] = []
var _trees: Dictionary[Vector2i, Vector2] = {}
var _batches: Array[MultiMeshInstance3D] = []


func build(route) -> void:
	for batch in _batches:
		batch.free()
	_batches.clear()
	if _library.is_empty():
		_library = Veg.new().make_library()
		for kind in Veg.GRASS:
			_reach.append(_branch_reach(_library[kind]))
	_rng.seed = 718061
	var finish: float = route.length_m + END_EXTRA
	var groups: Array[Array] = []
	for kind in _library.size():
		groups.append([])
	for chunk in ceili(finish / CHUNK):
		var start := chunk * CHUNK
		var end := minf(start + CHUNK, finish)
		var center: Vector3 = route.frame((start + end) * 0.5).origin
		# Keep the tiny, numerous ground plants in shorter culling units.
		for half in 2:
			var a := start + half * CHUNK * 0.5
			var b := minf(a + CHUNK * 0.5, end)
			if b <= a:
				break
			for side: float in [-1.0, 1.0]:
				var s := a
				while s < b:
					_patch(route, groups, side, s, minf(s + 8.0, b))
					s += 8.0
			for kind in range(Veg.GRASS, _library.size()):
				_flush(groups[kind], kind, center)
		for kind in Veg.GRASS:
			_flush(groups[kind], kind, center)
	_trees.clear()


func _patch(route, groups: Array[Array], side: float, a: float, b: float) -> void:
	var s := (a + b) * 0.5
	var road: Transform3D = route.frame(s)
	var bank: Vector3 = route.point(s, 9.0 * side)
	var downhill := smoothstep(-2.4, 1.2, road.origin.y - bank.y)
	var phase := s + 123.0 * side
	# Clearings on falling ground reveal the valley. Underbrush follows a
	# different rhythm, leaving stretches of exposed roots and light trunks.
	var gap := smoothstep(0.77, 1.06, sin(phase * 0.018) + 0.24 * sin(phase * 0.043))
	gap *= lerpf(0.42, 1.0, downhill)
	var thicket := smoothstep(-0.87, 0.96, sin(phase * 0.079) + 0.46 * cos(s * 0.157 + side))
	var density := (0.79 + 0.12 * cos(phase * 0.097)) * (1.0 - gap)
	var span := b - a
	var rows := ceili(span / 2.67)
	for i in rows:
		for band in 5:
			if _rng.randf() > density * (span / (2.67 * rows)):
				continue
			var station := a + (i + _rng.randf()) * span / rows
			var distance := 5.0 + (band + _rng.randf()) * 3.0
			var p: Vector3 = route.point(station, distance * side)
			if not _reserve_tree(p):
				continue
			var kind := _rng.randi_range(Veg.HIGH, Veg.SPREAD)
			if distance < 7.1:
				kind = Veg.HIGH if _rng.randf() > 0.3 else Veg.FORK
			elif _rng.randf() < 0.15 + thicket * 0.23:
				kind = Veg.YOUNG
			var scale_y := _r(0.82, 1.24)
			var girth := scale_y * _r(0.42, 0.94)
			var limit := _width_limit(kind, road, p, distance, scale_y)
			if limit < 0.72 * girth:
				kind = Veg.HIGH
				limit = _width_limit(kind, road, p, distance, scale_y)
			_plant(groups[kind], p, minf(girth, limit), scale_y)

	var cover := (0.28 + 1.62 * thicket) * (1.0 - 0.93 * gap)
	for i in floori(span * cover + _rng.randf()):
		var tall := _rng.randf() < 0.45
		var edge := 6.45 if tall else 5.48
		var distance := edge + pow(_rng.randf(), 1.67) * (13.4 - edge)
		var p: Vector3 = route.point(_r(a, b), distance * side)
		var size := _r(0.58, 1.26)
		var kind := Veg.HAZEL if tall else Veg.BRAMBLE
		var height := size * _r(0.71, 1.31)
		_plant(groups[kind], p, minf(size, _width_limit(kind, road, p, distance, height)), height)

	# Shear the ground layer along the bank, keeping the blades upright.
	var shoulder: Vector3 = route.point(s, 4.4 * side)
	var across := (bank - shoulder).slide(Vector3.UP)
	var slope := across * ((bank.y - shoulder.y) / maxf(0.01, across.length_squared()))
	slope += road.basis.z.slide(Vector3.UP) * road.basis.z.y
	var abundance := 0.5 + 0.5 * sin(phase * 0.34 + 1.7 * cos(s * 0.127))
	for i in floori(span * (2.6 + 2.7 * abundance) + _rng.randf()):
		var distance := 4.56 + pow(_rng.randf(), 1.85) * 3.69
		var p: Vector3 = route.point(_r(a, b), distance * side)
		var size := _r(0.48, 1.22) * smoothstep(3.9, 5.35, distance)
		_plant(groups[Veg.GRASS], p, size * _r(0.91, 1.43), size, slope)
	for i in floori(span * (0.73 + 1.73 * abundance) + _rng.randf()):
		var kind := Veg.BRAKE if _rng.randf() < 0.24 + thicket * 0.47 else Veg.RUSSET
		var distance := _r(5.16, 9.6) if kind == Veg.BRAKE else _r(4.69, 7.45)
		var p: Vector3 = route.point(_r(a, b), distance * side)
		var size := _r(0.59, 1.27)
		_plant(groups[kind], p, size, size * _r(0.73, 1.17), slope)


# Cumulative horizontal reach at half-metre intervals. A tree below the
# shoulder can have its crown at windshield height even with a clear trunk.
func _branch_reach(mesh: ArrayMesh) -> PackedFloat32Array:
	var reach := PackedFloat32Array()
	reach.resize(48)
	for surface in mesh.get_surface_count():
		var vertices: PackedVector3Array = mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
		for v in vertices:
			var row := clampi(floori(v.y * 2.0), 0, reach.size() - 1)
			reach[row] = maxf(reach[row], Vector2(v.x, v.z).length())
	for i in range(1, reach.size()):
		reach[i] = maxf(reach[i - 1], reach[i])
	return reach


func _width_limit(kind: int, road: Transform3D, p: Vector3, distance: float, height: float) -> float:
	var road_y := road.origin.y + (p - road.origin).dot(road.basis.z) * road.basis.z.y
	var row := floori((road_y + 3.1 - p.y) * 2.0 / height)
	var reach := _reach[kind]
	return (distance - 4.26) / maxf(0.01, reach[clampi(row, 0, reach.size() - 1)])


# A bend compresses the inside bands. Test in world XZ, across chunk boundaries.
func _reserve_tree(point: Vector3) -> bool:
	var p := Vector2(point.x, point.z)
	var cell := Vector2i((p / MIN_SPACING).floor())
	if _trees.has(cell):
		return false
	for x in range(-1, 2):
		for y in range(-1, 2):
			var near := cell + Vector2i(x, y)
			if _trees.has(near) and _trees[near].distance_squared_to(p) < MIN_SPACING * MIN_SPACING:
				return false
	_trees[cell] = p
	return true


func _plant(group: Array, p: Vector3, width: float, height: float, slope := Vector3.ZERO) -> void:
	var basis := Basis(Vector3.UP, _r(-PI, PI)).scaled(Vector3(width, height, width))
	basis.x.y = basis.x.dot(slope)
	basis.z.y = basis.z.dot(slope)
	group.append(Transform3D(basis, p))


func _flush(group: Array, kind: int, center: Vector3) -> void:
	if group.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _library[kind]
	mm.instance_count = group.size()
	for i in group.size():
		var local: Transform3D = group[i]
		local.origin -= center
		mm.set_instance_transform(i, local)
		var value := _r(0.39, 0.92)
		var warmth := _r(0.77, 1.04)
		mm.set_instance_color(i, Color(value * warmth, value, value * (1.74 - warmth)))
	var batch := MultiMeshInstance3D.new()
	batch.multimesh = mm
	batch.position = center
	batch.visibility_range_end = RANGES[kind]
	batch.visibility_range_end_margin = 5.0
	if kind >= Veg.YOUNG:
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(batch)
	_batches.append(batch)
	group.clear()


func _r(lo: float, hi: float) -> float:
	return _rng.randf_range(lo, hi)
