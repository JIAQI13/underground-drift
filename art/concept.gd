extends Node3D

const Instruments := preload("res://ui/cabin_instruments.gd")
const INTERIOR_LAYER := 4
var _wheel: Node3D
var _rest: Basis
var _gauges := Instruments.new()
var _spill := OmniLight3D.new()

func _ready() -> void:
	var scene: PackedScene = load("res://art/concept_interior.glb")
	var interior := scene.instantiate() as Node3D
	add_child(interior)
	interior.rotate_y(PI)
	for mesh: MeshInstance3D in interior.find_children("*", "MeshInstance3D", true, false):
		mesh.layers = INTERIOR_LAYER
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wheel = interior.find_child("InteriorSteeringCylinder", true, false)
	# Remove the steering lock baked into the showcase pose.
	_rest = _wheel.basis * Basis(Vector3.UP, deg_to_rad(15))

	_spill.position = Vector3(0.12, 1.04, -0.82)
	_spill.omni_range = 1.35
	_spill.light_cull_mask = INTERIOR_LAYER
	_spill.light_specular = 0.32
	add_child(_spill)

	var cluster := SubViewport.new()
	cluster.disable_3d = true
	cluster.size = Vector2i(768, 288)
	cluster.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(cluster)
	cluster.add_child(_gauges)
	_gauges.scale = Vector2(1.54, 1.54)
	_gauges.position = Vector2(384, 135)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_texture = cluster.get_texture()
	var panel := QuadMesh.new()
	panel.size = Vector2(0.383, 0.144)
	panel.material = material
	var display := MeshInstance3D.new()
	display.mesh = panel
	display.position = Vector3(0.005, 0.746, -1.195)
	display.rotation.x = -0.29
	display.layers = INTERIOR_LAYER
	display.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(display)

func feed(run, flare: float) -> void:
	_wheel.basis = _rest * Basis(Vector3.UP, -run.steer * deg_to_rad(112.0))
	_gauges.set_readings(run.speed * 3.6, run.rpm, run.gear)
	_spill.light_color = Color("afc1d0").lerp(Color("ff3725"), flare)
	_spill.light_energy = 0.115 + flare * 0.35
