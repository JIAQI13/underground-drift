extends RefCounted

# The bottom centre of every tile is the attachment point on the parent stem.
enum { OAK, LAUREL, COPPICE, WILLOW, SEDGE, SEED, FERN, SNAG }
const SIZE := 256
const GRID := Vector2(4, 2)

var _rng := RandomNumberGenerator.new()
var _ink: Image
var _offset: Vector2i


func foliage() -> StandardMaterial3D:
	_rng.seed = 823047
	_ink = Image.create_empty(SIZE * 4, SIZE * 2, false, Image.FORMAT_RGBA8)
	for tile in 8:
		_offset = Vector2i(tile % 4, tile >> 2) * SIZE
		match tile:
			SEDGE, SEED:
				_grasses(tile == SEED)
			FERN:
				_fern()
			_:
				_spray(tile)
	_ink.fix_alpha_edges()
	_ink.generate_mipmaps()
	var mat := _matte()
	mat.albedo_texture = ImageTexture.create_from_image(_ink)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.32
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	_ink = null
	return mat


func bark() -> StandardMaterial3D:
	# Stretch one octave group along the grain. The other breaks up the ridges
	# with pits, bark scales and occasional silvery lichen.
	var noise := FastNoiseLite.new()
	noise.seed = 2071
	noise.frequency = 0.085
	noise.fractal_octaves = 4
	var grain := noise.get_seamless_image(192, 72)
	grain.resize(192, 384, Image.INTERPOLATE_CUBIC)
	noise.seed = 195
	noise.frequency = 0.14
	var flecks := noise.get_seamless_image(192, 384)
	var skin := Image.create_empty(192, 384, false, Image.FORMAT_RGB8)
	for y in 384:
		for x in 192:
			var g := grain.get_pixel(x, y).r
			var f := flecks.get_pixel(x, y).r
			var ridge := smoothstep(0.26, 0.61, g + (f - 0.5) * 0.35)
			var c := Color(0.16, 0.125, 0.10).lerp(Color(0.54, 0.47, 0.39), ridge * 0.72 + f * 0.28)
			skin.set_pixel(x, y, c.lerp(Color(0.59, 0.59, 0.49), smoothstep(0.69, 0.86, f)))
			grain.set_pixel(x, y, Color.WHITE * (ridge * 0.47 + f * 0.53))
	grain.bump_map_to_normal_map(1.25)
	grain.generate_mipmaps()
	skin.generate_mipmaps()
	var mat := _matte()
	mat.albedo_texture = ImageTexture.create_from_image(skin)
	mat.normal_enabled = true
	mat.normal_texture = ImageTexture.create_from_image(grain)
	return mat


func _matte() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.96
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return mat


func _spray(tile: int) -> void:
	var bare := tile == SNAG
	var shoots := [10, 9, 7, 11, 0, 0, 0, 5][tile] as int
	var greens := [Color("687347"), Color("4f6946"), Color("778448"), Color("667644")]
	var origin := Vector2(128, 252)
	var wood := Color("66523b")
	for i in shoots:
		var a := (float(i) / (shoots - 1) - 0.5) * 2.32 + _r(-0.12, 0.12)
		var crown := Vector2(127 + 95 * sin(a), 181 - 149 * cos(a)) + _jitter(12)
		var joint := origin.lerp(crown, _r(0.27, 0.49)) + _jitter(13)
		_stroke(origin, joint, 2.1, wood)
		_stroke(joint, crown, 1.35, wood)
		var shade := _r(0.59, 1.02)
		for j in 10:
			var t := 0.1 + 0.095 * j
			var p := joint.lerp(crown, t)
			var side := -1.0 if j % 2 else 1.0
			var axis := (crown - joint).normalized().rotated(side * _r(0.58, 1.28))
			var q := p + axis * _r(21, 46) * (1.25 - 0.56 * t)
			_stroke(p, q, 0.86, wood)
			if bare:
				_stroke(p.lerp(q, 0.65), q + _jitter(19), 0.55, wood)
				continue
			for k in 7:
				var stem := p.lerp(q, k / 7.0)
				var leaf_dir := axis.rotated((-1 if k % 2 else 1) * _r(0.38, 1.3))
				if tile == WILLOW:
					leaf_dir = (leaf_dir + Vector2.DOWN * 1.35).normalized()
				var length := _r(13, 26) if tile != COPPICE else _r(20, 34)
				var width := length * (_r(0.18, 0.32) if tile != WILLOW else _r(0.09, 0.16))
				var color: Color = greens[tile] * (shade * _r(0.66, 1.29) * (0.7 + t * 0.36))
				color.r *= _r(0.85, 1.2)
				_stroke(stem, stem + leaf_dir * length, width, color, true)


func _grasses(seeded: bool) -> void:
	for i in (43 if seeded else 66):
		var foot := Vector2(_r(49, 207), 252)
		var sway := _r(-85, 85)
		var tip := Vector2(clampf(foot.x + sway, 6, 250), _r(39, 176) + absf(sway) * 0.55)
		var shade := _r(0.53, 1.08)
		var color := Color("82914d").lerp(Color("ab8d55"), _r(0, 0.83 if seeded else 0.31)) * shade
		var width := _r(1.1, 3.35)
		var last := foot
		for step in range(1, 6):
			var t := step * 0.2
			var p := foot.lerp(tip, t * t)
			p.y = lerpf(foot.y, tip.y, t * (2.0 - t))
			_stroke(last, p, width * (1.2 - t), color * (0.52 + t * 0.51))
			last = p
	if seeded:
		for i in 8:
			var head := Vector2(_r(26, 230), _r(26, 98))
			var foot := Vector2(_r(78, 178), 251)
			_stroke(foot, head, 1.0, Color("9a8b5b"))
			for j in 9:
				var p := head.lerp(foot, j * 0.014)
				_stroke(p, p + Vector2(_r(-8, 8), -_r(6, 14)), 1.75, Color("c3ac78") * _r(0.68, 1.0), true)


func _fern() -> void:
	var last := Vector2(128, 252)
	for i in 26:
		var t := (i + 1) / 26.0
		var p := Vector2(128 + 9 * sin(t * 4.1), 252 - 229 * t)
		_stroke(last, p, 2.7 - 1.7 * t, Color("94a05b"))
		last = p
		if i < 3:
			continue
		for sign_x in [-1, 1]:
			var length := (20 + 88 * sin(pow(t, 0.61) * PI)) * _r(0.85, 1.02)
			var end := p + Vector2(sign_x * length, -length * t * 0.56)
			_stroke(p, end, 5.6 - t * 2.2, Color("75904a") * _r(0.68, 1.06), true)


# Scan along the dominant axis, painting the two leaf halves with different
# values. A transparent gutter keeps neighbouring sprays out of the close mips.
func _stroke(a: Vector2, b: Vector2, width: float, color: Color, leaf := false) -> void:
	var d := b - a
	var vertical := absf(d.y) > absf(d.x)
	var count := maxi(1, ceili(maxf(absf(d.x), absf(d.y))))
	var step := d / count
	var across := Vector2i.RIGHT if vertical else Vector2i.DOWN
	var bounds := Rect2i(4, 4, SIZE - 8, SIZE - 8)
	color.a = 1.0
	var shadow := Color(color.r * 0.71, color.g * 0.77, color.b * 0.71)
	for i in count + 1:
		var t := float(i) / count
		var w := width * (sin(PI * t) * (1.25 - 0.52 * t) if leaf else 1.0 - t * 0.37)
		var r := floori(w)
		var p := Vector2i((a + step * i).round())
		if not bounds.has_point(p):
			continue
		if r < 1:
			_ink.set_pixelv(p + _offset, color)
			continue
		var lit := Rect2i(p - across * r, Vector2i.ONE + across * r).intersection(bounds)
		lit.position += _offset
		_ink.fill_rect(lit, color)
		var dark := Rect2i(p, Vector2i.ONE + across * r).intersection(bounds)
		dark.position += _offset
		_ink.fill_rect(dark, shadow)


func _jitter(amount: float) -> Vector2:
	return Vector2(_r(-amount, amount), _r(-amount, amount))


func _r(lo: float, hi: float) -> float:
	return _rng.randf_range(lo, hi)
