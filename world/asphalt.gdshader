shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D grit : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D asphalt_04_diff : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D asphalt_04_nor_gl : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D asphalt_04_arm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D forest_floor_diff : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D forest_floor_nor_gl : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D forest_floor_arm : repeat_enable, filter_linear_mipmap_anisotropic;

float noise(vec2 p) {
	return texture(grit, p).r;
}

float cut(float x, float a, float w) {
	float edge = max(fwidth(x) * 0.55, 0.002);
	return 1.0 - smoothstep(w - edge, w + edge, abs(x - a));
}

void fragment() {
	float x = abs(UV.x);
	float m = UV.y;
	float small = noise(UV * vec2(0.70,0.64));
	float fleck = noise(UV * vec2(0.089,0.094));
	float cloud = noise(UV * 0.013);
	float weather = noise(UV * vec2(0.035, 0.004));
	vec2 road_uv = UV / 4.04;
	vec2 leaf_uv = UV / vec2(2.14,2.14);
	vec3 road_grain = texture(asphalt_04_diff,road_uv).rgb;
	vec3 leaf_grain = texture(forest_floor_diff,leaf_uv).rgb;
	float shoulder_x = x + 0.18*(fleck-0.5) + 0.12*(small-0.5) + 0.42*(cloud-0.5);
	float shoulder = smoothstep(3.69,3.82,shoulder_x + 0.12*leaf_grain.r);
	float slope = smoothstep(4.15,4.67,x+cloud*0.2);
	float track = abs(abs(x - 1.92) - 0.74);
	float tires = 1.0 - smoothstep(0.05,0.36,track+0.04*sin(m*0.18));
	vec3 asphalt = road_grain * vec3(0.326,0.383,0.397) * (0.77+cloud*0.43) * (1.0-0.13*tires);
	float tar = 0.032*(fleck-0.5) + 0.017*(small-0.5) + 0.28*(cloud-0.5);
	float seam = cut(x+tar, 2.91 + 0.25*sin(m*0.28),0.022) * smoothstep(0.36,0.70,weather);
	float repaired = smoothstep(0.57,0.605,weather + 0.033*fleck);
	float cross_joint = cut(fract((m+tar+0.48*UV.x+0.12*sin(3.3*x))/17.0),0.5,0.0016);
	asphalt *= 1.0 - max(seam,cross_joint*cloud)*0.66 - 0.24*repaired;
	asphalt *= 1.0-0.62*cut(shoulder_x,3.66,0.055);
	float edge_line = cut(x + tar*0.13,3.51,0.034) * smoothstep(0.24,0.86,sin(0.018*m));
	float yellow = cut(x + 0.008*(fleck-0.5) + 0.012*(cloud-0.5), 0.123, 0.055);
	float paint = clamp(0.08 + 0.52*fleck + 0.33*small + road_grain.g - 0.34*repaired,0.08,0.94);
	asphalt = mix(asphalt,vec3(0.43,0.42,0.36),edge_line*paint*0.50);
	asphalt = mix(asphalt,vec3(0.68,0.385,0.046),yellow*paint);
	vec3 soil = leaf_grain * vec3(0.56,0.66,0.83) * (0.7+0.55*cloud);
	soil *= mix(vec3(1.0),vec3(0.29,0.62,0.24),slope*smoothstep(0.24,0.68,cloud));
	ALBEDO = mix(asphalt,soil,shoulder);
	vec3 arm = mix(texture(asphalt_04_arm,road_uv).rgb,texture(forest_floor_arm,leaf_uv).rgb,shoulder);
	NORMAL_MAP = mix(texture(asphalt_04_nor_gl,road_uv).rgb,texture(forest_floor_nor_gl,leaf_uv).rgb,shoulder);
	NORMAL_MAP_DEPTH = mix(0.48,0.83,shoulder);
	AO = arm.r;
	AO_LIGHT_AFFECT = 0.70;
	ROUGHNESS = clamp(arm.g - (tires*0.07+repaired*0.13)*(1.0-shoulder),0.43,1.0);
	METALLIC = arm.b;
}

void light() {
	float incidence = max(0.0, dot(NORMAL, LIGHT));
	float wrap = mix(0.32,0.15,smoothstep(3.8,4.8,abs(UV.x)));
	float gain = (incidence + wrap) / (1.0 + wrap);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * gain * mix(2.63,1.1,smoothstep(3.5,4.28,abs(UV.x))) / PI;
	float retro = pow(max(0.0,dot(VIEW,LIGHT)),60.0);
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * retro * (1.0-ROUGHNESS) * 0.015;
}
