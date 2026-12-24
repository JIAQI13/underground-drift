extends RefCounted

# Artistic right-hand-traffic beam, not measured candela or a certified lamp.
# The projection covers +/-15 degrees around an axis pitched down 0.084 rad.
static func make() -> Texture2D:
	var image := Image.create(256, 256, false, Image.FORMAT_RGB8)
	for y in 256:
		var down := (float(y) + 0.5) / 256.0
		for x in 256:
			var side := (float(x) + 0.5) / 256.0 - 0.5
			var cutoff := 0.363 - 0.054 * smoothstep(-0.02, 0.16, side)
			var shield := smoothstep(cutoff - 0.023, cutoff + 0.02, down)
			var hot := Vector2((side - 0.03) * 3.6, (down - 0.414) * 7.2)
			var value := (0.07 + 0.93 * shield) * (0.55 + 0.45 * exp(-hot.length_squared()))
			image.set_pixel(x, y, Color(value, value, value).linear_to_srgb())
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
