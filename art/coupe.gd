extends Node3D
## Visual only. Origin at ground centre, nose -Z, right +X.

const Body := preload("car_body.gd")
const Wheel := preload("car_wheel.gd")

var _front: Array[Node3D] = []
var _wheels: Array[MeshInstance3D] = []
var _red: StandardMaterial3D
var _stop: StandardMaterial3D
var _spill: SpotLight3D
var _roll := 0.0


func _ready() -> void:
	var body := Body.new()
	_attach(self, "Coachwork", body.build())
	_red = body.running
	_stop = body.stop
	var builder := Wheel.new()
	var wheel := builder.build()
	var brake_unit := builder.caliper()
	for z in Body.AXLES:
		for s in Body.SIDES:
			var pivot := Node3D.new()
			pivot.name = ("Front" if z < 0.0 else "Rear") + ("Left" if s < 0.0 else "Right")
			pivot.position = Vector3(s * 0.765, Body.RADIUS, z)
			add_child(pivot)
			if z < 0.0:
				_front.append(pivot)
			var rim := _attach(pivot, "Wheel", wheel)
			rim.rotation.y = s * PI * 0.5
			_wheels.append(rim)
			var caliper := _attach(pivot, "Caliper", brake_unit)
			caliper.basis = rim.basis * Basis(Vector3.BACK, PI if s > 0.0 else 0.0)
	_contact_shadow()
	_spill = SpotLight3D.new()
	_spill.name = "BrakeSpill"
	_spill.position = Vector3(0, 0.615, 2.144)
	_spill.rotation = Vector3(-0.78, PI, 0.0)
	_spill.light_color = Color("ff1017")
	_spill.spot_angle = 56.0
	_spill.spot_range = 2.36
	_spill.spot_angle_attenuation = 1.6
	_spill.shadow_enabled = false
	add_child(_spill)
	feed(0.0, 0.0, 0.0, 0.0)


func feed(speed_mps: float, brake: float, steer: float, dt: float) -> void:
	if _spill == null:
		return
	_roll = fposmod(_roll - speed_mps * maxf(dt, 0.0) / Body.RADIUS, TAU)
	for i in _wheels.size():
		var s: float = Body.SIDES[i % 2]
		_wheels[i].basis = Basis(Vector3.RIGHT, _roll) * Basis(Vector3.UP, s * PI * 0.5)
	for pivot in _front:
		pivot.rotation.y = -0.475 * clampf(steer, -1.0, 1.0)
	var pressure := clampf(brake, 0.0, 1.0)
	var glow := sqrt(pressure)
	_red.emission_energy_multiplier = 7.6 + glow * 9.0
	_stop.emission_energy_multiplier = glow * 23.0
	_spill.visible = pressure > 0.0
	_spill.light_energy = 0.82 * pressure


func _attach(parent: Node, label: String, mesh: Mesh) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = label
	instance.mesh = mesh
	parent.add_child(instance)
	return instance


func _contact_shadow() -> void:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
void fragment() {
	vec2 p = abs(UV - vec2(0.5)) * vec2(2.24, 4.72);
	float underbody = 1.0 - smoothstep(0.0, 0.57, length(max(p - vec2(0.54, 1.76), vec2(0.0))));
	float tyre = 1.0 - smoothstep(0.06, 0.29, length((p - vec2(0.765, 1.275)) * vec2(1.15, 0.85)));
	ALBEDO = vec3(0.001);
	ALPHA = max(0.82 * underbody, 0.95 * tyre);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	var plane := PlaneMesh.new()
	plane.size = Vector2(2.24, 4.72)
	plane.material = mat
	var shadow := _attach(self, "Contact", plane)
	shadow.position.y = 0.012
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
