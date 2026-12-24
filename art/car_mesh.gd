extends RefCounted
## Small indexed loft builder. Each finish becomes one surface, even for the LEDs.

class Batch:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()

var _batches: Dictionary[Material, Batch] = {}


static func finish(color: Color, metal: float, rough: float, coat := false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metal
	mat.roughness = rough
	mat.clearcoat_enabled = coat
	if coat:
		mat.clearcoat = 0.9
		mat.clearcoat_roughness = 0.16
	return mat


static func luminous(base: Color, light: Color, energy: float) -> StandardMaterial3D:
	var mat := finish(base, 0.12, 0.22)
	mat.emission_enabled = true
	mat.emission = light
	mat.emission_energy_multiplier = energy
	return mat


func bake() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for material in _batches:
		var b := _batches[material]
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = b.points
		data[Mesh.ARRAY_NORMAL] = b.normals
		data[Mesh.ARRAY_INDEX] = b.indices
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
		mesh.surface_set_material(mesh.get_surface_count() - 1, material)
	_batches.clear()
	return mesh


## Rows run along the loft, columns around it. An outward hint orients mirrored
## panels without changing the order of the control points.
func grid(mat: Material, rows: Array, outward := Vector3.ZERO, loop := false) -> void:
	if not _batches.has(mat):
		_batches[mat] = Batch.new()
	var b := _batches[mat]
	var base := b.points.size()
	var w: int = rows[0].size()
	var h := rows.size()
	var flip := false
	if outward != Vector3.ZERO:
		var i := (w - 1) >> 1
		var j := (h - 1) >> 1
		var u: Vector3 = rows[j][i + 1] - rows[j][i]
		var v: Vector3 = rows[j + 1][i] - rows[j][i]
		flip = u.cross(v).dot(outward) < 0.0
	for y in h:
		var row: PackedVector3Array = rows[y]
		var prev: PackedVector3Array = rows[maxi(0, y - 1)]
		var next: PackedVector3Array = rows[mini(h - 1, y + 1)]
		b.points.append_array(row)
		for x in w:
			var left := x - 1 if x > 0 or loop else 0
			var right := (x + 1) % w if loop else mini(w - 1, x + 1)
			var du := row[right] - row[left]
			var dv := next[x] - prev[x]
			var n := du.cross(dv).normalized()
			b.normals.append(-n if flip else n)
			if y == h - 1 or right == x:
				continue
			var a := base + y * w + x
			var c := base + y * w + right
			if flip:
				b.indices.append_array(PackedInt32Array([a, c, a + w, c, c + w, a + w]))
			else:
				b.indices.append_array(PackedInt32Array([a, a + w, c, c, a + w, c + w]))


func quad(mat: Material, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3) -> void:
	grid(mat, [PackedVector3Array([a, b]), PackedVector3Array([d, c])], normal)


func box(mat: Material, center: Vector3, size: Vector3, basis := Basis.IDENTITY) -> void:
	var axes := [basis.x * size.x * 0.5, basis.y * size.y * 0.5, basis.z * size.z * 0.5]
	for i in 3:
		var u: Vector3 = axes[(i + 1) % 3]
		var v: Vector3 = axes[(i + 2) % 3]
		for s in [-1.0, 1.0]:
			var n: Vector3 = axes[i] * s
			var p := center + n
			quad(mat, p - u - v, p + u - v, p + u + v, p - u + v, n)


## Revolve (radius, depth) about the local Z axis. Traverse the outside from
## low to high depth, then return along the inside for a hollow rim.
func lathe(mat: Material, center: Vector3, profile: Array, steps := 48, basis := Basis.IDENTITY) -> void:
	var rows := []
	var circle := PackedVector3Array()
	for i in steps:
		var a := TAU * i / steps
		circle.append(basis.x * cos(a) + basis.y * sin(a))
	for pair in profile:
		var row := PackedVector3Array()
		var origin: Vector3 = center + basis.z * pair.y
		for radial in circle:
			row.append(origin + radial * pair.x)
		rows.append(row)
	grid(mat, rows, Vector3.ZERO, true)


func tube(mat: Material, path: PackedVector3Array, radius: float, steps := 6) -> void:
	var rows := []
	var up := Vector3.UP
	for i in path.size():
		var tangent := (path[mini(path.size() - 1, i + 1)] - path[maxi(i - 1, 0)]).normalized()
		if absf(tangent.dot(up)) > 0.98:
			up = Vector3.RIGHT if absf(tangent.x) < 0.9 else Vector3.BACK
		var u := up.cross(tangent).normalized()
		up = tangent.cross(u)
		var row := PackedVector3Array()
		for j in steps:
			var a := TAU * j / steps
			row.append(path[i] + (u * cos(a) + up * sin(a)) * radius)
		rows.append(row)
	grid(mat, rows, Vector3.ZERO, true)
