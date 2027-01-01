shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

varying vec3 eye_position;

void vertex() {
	eye_position = VERTEX;
}

void fragment() {
	float radius = length((eye_position.xy - vec2(0.03, 0.02)) * vec2(1.0, 0.89));
	float iris = 1.0 - smoothstep(0.72, 0.94, radius);
	float pupil = 1.0 - smoothstep(0.39, 0.49, radius);
	float filaments = 0.5 + 0.5 * sin(atan(eye_position.y, eye_position.x) * 23.0 + radius * 17.0);
	vec3 amber = mix(vec3(0.10, 0.042, 0.016), vec3(0.29, 0.13, 0.044), filaments * 0.44);
	ALBEDO = mix(mix(vec3(0.044, 0.023, 0.016), amber, iris), vec3(0.013, 0.008, 0.006), pupil);
	float catchlight = 1.0 - smoothstep(0.065, 0.14, length(eye_position.xy - vec2(-0.25, 0.39)));
	EMISSION = vec3(0.44, 0.38, 0.29) * catchlight * step(eye_position.z, 0.0);
	ROUGHNESS = 0.42;
	SPECULAR = 0.34;
}
