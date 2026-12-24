// Coordinates in design pixels. Surface colours use 0..255 sRGB values so
// the small differences between black finishes are explicit.
uniform vec4 region;
uniform float brake = 0.0;

float sq(float x) {
	return x * x;
}

float soft(float x) {
	return exp2(-x * x);
}

float spot(vec2 p, vec2 radius) {
	vec2 v = p / radius;
	return exp2(-dot(v, v));
}

float grain(vec2 p) {
	vec3 v = fract(floor(p).xyx * vec3(0.1031, 0.1030, 0.0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z) - 0.5;
}

float bevel_box(vec2 p, vec2 extents, float radius) {
	vec2 d = abs(p) - extents + radius;
	return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0) - radius;
}

float cover(float distance_to_edge) {
	return 1.0 - smoothstep(-0.9, 0.9, distance_to_edge);
}

const vec3 COOL = vec3(0.78, 0.86, 1.0);
const vec3 TAIL = vec3(1.0, 0.078, 0.051);
