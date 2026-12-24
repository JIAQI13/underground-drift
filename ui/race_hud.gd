extends Control

const Run := preload("res://game/run.gd")
const WHITE := Color(0.96, 0.96, 0.93, 0.90)
const DIM := Color(0.90, 0.91, 0.90, 0.72)
const STAMP := Color(0.97, 0.97, 0.95, 0.69)
const SHADOW := Color(0.0, 0.0, 0.0, 0.58)

enum Mode { TIMER, DETAIL, HIDDEN }

var mode := Mode.TIMER
var clock := ""
var heading := ""
var lines: PackedStringArray = []
var _second := -1
var _din := SystemFont.new()
var _text := SystemFont.new()


func _ready() -> void:
	_din.font_names = PackedStringArray(["DIN Alternate", "DIN 1451", "Menlo"])
	_din.font_weight = 700
	_text.font_names = PackedStringArray(["PingFang SC", "Noto Sans CJK SC", "Heiti SC"])
	_text.font_weight = 500
	resized.connect(queue_redraw)


func cycle() -> void:
	mode = (mode + 1) % Mode.size() as Mode
	_second = -1


static func timestamp(seconds: int) -> String:
	return "%d:%02d" % [floori(seconds / 60.0), seconds % 60]


func _card(title: String, rows: PackedStringArray, stamp := "") -> void:
	visible = true
	_second = -1
	heading = title
	lines = rows
	clock = stamp
	queue_redraw()


func _options(muted: bool) -> String:
	var labels := ["计时", "详情", "隐藏"]
	return "H  显示：%s      M  %s" % [labels[mode], "恢复声音" if muted else "静音"]


func show_title(metres: float, muted: bool) -> void:
	_card("UNDERGROUND DRIFT", [
		"夜岭追走   /   %.3f km" % (metres / 1000.0),
		"Enter / W / ↑  起步      V  演示",
		"WASD / 方向键  驾驶      空格  手刹",
		"P / Esc  暂停      R  重来      " + _options(muted),
	])


func show_countdown(number: int) -> void:
	_card("", [], str(number))


func show_pause(demo: bool, muted: bool) -> void:
	_card("PAUSED", [
		"P / Esc  继续      R  重来      V  " + ("退出演示" if demo else "演示"),
		_options(muted),
	])


func show_drive(sim: Run, demo: bool, muted: bool) -> void:
	if mode == Mode.HIDDEN:
		visible = false
		return
	# Repeated 1/120 steps can land just below an exact second.
	var second := floori(sim.elapsed + 0.000001)
	if second == _second and mode == Mode.TIMER:
		return
	visible = true
	_second = second
	clock = timestamp(second)
	heading = ""
	lines.clear()
	if mode == Mode.DETAIL:
		var gap := "落后" if sim.gap >= 0.0 else "领先"
		lines = [
			"%d km/h      %d 挡      %d rpm      %.2f / %.3f km" % [
				roundi(sim.speed * 3.6), sim.gear, roundi(sim.rpm), sim.s / 1000.0, sim.route.length_m / 1000.0],
			"%s %.1f m      漂移 %d      贴近 %.1f s      碰撞 %d" % [
				gap, absf(sim.gap), int(sim.drift_points), sim.close_time, sim.hits],
		]
		if demo or muted:
			lines.append(("演示   " if demo else "") + ("静音" if muted else ""))
	queue_redraw()


func show_finish(sim: Run, demo: bool) -> void:
	var result := "演示结束" if demo else ("率先过线" if sim.won else "对手先到")
	var millis := roundi(sim.elapsed * 1000.0)
	_card("FINISH", [
		"%s      %s.%03d      %.3f km" % [
			result, timestamp(floori(millis / 1000.0)), millis % 1000, sim.route.length_m / 1000.0],
		"漂移 %d      贴近 %.1f s      碰撞 %d" % [int(sim.drift_points), sim.close_time, sim.hits],
		"Enter  驾驶      R  重播      V  返回" if demo else "Enter / R  再跑一次      V  演示",
	])


func _draw() -> void:
	if not clock.is_empty():
		var base := Vector2(0, size.y - 18)
		var width := size.x - 20.0
		draw_string_outline(_din, base, clock, HORIZONTAL_ALIGNMENT_RIGHT, width, 72, 5, Color(1, 1, 1, 0.045))
		draw_string(_din, base, clock, HORIZONTAL_ALIGNMENT_RIGHT, width, 72, STAMP)
	var pos := Vector2(48, 66)
	if not heading.is_empty():
		draw_string_outline(_din, pos, heading, HORIZONTAL_ALIGNMENT_LEFT, -1, 36, 3, SHADOW)
		draw_string(_din, pos, heading, HORIZONTAL_ALIGNMENT_LEFT, -1, 36, WHITE)
		pos.y += 35
	for i in lines.size():
		var color := WHITE if i == 0 or (i == 1 and heading == "UNDERGROUND DRIFT") else DIM
		draw_string_outline(_text, pos, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, 2, SHADOW)
		draw_string(_text, pos, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, color)
		pos.y += 30
