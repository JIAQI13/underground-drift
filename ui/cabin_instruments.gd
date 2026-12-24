extends Node2D
## Printed faces are retained CanvasItem commands. Only the spindle transforms
## change while driving; the recessed number wheel redraws on shifts.

const ZERO := deg_to_rad(138.0)
const SWEEP := deg_to_rad(264.0)
const MAX_RPM := 9000.0
const MAX_KMH := 240.0
const TACH := Vector2(-86, 0)
const SPEED := Vector2(86, 0)
const IVORY := Color("e2c9cf")
const VERMILION := Color("d45a70")


class DashClock extends Node2D:
	var minute := -1
	var elapsed := 1.0

	func _process(delta: float) -> void:
		elapsed += delta
		if elapsed >= 1.0:
			elapsed = 0.0
			var now := Time.get_time_dict_from_system()
			var next := int(now.hour) * 60 + int(now.minute)
			if next != minute:
				minute = next
				queue_redraw()

	func _draw() -> void:
		var stamp := "%02d:%02d" % [floori(minute / 60.0), minute % 60]
		draw_rect(Rect2(-27, -11, 54, 23), Color("030711"))
		draw_string_outline(ThemeDB.fallback_font, Vector2(-26, 6), stamp, HORIZONTAL_ALIGNMENT_CENTER, 52, 16, 4, Color("295d9450"))
		draw_string(ThemeDB.fallback_font, Vector2(-26, 6), stamp, HORIZONTAL_ALIGNMENT_CENTER, 52, 16, Color("b4ddff"))
		for x in [-18, 1]:
			draw_rect(Rect2(x, 18, 16, 13), Color("122038"))
			draw_line(Vector2(x + 3, 21), Vector2(x + 12, 21), Color("304869"), 2)
		draw_line(Vector2(-8, 51), Vector2(19, 56), Color("0e1727"), 7, true)


class Needle extends Node2D:
	func _draw() -> void:
		var tip := Vector2(64, 0)
		draw_line(Vector2(-12, 3), tip + Vector2(0, 3), Color(0, 0, 0, 0.76), 4, true)
		draw_line(Vector2.ZERO, tip, Color(1, 0.14, 0.26, 0.09), 13, true)
		draw_line(Vector2.ZERO, tip, Color(1, 0.23, 0.29, 0.28), 7, true)
		draw_colored_polygon(PackedVector2Array([
			Vector2(-3, -3.4), Vector2(62, -1.5), tip, Vector2(62, 1.5), Vector2(-3, 3.4)
		]), Color("de6572"))
		draw_line(Vector2(0, -0.9), tip, Color("ffbab4"), 1.6, true)


class GearDrum extends Node2D:
	var value := 0

	func _draw() -> void:
		draw_rect(Rect2(-12, -10, 24, 21), Color("322d2b"))
		draw_rect(Rect2(-12, -10, 24, 20), Color("020204"))
		draw_rect(Rect2(-10, -7, 20, 15), Color("1f1914"))
		var digit := str(clampi(value, 1, 9)) if value > 0 else ("R" if value < 0 else "N")
		draw_string(ThemeDB.fallback_font, Vector2(-10, 5), digit, HORIZONTAL_ALIGNMENT_CENTER, 20, 13, Color("bc9669"))
		draw_rect(Rect2(-10, -7, 20, 3), Color(0, 0, 0, 0.31))


var _rev := Needle.new()
var _speed := Needle.new()
var _drum := GearDrum.new()


func _ready() -> void:
	var clock := DashClock.new()
	clock.position = Vector2(450, -124)
	clock.skew = 0.12
	add_child(clock)
	_drum.position = SPEED + Vector2(0, 31)
	add_child(_drum)
	_rev.position = TACH
	_speed.position = SPEED
	add_child(_rev)
	add_child(_speed)


func set_readings(kmh: float, rpm: float, gear: int) -> void:
	_rev.rotation = ZERO + SWEEP * rpm / MAX_RPM
	_speed.rotation = ZERO + SWEEP * kmh / MAX_KMH
	if gear != _drum.value:
		_drum.value = gear
		_drum.queue_redraw()


func _draw() -> void:
	_auxiliary(Vector2(-201, 46), false)
	_auxiliary(Vector2(201, 46), true)
	_dial(TACH, true)
	_dial(SPEED, false)
	draw_circle(Vector2(1, -67), 16, Color("071c842b"), true, -1, true)
	draw_circle(Vector2(1, -67), 9, Color("113be12a"), true, -1, true)


func _dial(c: Vector2, tach: bool) -> void:
	draw_circle(c, 78, Color("060307"), true, -1, true)
	draw_arc(c, 77, 3.71, 5.34, 42, Color("1c141a"), 2, true)
	draw_arc(c, 60, ZERO, ZERO + SWEEP, 64, Color("12080c"), 18, true)
	if tach:
		var limit := ZERO + SWEEP * 7200.0 / MAX_RPM
		draw_arc(c, 68, limit, ZERO + SWEEP, 32, Color("511317"), 6, true)
		draw_arc(c, 70, limit, ZERO + SWEEP, 32, Color("a32c24"), 1.6, true)
		draw_line(c + Vector2(-21, 54), c + Vector2(19, 54), Color("967e85"), 3, true)
	var divisions := roundi(MAX_RPM / 200.0) if tach else roundi(MAX_KMH / 5.0)
	var major_step := 5 if tach else 4
	for i in range(divisions + 1):
		var direction := Vector2.from_angle(ZERO + SWEEP * i / divisions)
		var major := i % major_step == 0
		var pigment := VERMILION if tach and i >= 36 else IVORY
		var outer := c + direction * 74.0
		var inner := c + direction * (66.0 if major else 70.0)
		if major:
			draw_line(outer, inner, Color(pigment, 0.11), 5.0, true)
			var label := str(roundi(i / 5.0) if tach else i * 5)
			var base := c + direction * 54.0 + Vector2(-14, 5)
			var pt := 17 if tach else 12
			draw_string_outline(ThemeDB.fallback_font, base, label, HORIZONTAL_ALIGNMENT_CENTER, 28, pt, 2, Color(pigment, 0.15))
			draw_string(ThemeDB.fallback_font, base, label, HORIZONTAL_ALIGNMENT_CENTER, 28, pt, pigment)
		draw_line(outer, inner, Color(pigment, 0.93 if major else 0.52), 2.7 if major else 1.5, true)
	draw_arc(c + Vector2(3, 4), 72, 3.54, 4.98, 48, Color(0.65, 0.75, 0.94, 0.035), 5, true)


func _auxiliary(c: Vector2, fuel: bool) -> void:
	draw_arc(c, 37, -2.74, -0.41, 36, Color("251a20"), 1.4, true)
	draw_arc(c, 30, -2.5, -0.64, 36, Color("bb9098"), 3.5, true)
	for i in range(9):
		var axis := Vector2.from_angle(-2.5 + 1.86 * i / 8.0)
		var ink := VERMILION if i == (0 if fuel else 8) else Color("998678")
		draw_line(c + axis * 31.0, c + axis * (24.0 if i % 4 == 0 else 27.0), ink, 1.3, true)
	var end := c + Vector2.from_angle(-1.28 if fuel else -1.72) * 26.0
	draw_line(c, end, Color("622225"), 4.0, true)
	draw_line(c, end, Color("da6650"), 1.2, true)
	draw_circle(c, 4, Color("212125"), true, -1, true)
