extends RefCounted

const Atlas := preload("res://world/veg_atlas.gd")
const GOLDEN_ANGLE := 2.399963
enum { HIGH, FORK, SPREAD, YOUNG, HAZEL, BRAMBLE, GRASS, BRAKE, RUSSET }

var _rng := RandomNumberGenerator.new()
var _wood := SurfaceTool.new()
var _leaves := SurfaceTool.new()
var _wood_count := 0
var _leaf_count := 0
var _bark: StandardMaterial3D
var _green: StandardMaterial3D


func make_library() -> Array[ArrayMesh]:
	var atlas := Atlas.new()
	_bark = atlas.bark()
	_green = atlas.foliage()
	var meshes: Array[ArrayMesh] = []
	for kind in RUSSET + 1:
		_rng.seed = 9182 + 2387 * kind
		_wood_count = 0
		_leaf_count = 0
		_wood.begin(Mesh.PRIMITIVE_TRIANGLES)
		_wood.set_material(_bark)
		_leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
		_leaves.set_material(_green)
		match kind:
			HIGH: _tree(16.5, 0.36, 0.49, 3.8, Atlas.LAUREL)
			FORK: _tree(13.0, 0.31, 0.34, 4.3, Atlas.OAK, true)
			SPREAD: _tree(10.4, 0.26, 0.31, 3.6, Atlas.WILLOW)
			YOUNG: _tree(7.1, 0.125, 0.23, 2.1, Atlas.COPPICE, true)
			HAZEL: _shrub(1.8, 1.1, Atlas.LAUREL)
			BRAMBLE: _shrub(0.87, 0.88, Atlas.COPPICE)
			GRASS: _tussock()
			BRAKE: _bracken()
			RUSSET: _litter()
		var mesh := ArrayMesh.new()
		if kind < GRASS:
			_wood.commit(mesh)
		_leaves.commit(mesh)
		meshes.append(mesh)
	return meshes


func _tree(height: float, radius: float, crown_base: float, spread: float, tile: int, fork := false) -> void:
	var lean := _radial(_r(0, TAU)) * height * _r(0.021, 0.075)
	var tone := Color(1.0, 0.99, 0.94) if fork else Color(0.84, 0.88, 0.87)
	var axis := PackedVector3Array()
	var girth := PackedFloat32Array()
	var levels := PackedFloat32Array([-0.08, 0.0, 0.035, 0.12, 0.23, 0.35, 0.48, 0.61, 0.74, 0.87, 1.0])
	for t in levels:
		var bend := lean * t + _radial(_r(0, TAU)) * radius * clampf(t * 1.6, 0, 0.85)
		axis.append(Vector3.UP * height * t + bend)
		girth.append(radius * (1.0 - pow(absf(t), 1.5) * 0.92 + 0.53 * maxf(0, 1.0 - t * 23.0)))
	_tube(axis, girth, 11 if radius > 0.2 else 8, tone, true)

	for i in 6:
		var out := _radial(i * TAU / 6 + _r(-0.23, 0.23))
		var toe := out * radius * _r(2.1, 3.5)
		_tube([Vector3.UP * radius * _r(1.5, 3.1) + out * radius * 0.59,
			toe * 0.53 + Vector3.UP * radius * 0.25, toe + Vector3.DOWN * 0.54],
			[radius * 0.39, radius * 0.57, radius * 0.14], 5, tone * 0.64)

	if fork:
		var split := axis[4]
		var reach := _radial(1.3) * spread * 0.55
		var crotch := split + reach * 0.61 + Vector3.UP * height * 0.19
		var top := crotch + reach * 0.48 + Vector3.UP * height * 0.39
		_tube([split, crotch, top.lerp(crotch, 0.43) + reach * 0.2, top],
			[radius * 0.73, radius * 0.56, radius * 0.37, 0.026], 7, tone)
		for i in 5:
			_limb(crotch.lerp(top, i * 0.23), i * GOLDEN_ANGLE, spread * _r(0.38, 0.69),
				radius * 0.24, tile, tone)

	# Broken stubs and fine bare wood are deliberately left below the leaf line.
	for i in 5:
		var base := axis[3].lerp(axis[4], _r(0, 1)) if i < 3 else axis[4].lerp(axis[5], _r(0, 1))
		var ray := _radial(i * GOLDEN_ANGLE)
		var elbow := base + (ray + Vector3.UP * _r(-0.15, 0.83)) * radius * _r(1.1, 1.74)
		var tip := elbow + (ray + Vector3.UP * _r(-0.42, 1.25)) * radius * _r(0.47, 1.51)
		_tube([base, elbow, tip], [radius * 0.29, radius * 0.16, radius * 0.06], 5, tone)
		if i >= 3:
			_frond(tip, ray + Vector3.UP * 0.67, radius * 4.3, radius * 5.3, Atlas.SNAG)

	var limbs := 13 if height > 9.0 else 9
	for i in limbs:
		var t := float(i) / limbs
		var fraction := lerpf(crown_base, 0.965, t)
		var row := levels.bsearch(fraction)
		var weight := inverse_lerp(levels[row - 1], levels[row], fraction)
		var base := axis[row - 1].lerp(axis[row], weight)
		var extent := spread * (1.0 - 0.54 * t * t) * _r(0.75, 1.17)
		_limb(base, i * GOLDEN_ANGLE + _r(-0.42, 0.42), extent,
			radius * (0.39 - t * 0.28), tile, tone)
	for i in 4:
		_frond(axis[-1], _radial(i * 1.57) + Vector3.UP, spread * 0.49, spread * 0.62, tile)


func _limb(base: Vector3, angle: float, reach: float, radius: float, tile: int, tone: Color) -> void:
	var ray := _radial(angle)
	var elbow := base + (ray * 0.34 + Vector3.UP * _r(0.1, 0.44)) * reach
	var wrist := elbow + (_radial(angle + _r(-0.48, 0.48)) * 0.38 + Vector3.UP * _r(-0.09, 0.31)) * reach
	var tip := wrist + (ray * 0.25 + Vector3.UP * _r(0.13, 0.36)) * reach
	_tube([base, elbow, wrist, tip], [radius, radius * 0.71, radius * 0.39, radius * 0.11], 5, tone)
	var size := reach * _r(0.48, 0.67)
	for side in [-1.0, 1.0]:
		var start := elbow.lerp(wrist, _r(0.0, 0.72))
		var offshoot := _radial(angle + side * _r(0.61, 1.28))
		var end := start + (offshoot + Vector3.UP * _r(0.12, 0.91)) * reach * _r(0.31, 0.47)
		_tube([start, end], [radius * 0.46, radius * 0.078], 4, tone)
		_frond(start, end - start, size * 1.26, size * 1.44, tile)
		_frond(end, offshoot + Vector3.UP * _r(-0.65, 1.4), size, size * 1.27, tile)
		_frond(end, ray + Vector3.UP * _r(0.3, 1.45), size * 0.92, size * 1.32, tile)
	_frond(wrist, tip - wrist, size * 1.28, size * 1.39, tile)
	_frond(tip, ray + Vector3.UP * _r(-0.41, 1.02), size, size * 1.4, tile)
	_frond(elbow, Vector3.UP + ray * 0.52, size * 1.29, size * 1.54, tile, Color(0.8, 0.87, 0.8))


func _shrub(height: float, breadth: float, tile: int) -> void:
	for i in 9:
		var angle := i * GOLDEN_ANGLE + _r(-0.24, 0.24)
		var out := _radial(angle)
		var foot := Vector3.DOWN * 0.19 + out * _r(0.0, 0.09)
		var waist := out * breadth * _r(0.18, 0.43) + Vector3.UP * height * _r(0.19, 0.38)
		var tip := out * breadth * _r(0.53, 1.02) + Vector3.UP * height * _r(0.37, 0.88)
		var size := breadth * _r(0.58, 1.01)
		_tube([foot, waist, tip], [0.033, 0.021, 0.006], 4, Color(0.71, 0.71, 0.62))
		_frond(waist, tip - waist, size * 1.3, size, tile)
		_frond(tip, out + Vector3.UP * _r(-0.83, 1.9), size, size * 1.16, tile)
		_frond(tip, Vector3.UP - out * 0.31, size * 0.93, size * 1.09, tile)
		_frond(waist, _radial(angle + 0.93) + Vector3.UP * 0.42, size, size, Atlas.COPPICE)
		_frond(foot, out * 1.3 + Vector3.UP, size, size, tile, Color(0.65, 0.7, 0.57))


func _tussock() -> void:
	for i in 6:
		var ray := _radial(i * GOLDEN_ANGLE)
		var foot := ray * _r(0.02, 0.13) + Vector3.DOWN * 0.091
		var tile := Atlas.SEED if i < 2 else Atlas.SEDGE
		_frond(foot, Vector3.UP + ray * _r(0.09, 0.61), _r(0.36, 0.72), _r(0.51, 0.86), tile)


func _bracken() -> void:
	for i in 12:
		var ray := _radial(i * GOLDEN_ANGLE)
		var angle := _r(0.33, 1.31)
		var axis := ray * cos(angle) + Vector3.UP * sin(angle)
		_frond(Vector3.DOWN * 0.08, axis, _r(0.55, 0.97), _r(0.18, 0.31), Atlas.FERN)


func _litter() -> void:
	for i in 7:
		var ray := _radial(i * GOLDEN_ANGLE)
		var tint := Color(1.0, _r(0.51, 0.81), 0.47)
		_frond(Vector3.DOWN * 0.046, ray + Vector3.UP * _r(0.39, 0.87),
			_r(0.23, 0.49), _r(0.31, 0.55), Atlas.COPPICE if i % 3 else Atlas.SNAG, tint)


# Ring seams duplicate the first vertex for wrapped bark UVs. Transport the
# radial frame through bends so a fork cannot flip the grain by half a turn.
func _tube(path: PackedVector3Array, radii: PackedFloat32Array, sides: int, tint: Color, trunk := false) -> void:
	var u_axis := Vector3.RIGHT
	var length := 0.0
	var start := _wood_count
	_wood_count += path.size() * (sides + 1)
	var grain_scale := maxf(0.38, TAU * radii[1 if trunk else 0])
	for j in path.size():
		var along := (path[mini(j + 1, path.size() - 1)] - path[maxi(j - 1, 0)]).normalized()
		if j == 0 and absf(along.x) > 0.86:
			u_axis = Vector3.BACK
		u_axis = u_axis.slide(along).normalized()
		var v_axis := u_axis.cross(along)
		if j > 0:
			length += path[j].distance_to(path[j - 1])
		var shade := tint
		if trunk and j <= 2:
			shade *= Color(0.48, 0.58, 0.42).lerp(Color.WHITE, j * 0.34)
		for k in sides + 1:
			var u := float(k) / sides
			var a := TAU * u
			var normal := u_axis * cos(a) + v_axis * sin(a)
			var flute := sin(a * 5.0 + 0.31) * (0.135 if trunk and j < 3 else 0.047)
			_wood.set_normal(normal)
			_wood.set_tangent(Plane(normal.cross(along), 1.0))
			_wood.set_uv(Vector2(u, -length / (grain_scale * 1.65)))
			_wood.set_color(shade)
			_wood.add_vertex(path[j] + normal * radii[j] * (1.0 + flute))
		if j > 0:
			for k in sides:
				_quad(_wood, start + k, sides + 1)
			start += sides + 1
	for k in range(1, sides - 1):
		_wood.add_index(start)
		_wood.add_index(start + k)
		_wood.add_index(start + k + 1)


# Fold each spray along its midrib. The bend, roll and normal gradient break
# up the planar highlight that a stack of upright crossed quads would give.
func _frond(base: Vector3, direction: Vector3, length: float, width: float, tile: int, tint := Color.WHITE) -> void:
	var axis := direction.normalized()
	var side := axis.cross(Vector3.UP).normalized()
	var fern := tile == Atlas.FERN
	side = side.rotated(axis, _r(-0.41, 0.41) if fern else _r(-1.2, 1.2))
	var face := axis.cross(side)
	var fold := _r(0.064, 0.21) * width
	var origin := Vector2(tile % 4, tile >> 2)
	var start := _leaf_count
	var rows := 3 if fern else 2
	_leaf_count += rows * 3
	var value := _r(0.74, 1.09)
	for j in rows:
		var t := float(j) / (rows - 1)
		var mid := base + axis * length * t
		if fern:
			mid.y += length * t * (0.41 - t * 0.57)
		var shade := tint * (value * lerpf(0.51, 1.0, t))
		shade.a = 1.0
		for k in 3:
			var x := float(k - 1)
			var point := mid + side * (width * x * 0.5) - face * (fold * absf(x))
			_leaves.set_normal((face + side * x * 0.52 + axis * (t - 0.5) * 0.61).normalized())
			_leaves.set_uv((origin + Vector2(k * 0.5, 1.0 - t)) / Atlas.GRID)
			_leaves.set_color(shade)
			_leaves.add_vertex(point)
		if j > 0:
			_quad(_leaves, start, 3)
			_quad(_leaves, start + 1, 3)
			start += 3


func _quad(surface: SurfaceTool, a: int, stride: int) -> void:
	surface.add_index(a)
	surface.add_index(a + 1)
	surface.add_index(a + stride)
	surface.add_index(a + 1)
	surface.add_index(a + stride + 1)
	surface.add_index(a + stride)


func _radial(angle: float) -> Vector3:
	return Vector3(cos(angle), 0, sin(angle))


func _r(lo: float, hi: float) -> float:
	return _rng.randf_range(lo, hi)
