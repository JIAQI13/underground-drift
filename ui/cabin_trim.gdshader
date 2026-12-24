shader_type canvas_item;
render_mode unshaded;
#include "res://ui/cabin_common.gdshaderinc"

uniform bool mirror = false;

vec4 pillar(vec2 p) {
	float along = p.x / 388.0;
	float edge = p.y - (310.0 + 249.0 * along + 24.0 * sq(along));
	float width = 141.0 - 77.0 * along;
	float sill = p.y - 566.0 - 0.17 * p.x;
	float opacity = max(cover(max(-edge, edge - width)), cover(-sill));
	opacity *= 1.0 - smoothstep(382.0, 433.0, p.x);
	vec3 col = vec3(0.0);
	if (opacity > 0.0) {
		float t = (edge - 7.0) / width;
		float lobe = smoothstep(-0.055, 0.047, t) * soft((t - 0.19) / 0.235);
		float pool = soft((along - 0.61) / 0.69);
		col = vec3(20.0, 14.0, 10.0) * pool * lobe;
		col += vec3(176.0, 24.0, 33.0) * brake * (0.75 + 0.25 * pool) * lobe;
		col *= (1.0 + 0.034 * grain(p)) * (1.0 - smoothstep(0.95, 1.05, along));
		col *= 1.0 - smoothstep(-4.0, 0.0, sill);
		col += (COOL * 14.0 + brake * TAIL * 148.0) * spot(vec2(p.x - 122.0, sill - 29.0), vec2(14.0, 4.3));
		col += COOL * 5.0 * soft((sill - 7.0) / 1.6) * soft(p.x / 124.0);
	}
	return vec4(col / 255.0, opacity);
}

vec4 rear_view(vec2 p) {
	vec2 q = p - vec2(165.0, 342.0);
	q.y -= 0.105 * q.x;
	q.x += 0.38 * q.y;
	float shell = bevel_box(q, vec2(335.0, 106.0), 61.0);
	float glass = bevel_box(q - vec2(6.0, -1.0), vec2(315.0, 92.0), 49.0);
	float side = soft((q.x + 309.0) / 72.0);
	vec3 col = vec3(0.0);
	if (shell < 1.0) {
		float edge = soft((glass + 1.0) / 2.3) * side * soft((q.y + 30.0) / 60.0);
		vec3 tint = vec3(0.0, 1.0, 2.0) + vec3(5.0, 11.0, 22.0) * soft((q.y + 62.0) / 47.0);
		tint += vec3(11.0, 16.0, 22.0) * soft((glass + 10.0) / 7.0) * side;
		col = tint * cover(glass) + COOL * 106.0 * edge;
		col += TAIL * brake * 145.0 * spot(q + vec2(327.0, -32.0), vec2(9.0, 21.0));
	}
	return vec4(col / 255.0, cover(shell));
}

void fragment() {
	vec2 p = region.xy + UV * region.zw;
	if (mirror) {
		COLOR = rear_view(p);
	} else {
		COLOR = pillar(p);
	}
}
