extends Control
## Full-rect child of the caller's CanvasLayer. All dimensions below are in
## 1600 x 900 design pixels, with the steering column fixed to the lower edge.

const Instruments := preload("res://ui/cabin_instruments.gd")
const DASH := preload("res://ui/cabin_dash.gdshader")
const WHEEL := preload("res://ui/cabin_wheel.gdshader")
const TRIM := preload("res://ui/cabin_trim.gdshader")
const LOCK := deg_to_rad(112.0)
const BLEED := 192.0
const HEAD_TRAVEL := Vector2(116, 17)
const WHEEL_AREA := Rect2(380, 552, 678, 416)

var _body := Node2D.new()
var _gauges := Instruments.new()
var _dash: ColorRect
var _pillar: ColorRect
var _mirror: ColorRect
var _wheel: ColorRect
var _origin := Vector2.ZERO
var _scale := 1.0
var _motion := Vector2.ZERO
var _target_motion := Vector2.ZERO
var _readings := Vector2.ZERO
var _target_readings := Vector2.ZERO
var _steering := 0.0
var _target_steering := 0.0
var _red := 0.0
var _target_red := 0.0
var _gear := 0
var _fed := false


func feed(kmh: float, rpm: float, gear: int, steer: float, brake_glow: float, sway: float, bounce: float) -> void:
	_target_readings = Vector2(
		minf(absf(kmh), Instruments.MAX_KMH), clampf(rpm, 0.0, Instruments.MAX_RPM)
	)
	_gear = gear
	_target_steering = clampf(steer, -1.0, 1.0) * LOCK
	_target_red = clampf(brake_glow, 0.0, 1.0)
	_target_motion = Vector2(clampf(sway, -1.0, 1.0), clampf(bounce, -1.0, 1.0))
	if not _fed:
		_fed = true
		_readings = _target_readings
		_steering = _target_steering
		_red = _target_red
		_motion = _target_motion
		if is_node_ready():
			_apply_pose()
			set_process(true)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_body)
	_dash = _panel(DASH)
	_pillar = _panel(TRIM)
	_body.add_child(_gauges)
	_gauges.position = Vector2(719, 694)
	_gauges.scale = Vector2(0.68, 0.56)
	_wheel = _panel(WHEEL)
	_place(_wheel, WHEEL_AREA)
	_mirror = _panel(TRIM)
	_mirror.material.set_shader_parameter(&"mirror", true)
	resized.connect(_layout)
	_layout()
	_apply_pose()
	set_process(_fed)


func _panel(shader: Shader) -> ColorRect:
	var panel := ColorRect.new()
	var mat := ShaderMaterial.new()
	mat.shader = shader
	panel.material = mat
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(panel)
	return panel


func _place(panel: ColorRect, area: Rect2) -> void:
	panel.position = area.position
	panel.size = area.size
	panel.material.set_shader_parameter(&"region", Vector4(area.position.x, area.position.y, area.size.x, area.size.y))


func _layout() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	_scale = minf(size.y / 900.0, size.x / 1400.0)
	var extent := size / _scale
	_origin = Vector2(size.x * 0.5, size.y) - Vector2(800, 900) * _scale
	_body.scale = Vector2.ONE * _scale
	var inset := 800.0 - extent.x * 0.5
	_place(_dash, Rect2(inset - BLEED, 480, extent.x + 2.0 * BLEED, 488))
	# Edge pieces keep their own local coordinates when canvas_items expands.
	_place(_pillar, Rect2(-BLEED, 160, BLEED + 438, 808))
	_pillar.position.x += inset
	_place(_mirror, Rect2(-250, 142, 250 + BLEED, 356))
	_mirror.position += Vector2(1600.0 - inset, 900.0 - extent.y)
	_body.position = _origin + _motion * HEAD_TRAVEL * _scale


func _process(delta: float) -> void:
	_readings.x = lerpf(_readings.x, _target_readings.x, 1.0 - exp(-10.0 * delta))
	_readings.y = lerpf(_readings.y, _target_readings.y, 1.0 - exp(-17.0 * delta))
	_steering = lerpf(_steering, _target_steering, 1.0 - exp(-23.0 * delta))
	_motion.x = lerpf(_motion.x, _target_motion.x, 1.0 - exp(-11.0 * delta))
	_motion.y = lerpf(_motion.y, _target_motion.y, 1.0 - exp(-29.0 * delta))
	var response := 34.0 if _red < _target_red else 13.0
	_red = lerpf(_red, _target_red, 1.0 - exp(-response * delta))
	_apply_pose()


func _apply_pose() -> void:
	_body.position = _origin + _motion * HEAD_TRAVEL * _scale
	_wheel.position = WHEEL_AREA.position + _motion * Vector2(12, 3)
	_wheel.material.set_shader_parameter(&"turn", _steering)
	_wheel.material.set_shader_parameter(&"sway", _motion.x)
	_dash.material.set_shader_parameter(&"sway", _motion.x)
	_dash.material.set_shader_parameter(&"brake", _red)
	_wheel.material.set_shader_parameter(&"brake", _red)
	_pillar.material.set_shader_parameter(&"brake", _red)
	_mirror.material.set_shader_parameter(&"brake", _red)
	_gauges.set_readings(_readings.x, _readings.y, _gear)
