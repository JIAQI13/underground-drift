extends Node3D

const ROCKS := preload("res://art/scans/rock_moss_set_01.glb")
const FERNS := preload("res://art/scans/fern_02.glb")

# The source scenes arrange independent variants on a display grid.
func _variants(scene: PackedScene) -> Array[Mesh]:
	var root := scene.instantiate()
	var meshes: Array[Mesh] = []
	for item: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		meshes.append(item.mesh)
	root.free()
	return meshes

func build(route) -> void:
	var rocks := _variants(ROCKS)
	var ferns := _variants(FERNS)
	var rng := RandomNumberGenerator.new()
	rng.seed = 35928
	var s := 12.0
	while s < route.length_m + 40.0:
		var side := signf(route.high_side(s))
		if side != 0.0:
			for i in rng.randi_range(1, 3):
				var rock := rocks[rng.randi_range(0, rocks.size() - 1)]
				var size := rng.randf_range(0.46, 1.04)
				var at := s + i * 1.86
				# Even a rotated stone must clear the guide posts and driving surface.
				var p: Vector3 = route.point(at, side * (4.55 + _radius(rock) * size))
				_place(rock, p, size, rng.randf_range(-PI, PI), 82.0)
			for i in rng.randi_range(3, 6):
				var fern := ferns[rng.randi_range(0, ferns.size() - 1)]
				var size := rng.randf_range(0.88, 1.52)
				var at := s + rng.randf_range(-4.5, 6.5)
				var p: Vector3 = route.point(at, side * (4.42 + _radius(fern) * size + rng.randf_range(0, 0.65)))
				_place(fern, p - Vector3.UP * 0.055, size, rng.randf_range(-PI, PI), 52.0)
		s += rng.randf_range(10.0, 30.0)

func _radius(mesh: Mesh) -> float:
	var b := mesh.get_aabb()
	return Vector2(maxf(-b.position.x, b.end.x), maxf(-b.position.z, b.end.z)).length()

func _place(mesh: Mesh, at: Vector3, size: float, yaw: float, reach: float) -> void:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), at)
	piece.visibility_range_end = reach
	piece.visibility_range_end_margin = 4.0
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(piece)
