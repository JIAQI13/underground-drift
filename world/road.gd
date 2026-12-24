extends Node3D

const SURFACE := preload("res://world/asphalt.gdshader")
const OFFSETS := [-30.0, -16.0, -9.0, -6.5, -5.4, -4.38, -3.8, 0.0, 3.8, 4.38, 5.4, 6.5, 9.0, 16.0, 30.0]
var route
var _road_mat := ShaderMaterial.new()
var _pieces := {}
var _models := {}
var _sign := StandardMaterial3D.new()

func build(track) -> void:
	route = track
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.29
	noise.seed = 8021
	noise.fractal_octaves = 4
	var grain := noise.get_seamless_image(512, 512)
	grain.generate_mipmaps()
	_road_mat.shader = SURFACE
	_road_mat.set_shader_parameter("grit", ImageTexture.create_from_image(grain))
	for kind in ["asphalt_04", "forest_floor"]:
		for channel in ["diff", "nor_gl", "arm"]:
			var map: Texture2D = load("res://art/ground/%s_%s.jpg" % [kind, channel])
			_road_mat.set_shader_parameter(kind + "_" + channel, map)
	_make_models()
	for start in range(0, int(route.length_m) + 110, 96):
		_surface(start)
		_props(start)
	for event in route.signs:
		_warning(event.x, event.y)
	_warning(19, 0)
	_warning(route.length_m-18, 2)

func _surface(start: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var width := OFFSETS.size()
	for row in 49:
		var distance := start + row * 2
		var frame: Transform3D = route.frame(distance)
		for col in width:
			var lateral: float = OFFSETS[col]
			var normal := frame.basis.y
			if absf(lateral) > 4.38:
				normal = (route.point(distance, lateral + 0.25) - route.point(distance, lateral - 0.25)).cross(-frame.basis.z).normalized()
			st.set_normal(normal)
			st.set_uv(Vector2(lateral, distance))
			st.add_vertex(route.point(distance, lateral))
			if col > 0 and row > 0:
				var idx := row * width + col
				st.add_index(idx-width-1)
				st.add_index(idx-1)
				st.add_index(idx)
				st.add_index(idx-width-1)
				st.add_index(idx)
				st.add_index(idx-width)
	st.generate_tangents()
	st.set_material(_road_mat)
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 210
	add_child(node)

func _make_models() -> void:
	for desc in [
		["stake", Color("858378"), 0.0], ["band", Color("141614"), 0.0],
		["amber", Color("ffac26"), 0.22], ["silver", Color("fbf8dc"), 0.21],
		["steel", Color("727477"), 0.0], ["wood", Color("665143"), 0.0],
		["white", Color("d8d8ce"), 0.0], ["tarmac", Color("222322"), 0.0]
	]:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = desc[1]
		mat.roughness = 0.82
		if desc[2] > 0.0:
			mat.emission_enabled = true
			mat.emission = desc[1]
			mat.emission_energy_multiplier = desc[2]
		var block := BoxMesh.new()
		block.material = mat
		_models[desc[0]] = block
	_sign.albedo_color = Color("cb8a19")
	_sign.roughness = 0.8
	_sign.emission_enabled = true
	_sign.emission = Color("e7a329")
	_sign.emission_energy_multiplier = 0.014
	var panel := BoxMesh.new()
	panel.material = _sign
	_models["yellow"] = panel

func _box(key: String, tr: Transform3D, local: Vector3, dims: Vector3, angle := 0.0) -> void:
	if not _pieces.has(key):
		_pieces[key] = []
	var basis := tr.basis * Basis(Vector3.BACK, angle).scaled_local(dims)
	_pieces[key].append(Transform3D(basis, tr * local))

func _emit() -> void:
	for key in _pieces:
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = _models[key]
		multi.instance_count = _pieces[key].size()
		for i in multi.instance_count:
			multi.set_instance_transform(i, _pieces[key][i])
		var item := MultiMeshInstance3D.new()
		item.multimesh = multi
		item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		item.visibility_range_end = 154
		add_child(item)
	_pieces.clear()

func _props(start: int) -> void:
	for d in range(start, start + 96, 4):
		var tr: Transform3D = route.frame(d)
		if d % 8 == 0 and sin(d*3.79) < 0.86:
			for side in [-1, 1]:
				_box("amber",tr,Vector3(0.265*side,0.011,0),Vector3(0.088,0.024,0.091))
		if absf(d-route.length_m) <= 2 and d <= route.length_m:
			for j in 14:
				_box("white",tr,Vector3(-3.38 + 0.52*j,0.012,0),Vector3(0.29,0.01,1.42))
		for side in [-1.0, 1.0]:
			var outside: bool = route.high_side(d) * side < -0.5
			if outside and (absf(route.curve(d)) > 0.005 or sin(d * 0.053) > 0.3):
				var p: Vector3 = route.point(d, 4.18*side)
				var q: Vector3 = route.point(d + 4, 4.18*side)
				var support := Transform3D(Basis.looking_at(q - p, Vector3.UP), p)
				var span := p.distance_to(q)
				_box("wood", support, Vector3(side*0.09,0.38,0), Vector3(0.17,0.93,0.15))
				_box("steel",support,Vector3(0,0.63,-span*0.5),Vector3(0.072,0.29,span+0.04))
				for h in [0.56,0.72]:
					_box("stake",support,Vector3(-side*0.04,h,-span*0.5),Vector3(0.073,0.044,span+0.04))
				if d % 12 == 0:
					_box("silver",support,Vector3(-side*0.085,0.77,0),Vector3(0.088,0.056,0.08))
			elif d % 24 == (0 if side > 0 else 12) and sin(d*1.951) < 0.72:
				var x: float = side * (4.16+0.14*sin(d*0.413))
				var post := tr.translated_local(Vector3(x,0.045*sin(d*2.9),0))
				post.basis *= Basis(Vector3.BACK, sin(d*0.76)*0.091)
				_box("stake",post,Vector3(0,0.38,0),Vector3(0.085,0.91,0.071))
				_box("band",post,Vector3(0,0.67,0),Vector3(0.088,0.18,0.076))
				_box("silver",post,Vector3(0,0.69,0.041),Vector3(0.068,0.089,0.01))
	_emit()

func _warning(d: float, direction: float) -> void:
	var tr: Transform3D = route.frame(d)
	tr.origin += tr.basis.x * 4.22
	tr.basis = tr.basis.rotated(Vector3.UP, -0.12)
	_box("steel",tr,Vector3(0,0.88,0),Vector3(0.063,1.97,0.06))
	_box("band",tr,Vector3(0,1.93,0.044),Vector3(0.88,0.88,0.045),PI*0.25)
	_box("yellow",tr,Vector3(0,1.93,0.07),Vector3(0.825,0.825,0.018),PI*0.25)
	if direction == 0:
		for i in 24:
			var t := i / 23.0
			_box("band",tr,Vector3(sin(TAU*t)*0.093,1.65+0.51*t,0.085),Vector3(0.085,0.057,0.01))
		_box("band",tr,Vector3(0,2.20,0.086),Vector3(0.13,0.13,0.01),PI*0.25)
	elif direction == 2:
		for x in 5:
			for y in 4:
				if (x+y)%2 == 0:
					_box("band",tr,Vector3(0.11*(x-2),1.93+0.11*(y-1.5),0.089),Vector3(0.11,0.11,0.02))
	else:
		var side := signf(direction)
		_box("band",tr,Vector3(-0.11*side,1.84,0.089),Vector3(0.09,0.34,0.019))
		_box("band",tr,Vector3(0.05*side,2.03,0.089),Vector3(0.39,0.09,0.019))
		for sign_y in [-1,1]:
			_box("band",tr,Vector3(0.167*side,2.03+0.073*sign_y,0.09),Vector3(0.214,0.081,0.02),-0.82*side*sign_y)
	_emit()
