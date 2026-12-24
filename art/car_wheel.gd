extends "car_mesh.gd"

# Local +Z faces outwards. All four corners share one wheel mesh.
var rubber := finish(Color("15171b"), 0.02, 0.74)
var dark := finish(Color("232730"), 0.64, 0.31)
var machined := finish(Color("a2acbb"), 0.78, 0.23)
var rotor := finish(Color("737682"), 0.65, 0.48)


func build() -> ArrayMesh:
	var tire := [Vector2(0.225, -0.100), Vector2(0.263, -0.112), Vector2(0.303, -0.109),
			Vector2(0.321, -0.094), Vector2(0.327, -0.078)]
	for z in [-0.056, -0.019, 0.019, 0.056]:
		tire.append_array([Vector2(0.327, z - 0.005), Vector2(0.319, z - 0.003),
				Vector2(0.319, z + 0.003), Vector2(0.327, z + 0.005)])
	tire.append_array([Vector2(0.327, 0.078), Vector2(0.321, 0.094), Vector2(0.303, 0.109),
			Vector2(0.284, 0.114), Vector2(0.278, 0.115), Vector2(0.276, 0.113),
			Vector2(0.258, 0.112), Vector2(0.238, 0.108), Vector2(0.223, 0.099)])
	lathe(rubber, Vector3.ZERO, tire, 64)
	lathe(dark, Vector3.ZERO, [Vector2(0.001, -0.086), Vector2(0.231, -0.086),
			Vector2(0.231, 0.102), Vector2(0.211, 0.105), Vector2(0.211, -0.072),
			Vector2(0.001, -0.072)], 64)
	lathe(machined, Vector3.ZERO, [Vector2(0.237, 0.095), Vector2(0.237, 0.106),
			Vector2(0.232, 0.111), Vector2(0.222, 0.111), Vector2(0.218, 0.105)], 64)
	lathe(rotor, Vector3.ZERO, [Vector2(0.176, 0.008), Vector2(0.176, 0.033),
			Vector2(0.169, 0.035), Vector2(0.067, 0.035)], 48)
	for i in 24:
		var a := TAU * i / 24.0
		var pos := Vector3(cos(a), sin(a), 0) * (0.148 if i % 2 else 0.161)
		lathe(dark, pos, [Vector2(0.005, 0.036), Vector2(0.0001, 0.036)], 6)
	lathe(dark, Vector3.ZERO, [Vector2(0.076, 0), Vector2(0.062, 0.086),
			Vector2(0.057, 0.093), Vector2(0.001, 0.093)], 32)
	lathe(machined, Vector3.ZERO, [Vector2(0.028, 0.092), Vector2(0.025, 0.101),
			Vector2(0.020, 0.101), Vector2(0.019, 0.092)], 24)
	for i in 5:
		var a := TAU * i / 5.0
		var pos := Vector3(cos(a), sin(a), 0) * 0.042
		lathe(machined, pos, [Vector2(0.008, 0.092), Vector2(0.008, 0.101),
				Vector2(0.005, 0.103), Vector2(0.001, 0.103)], 6)
		for branch in [-1.0, 1.0]:
			var web := []
			var edge := []
			for key in [Vector4(0.051, 0.014, 0.016, 0.086), Vector4(0.108, 0.017, 0.013, 0.091),
					Vector4(0.173, 0.039, 0.011, 0.113), Vector4(0.219, 0.063, 0.009, 0.107)]:
				var frame := Basis(Vector3.BACK, a + 0.13 * key.x / 0.22)
				var p := frame * Vector3(key.x, key.y * branch, key.w)
				var side: Vector3 = frame.y * key.z
				web.append(PackedVector3Array([p - side - Vector3.BACK * 0.031, p - side,
						p + side, p + side - Vector3.BACK * 0.031]))
				edge.append(PackedVector3Array([p - side * 0.72 + Vector3.BACK * 0.001,
						p + side * 0.72 + Vector3.BACK * 0.001]))
			grid(dark, web, Vector3.BACK)
			grid(machined, edge, Vector3.BACK)
	return bake()


func caliper() -> ArrayMesh:
	var lacquer := finish(Color("dc521d"), 0.35, 0.32, true)
	box(lacquer, Vector3(0.165, 0, 0.035), Vector3(0.052, 0.128, 0.052))
	box(lacquer, Vector3(0.153, 0, 0.054), Vector3(0.051, 0.092, 0.026))
	box(dark, Vector3(0.148, 0, 0.068), Vector3(0.008, 0.055, 0.003))
	return bake()
