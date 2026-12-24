shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen: hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D glass: repeat_enable, filter_linear_mipmap;
uniform float velocity = 0.0;
uniform vec4 lights = vec4(-2.0);
uniform float flare = 0.0;
uniform float hit = 0.0;
uniform float exposure = 1.0;
uniform float pan = 0.0;

float grain(vec2 p) {
	vec3 v = fract(vec3(p.xyx) * vec3(0.1031, 0.11369, 0.13787));
	v += dot(v, v.yzx + 19.19);
	return fract((v.x + v.y) * v.z);
}

vec3 halation(vec2 delta, float dirt) {
	float radius = length(delta);
	float haze = 0.21 * exp(-radius*10.0) + 0.36 * exp(-radius*37.0);
	float streak = exp(-length(delta * vec2(0.43,4.0))*30.0);
	float core = exp(-radius*112.0);
	return vec3(1.0,0.042,0.034)*(haze*dirt + 0.095*streak) + vec3(0.65,0.64,0.44)*core;
}

void fragment() {
	vec2 p = SCREEN_UV - 0.5;
	float r2 = dot(p,p);
	vec2 uv = 0.5 + p * (1.047 - 0.193*r2);
	vec2 aspect = vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x,1.0);
	float windscreen = 1.0-smoothstep(0.55,0.60,uv.y-0.21*p.x*p.x);
	vec2 ray = uv - vec2(0.5,0.394);
	float rnd = grain(FRAGCOORD.xy + floor(mod(TIME*30.0,64.0)));
	float edge = smoothstep(0.023,0.32,dot(ray,ray));
	vec2 velocity_uv = velocity * windscreen * (ray*(0.041+0.089*edge) + vec2(0.011*pan,0.0));
	float lod = (0.15 + 0.39*edge) * windscreen;
	vec3 rgb = vec3(0.0);
	for(int i=0; i<7; i++){
		float offset = (float(i) - 3.5 + rnd)/7.0;
		rgb += textureLod(screen,uv+velocity_uv*offset,lod).rgb;
	}
	rgb /= 7.0;
	vec3 soft = textureLod(screen,uv,2.1).rgb;
	vec3 scatter = textureLod(screen,uv,4.15).rgb;
	rgb += max(soft - rgb,vec3(0.0))*0.18 + scatter*0.034;
	float dirt = texture(glass,uv*vec2(1.7,1.0) + vec2(0.033*pan,0.0)).r;
	float dust = texture(glass,uv*vec2(7.0,4.0)).r;
	float veil = 0.67 + dirt*0.5 + dust*0.16;
	// Preserve just a hint of warm scattered light above the low beam cutoff.
	float top = 0.31 + 0.69*smoothstep(0.18,0.418,uv.y);
	float vignette = 1.0-0.79*smoothstep(0.018,0.415,r2);
	rgb *= top * vignette * exposure;
	rgb *= 1.0+(1.0-windscreen)*smoothstep(0.044,0.22,rgb.g)*0.45;
	rgb = mix(vec3(dot(rgb,vec3(0.213,0.715,0.072))),rgb,0.88);
	rgb += vec3(0.048,0.040,0.026)*windscreen*exp(-length(ray*vec2(2.3,3.35)))*veil;
	vec3 glow = halation((uv-lights.xy)*aspect,veil)+halation((uv-lights.zw)*aspect,veil);
	rgb += glow * pow(flare,0.78) * windscreen;
	rgb += (rnd-0.5)*(0.008+0.024*smoothstep(0.01,0.28,rgb.g));
	rgb += vec3(0.030,0.030,0.029);
	rgb += vec3(0.43,0.15,0.04)*r2*hit;
	COLOR = vec4(rgb,1.0);
}
