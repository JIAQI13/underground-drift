shader_type canvas_item;
render_mode unshaded;
#include "res://ui/cabin_common.gdshaderinc"
uniform float sway = 0.0;

vec3 lacquer(vec2 p, float h, float depth) {
	float x = p.x - 747.0;
	float n = grain(p) * 0.8 + grain(p * vec2(0.23, 0.83));
	float beam = x + 64.0 * sway + h * 0.56;
	float seam = x + 155.0 + 3.4 * h;
	float fold = depth + 4.0 + 0.018 * x + n * 0.32;
	vec3 col = vec3(4.0, 3.0, 3.0);
	col += vec3(85.0, 77.0, 59.0) * soft(beam / 212.0) * soft(h / 22.0);
	col += vec3(49.0, 48.0, 43.0) * spot(vec2(beam + 68.0, h - 13.0), vec2(84.0, 5.0));
	col *= 0.34 + 0.66 * smoothstep(-24.0, 22.0, seam);
	col += COOL * 24.0 * soft(seam / 9.0) * soft(h / 13.0);
	col += vec3(113.0, 92.0, 62.0) * soft(fold / 1.24) * soft((beam + 39.0) / 106.0);
	col += COOL * 26.0 * soft((h - 2.1) / 1.2) * soft(x / 270.0);
	float y = h - 12.0 + 0.023 * x + n;
	col += brake * vec3(175.0, 21.0, 31.0) * spot(vec2(beam, y), vec2(104.0, 22.0));
	col += brake * vec3(145.0, 91.0, 86.0) * spot(vec2(beam - 6.0, y), vec2(31.0, 5.4));
	col += vec3(142.0, 130.0, 115.0) * spot(vec2(beam + 8.0, y), vec2(3.5, 2.4));
	return col * (0.97 + 0.05 * n) * smoothstep(-1.0, 3.0, -depth);
}

void fragment() {
	vec2 p = region.xy + UV * region.zw;
	float x = p.x - 804.0;
	float shoulder = max(-x - 193.0, 0.0);
	float h = p.y - 511.0 - 0.000088 * sq(x) - 0.00102 * sq(shoulder);
	float depth = p.y - 535.0 - min(86.0, 0.00016 * sq(x - 80.0));
	float alpha = cover(min(-h, -depth));
	vec3 col = vec3(0.0);
	if (depth < 0.0 && h > -1.0) {
		col = lacquer(p, h, depth);
	} else if (depth >= 0.0 && depth < 100.0) {
		float rim = depth - 3.0 + 1.5 * soft((x - 66.0) / 29.0);
		col = vec3(12.0, 10.0, 10.0) * soft(rim / 4.0) * soft((x + 72.0) / 210.0);
		col += COOL * 59.0 * soft(rim / 0.9) * soft((x - 63.0) / 18.0);
		col += brake * TAIL * 58.0 * spot(vec2(x + 94.0 + sway * 54.0, depth), vec2(133.0, 12.0));
	}
	if (p.y < 566.0 && p.y > 497.0) {
		// Raised intake lip and the blade parked against the back of the hood.
		vec2 q = vec2(x + 52.0, p.y - 510.0 + 0.045 * (x + 52.0));
		float intake = max(abs(q.y) - 3.9, abs(q.x - 0.48 * q.y) - 51.0 - 1.84 * q.y);
		float blade = max(abs(p.y - 516.0 - 0.082 * (x - 131.0)) - 2.4, abs(x - 262.0) - 131.0);
		float mask = cover(min(intake, blade));
		float trim = 27.0 * soft((q.y - 2.7) / 0.79) + 11.0 * soft((q.y + 2.6) / 0.83);
		col = mix(col, vec3(3.0) + vec3(1.0, 0.85, 0.68) * trim, mask);
		alpha = max(alpha, mask);
	}
	COLOR = vec4(col / 255.0, alpha);
}
