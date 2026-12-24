shader_type canvas_item;
render_mode unshaded;
#include "res://ui/cabin_common.gdshaderinc"

uniform float turn = 0.0;
uniform float sway = 0.0;

// Cross-section of the rim. Lighting is in cabin space, grain and stitching
// in wheel space, so the leather rolls through the reflection.
vec3 leather(vec2 p, vec2 local, float radius, float section) {
	float arc = atan(local.x, -local.y) * 330.0;
	vec2 uv = vec2(arc, section);
	float n = grain(uv) + 0.72 * grain(uv * vec2(0.5, 0.7));
	float profile = section / 28.0;
	float side = smoothstep(209.0, 213.0, abs(arc));
	float crown = -p.y / radius;
	float shine = soft((profile - 0.46 + 0.00071 * p.x) / 0.34);
	float glint = soft((profile - 0.77 + 0.00023 * p.x) / 0.071);
	float fade = 0.19 + 0.81 * sq(crown);
	float top = soft((p.x + 83.0) / 152.0);
	float sheen = (7.0 + 17.0 * shine + 9.0 * glint) * fade;
	sheen += (6.0 * shine + 3.0) * top;
	sheen += 8.0 * soft((profile + 0.83) / 0.12);
	sheen *= 1.0 + n * 0.24;
	vec3 col = vec3(5.0, 5.0, 6.0) + COOL * sheen;
	col += vec3(13.0, 10.5, 8.0) * top * shine;
	col += COOL * soft((p.x - 175.0) / 72.0) * (6.0 + 15.0 * glint);

	col *= 0.035 + 0.33 * soft((p.x - 4.0) / 129.0);
	vec2 holes = mod(uv + vec2(0.0, 3.0 * mod(floor(arc / 6.0), 2.0)), 6.0) - 3.0;
	col *= 1.0 - 0.29 * side * cover(length(holes) - 1.05);
	col *= 1.0 - 0.31 * soft((abs(arc) - 211.0) / 1.55);
	float lamp = p.x - 7.0 + 53.0 * sway;
	float pool = soft(lamp / 48.0) * soft((profile - 0.35) / 0.91);
	col += brake * (vec3(222.0, 27.0, 41.0) * pool
		+ vec3(63.0, 10.0, 8.0) * soft(lamp / 112.0)
		+ vec3(87.0, 72.0, 61.0) * soft(lamp / 27.0) * shine) * (1.0 + n * 0.038);
	col += vec3(42.0, 37.0, 35.0) * soft((section + 26.0) / 1.2) * soft((p.x - 118.0) / 89.0);
	return col;
}

vec4 centre(vec2 p) {
	float x = abs(p.x);
	vec2 spoke = vec2(x - 205.0, p.y + 0.21 * x + 16.0);
	float bridge = bevel_box(spoke, vec2(119.0, 21.0 + 0.00042 * sq(spoke.x)), 19.0);
	float lower = bevel_box(p - vec2(0.0, 204.0), vec2(38.0, 130.0), 17.0);
	float metal = min(bridge, lower);
	float slot = bevel_box(spoke, vec2(76.0, 14.0), 14.0);
	metal = max(metal, -slot);
	float hub = length(p * vec2(0.91, 1.0)) - 116.0;
	float silhouette = min(metal, hub);
	vec3 col = vec3(0.0);
	if (silhouette < 1.0) {
		float n = grain(p);
		float brushed = grain(p * vec2(0.043, 1.3));
		col = vec3(14.0, 15.0, 17.0) + 3.0 * brushed;
		col += COOL * (13.0 * soft((x - 221.0) / 65.0) + 36.0 * soft((metal + 2.5) / 1.8));
		col *= 1.0 - 0.8 * soft(hub / 14.0);
		col *= 1.0 - 0.61 * smoothstep(261.0, 306.0, length(p));
		vec3 pad = vec3(9.0, 10.0, 12.0) + n * 3.0;
		pad += COOL * (9.0 * soft((hub + 10.0) / 11.0) + 7.0 * soft((hub + 2.0) / 1.5));
		float bezel = length(p) - 76.0;
		pad *= 1.0 - 0.62 * soft(bezel / 3.0);
		pad += COOL * 18.0 * soft((bezel + 4.0) / 2.0);
		vec2 bolt = vec2(x, abs(p.y)) - vec2(50.0, 86.6);
		float screw = length(bolt) - 5.9;
		pad *= 1.0 - 0.83 * cover(screw);
		pad += COOL * 34.0 * soft(screw / 1.35);
		col = mix(col, pad, cover(hub));
	}
	return vec4(col * 0.073, cover(silhouette));
}

void fragment() {
	vec2 p = (region.xy + UV * region.zw - vec2(719.0, 895.0)) / 0.90;
	float r = length(p);
	float c = cos(turn);
	float s = sin(turn);
	vec2 local = vec2(c * p.x + s * p.y, c * p.y - s * p.x);
	float section = r - 330.0;
	float inner = 28.0 + 11.0 * soft((local.y + 112.0) / 39.0);
	float rim = max(section - 28.0, -section - inner);
	vec4 out_col = vec4(0.0);
	if (r < 306.0) {
		out_col = centre(local);
		// Reflected switch illumination on the two spoke ends.
		vec2 key = vec2(abs(local.x) - 235.0, local.y + 65.0);
		vec3 lamp = local.x > 0.0 ? vec3(55.0, 153.0, 244.0) : vec3(201.0, 14.0, 58.0);
		out_col.rgb += lamp * (spot(vec2(abs(key.x) - 9.0, key.y + 18.0), vec2(5.0, 2.8))
			+ 0.19 * spot(key + vec2(0.0, 18.0), vec2(19.0, 6.0)));
	}
	if (rim < 1.0) {
		out_col.rgb = mix(out_col.rgb, leather(p, local, r, section), cover(rim));
		out_col.a = max(out_col.a, cover(rim));
	}
	COLOR = vec4(out_col.rgb / 255.0, out_col.a);
}
