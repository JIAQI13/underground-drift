extends Node3D

const Road := preload("res://world/road.gd")
const Forest := preload("res://world/forest.gd")
const Roadside := preload("res://world/roadside.gd")
const Concept := preload("res://art/concept.gd")
const LowBeam := preload("res://art/low_beam.gd")
const Coupe := preload("res://art/coupe.gd")
const Lens := preload("res://game/lens.gdshader")
const Cockpit := preload("res://ui/cockpit.gd")
const Run := preload("res://game/run.gd")

var camera := Camera3D.new()
var lamps := Node3D.new()
var rival := Coupe.new()
var cabin: Cockpit
var concept: Concept
var lens := ShaderMaterial.new()
var _roll := 0.0
var _pitch := 0.0
var _shake := 0.0
var _look := 0.0
var _meter := 1.0
var _glass := FastNoiseLite.new()

func build(route) -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("080e17")
	var panorama := PanoramaSkyMaterial.new()
	panorama.panorama = preload("res://art/scans/narrow_moonlit_road_1k.hdr")
	panorama.energy_multiplier = 0.18
	env.sky = Sky.new()
	env.sky.sky_material = panorama
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("546483")
	env.ambient_light_energy = 0.13
	env.fog_enabled = true
	env.fog_light_color = Color("111a20")
	env.fog_light_energy = 0.33
	env.fog_density = 0.009
	env.fog_aerial_perspective = 0.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 4.0
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_intensity = 0.49
	env.glow_bloom = 0.012
	env.glow_hdr_threshold = 1.11
	world.environment = env
	add_child(world)
	var road := Road.new()
	add_child(road)
	road.build(route)
	var forest := Forest.new()
	add_child(forest)
	forest.build(route)
	var bank := Roadside.new()
	add_child(bank)
	bank.build(route)
	add_child(rival)
	for mesh in rival.find_children("*", "MeshInstance3D", true, false):
		mesh.layers = 2
	add_child(lamps)
	for side in [-1, 1]:
		_beam(lamps, Vector3(0.63*side,0.74,-1.35), side*0.114, 0.165, 32, 52, 7.6, Color("fff6d7"))
	_beam(lamps, Vector3(0,0.77,-1.2), 0, 0.084, 15, 72, 12.5, Color("feffed"))
	_beam(lamps, Vector3(0,0.91,-1.25), 0, 0.032, 33, 53, 3.1, Color("f8fbff"), 2)
	_beam(lamps, Vector3(0,0.76,-1.56), 0, 0.16, 63, 28, 1.2, Color("ffe8c5"))
	_beam(rival, Vector3(0,0.72,-2.12), 0, 0.052, 25, 49, 11, Color("aff5ff"))
	add_child(camera)
	camera.near = 0.12
	camera.far = 209
	camera.current = true
	lens.shader = Lens
	_glass.seed = 409
	_glass.frequency = 0.082
	_glass.fractal_octaves = 5
	var glass := _glass.get_image(512,512)
	glass.generate_mipmaps()
	lens.set_shader_parameter("glass", ImageTexture.create_from_image(glass))
	var plate := ColorRect.new()
	plate.material = lens
	if "--concept" in OS.get_cmdline_user_args():
		concept = Concept.new()
		lamps.add_child(concept)
		concept.position = Vector3(-0.29, 0.145, 0.08)
	else:
		cabin = Cockpit.new()
		add_overlay(cabin, 3)
	add_overlay(plate, 4)

func add_overlay(control: Control, z: int) -> void:
	var canvas := CanvasLayer.new()
	canvas.layer = z
	add_child(canvas)
	canvas.add_child(control)
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _beam(parent: Node3D, pos: Vector3, yaw: float, dip: float, angle: float, reach: float, power: float, color: Color, mask := 1) -> void:
	var beam := SpotLight3D.new()
	beam.position = pos
	beam.rotation = Vector3(-dip,-yaw,0)
	beam.light_color = color
	beam.light_energy = power
	beam.spot_range = reach
	beam.spot_angle = angle
	beam.spot_angle_attenuation = 1.35
	beam.spot_attenuation = 0.46
	beam.light_cull_mask = mask
	beam.light_specular = 0.016 if mask == 2 else 0.21
	beam.shadow_enabled = reach == 72
	if beam.shadow_enabled:
		beam.light_projector = LowBeam.make()
	beam.shadow_blur = 1.8
	parent.add_child(beam)

func bump(strength: float) -> void:
	_shake = maxf(_shake, strength)

func pose(run: Run, dt: float) -> void:
	var route = run.route
	var base: Transform3D = route.frame(run.s)
	base.origin += base.basis.x * run.x
	var f := 1.0 - exp(-dt * 6.0)
	var v := smoothstep(0.0, 44.0, run.speed)
	var corner := clampf(float(route.curve(run.s + 6)) * run.speed * run.speed / 17, -1.0, 1.0)
	_roll = lerpf(_roll, 0.022*corner + run.steer*v*0.03, f)
	_pitch = lerpf(_pitch, 0.009*run.throttle - 0.030*run.brake, f)
	var ahead := float(route.curve(run.s + run.speed * 0.52))
	var gaze := clampf(0.5 * ahead * run.speed * 0.60, -0.16,0.16)
	_look = lerpf(_look, run.heading*0.72 + run.slide*0.57 + gaze + 0.018*sin(run.elapsed*1.35), f)
	_shake = move_toward(_shake,0.0,dt * 1.9)
	var jolt := sin(run.s * 2.07) * 0.18 + sin(run.s * 0.56) * 0.54 + sin(run.s * 0.95) * 0.28
	var jounce := jolt * (0.22 + v * 0.72) + _shake * sin(run.elapsed * 42) * 3.5
	var nod := 0.017*sin(run.elapsed*1.75) + 0.012*sin(run.elapsed*2.87)
	camera.fov = 59.0 + v * 1.4
	camera.transform = base * Transform3D(Basis.from_euler(Vector3(
		-0.125 + _pitch + 0.009 * jounce + v * nod, -_look, _roll + jounce * 0.006)),
		Vector3(-0.29 - 0.075 * corner, 1.23 + 0.032*jounce, -0.29))
	lamps.transform = base * Transform3D(Basis.from_euler(Vector3(_pitch*0.46, -run.heading - run.slide, _roll)), Vector3.ZERO)
	var lead: Transform3D = route.frame(run.rival_s)
	lead.origin += lead.basis.x * run.rival_x
	rival.transform = lead * Transform3D(Basis.from_euler(Vector3(-run.rival_brake * 0.017, -run.rival_yaw, run.rival_yaw * 0.085)), Vector3.UP * 0.012)
	rival.feed(run.rival_v, run.rival_brake, run.rival_yaw * 2.0, dt)
	var flare := 0.0
	if run.gap > 2.5 and run.gap < 50.0:
		var tail := rival.to_global(Vector3(0,0.83,2.09))
		if not camera.is_position_behind(tail):
			var size := get_viewport().get_visible_rect().size
			var left := camera.unproject_position(rival.to_global(Vector3(-0.58,0.76,2.09))) / size
			var right := camera.unproject_position(rival.to_global(Vector3(0.58,0.76,2.09))) / size
			lens.set_shader_parameter("lights",Vector4(left.x,left.y,right.x,right.y))
			var visible_weight := 1.0 - smoothstep(0.42,0.59,absf(0.5*(left.x+right.x)-0.5))
			flare = (0.16 + 0.84 * run.rival_brake) * (1.0 - smoothstep(13,48,run.gap))*visible_weight
	# Limited gain: the road stays readable when brake lights fill the frame.
	_meter = lerpf(_meter, 1.035 - 0.097*flare + 0.045*absf(corner),1.0-exp(-dt*3.2))
	lens.set_shader_parameter("exposure", _meter)
	lens.set_shader_parameter("pan",corner*0.67 + run.steer*0.33)
	lens.set_shader_parameter("velocity",v)
	lens.set_shader_parameter("hit", _shake)
	lens.set_shader_parameter("flare", flare)
	if concept:
		concept.feed(run, flare)
	else:
		cabin.feed(run.speed * 3.6,run.rpm,run.gear,run.steer,flare,-corner*0.74 - run.steer*0.29 + v*0.23*sin(run.elapsed*1.35),jounce*0.47 + nod*v*17.0 + _pitch*11.0)
