shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

varying vec3 coat_position;

float hash_cell(vec3 point) {
	point = fract(point * 0.1031);
	point += dot(point, point.yzx + 31.32);
	return fract((point.x + point.y) * point.z);
}

float grain(vec3 point) {
	vec3 cell = floor(point);
	vec3 t = fract(point);
	t = t * t * (3.0 - 2.0 * t);
	return mix(
		mix(mix(hash_cell(cell), hash_cell(cell + vec3(1, 0, 0)), t.x),
			mix(hash_cell(cell + vec3(0, 1, 0)), hash_cell(cell + vec3(1, 1, 0)), t.x), t.y),
		mix(mix(hash_cell(cell + vec3(0, 0, 1)), hash_cell(cell + vec3(1, 0, 1)), t.x),
			mix(hash_cell(cell + vec3(0, 1, 1)), hash_cell(cell + vec3(1)), t.x), t.y),
		t.z
	);
}

void vertex() {
	coat_position = VERTEX;
}

void fragment() {
	vec3 p = coat_position;
	vec3 direction = vec3(p.x * 2.5, p.y + p.z * 0.22, p.z * 0.52 - p.y * 0.20);
	vec3 locks_uv = vec3(p.x * 3.3, p.y + p.z * 0.48, p.z * 0.67 - p.y * 0.43) * 62.0;
	float locks = grain(locks_uv) - 0.5;
	float lock_visibility = 1.0 - smoothstep(0.55, 1.35, length(fwidth(locks_uv)));
	float strands = grain(direction * 270.0);
	float fine = (strands - 0.5) * (1.0 - smoothstep(0.4, 1.05, length(fwidth(direction * 270.0))));
	float nose = (1.0 - smoothstep(-0.709, -0.686, p.z)) * smoothstep(0.512, 0.533, p.y);
	float fur = (1.0 - nose) * smoothstep(0.018, 0.16, dot(COLOR.rgb, vec3(0.24, 0.68, 0.08)));
	float coat_variation = (locks * lock_visibility * 0.20 + fine * 0.18) * fur;
	ALBEDO = COLOR.rgb * (1.0 + coat_variation);
	ROUGHNESS = mix(0.91 + coat_variation * 0.32, 0.50, nose);
	SPECULAR = mix(0.16, 0.30, nose);
	RIM = (1.0 - nose) * 0.025;
	RIM_TINT = 0.5;
}
