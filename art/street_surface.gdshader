shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 base_color : source_color = vec4(0.35, 0.36, 0.36, 1.0);
uniform vec4 stain_color : source_color = vec4(0.16, 0.19, 0.20, 1.0);
uniform vec2 courses = vec2(0.55, 0.18);
uniform bool paving = false;
uniform float mortar : hint_range(0.0, 0.16) = 0.035;
uniform float wear : hint_range(0.0, 1.0) = 0.7;
varying vec3 world_position;
varying vec3 world_axis;

float hash_cell(vec2 point) {
	vec3 value = fract(vec3(point.xyx) * 0.1031);
	value += dot(value, value.yzx + 33.33);
	return fract((value.x + value.y) * value.z);
}

float grain(vec2 point) {
	vec2 cell = floor(point);
	vec2 edge = fract(point);
	vec2 blend = edge * edge * (3.0 - 2.0 * edge);
	return mix(
		mix(hash_cell(cell), hash_cell(cell + vec2(1.0, 0.0)), blend.x),
		mix(hash_cell(cell + vec2(0.0, 1.0)), hash_cell(cell + 1.0), blend.x),
		blend.y
	);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_axis = abs(normalize(MODEL_NORMAL_MATRIX * NORMAL));
}

void fragment() {
	vec3 pos = world_position;
	vec2 face = world_axis.z > world_axis.x ? pos.xy : pos.zy;
	if (world_axis.y > 0.7) {
		face = pos.xz;
	}

	vec2 grid = face / courses;
	grid.x += 0.5 * mod(floor(grid.y), 2.0);
	vec2 tile = floor(grid);
	vec2 edges = min(fract(grid), 1.0 - fract(grid));
	float seam = smoothstep(mortar, mortar + max(0.025, fwidth(grid.x)), min(edges.x, edges.y));
	float patches = grain(face * 2.4) * 0.62 + grain(face * 15.0) * 0.38;
	float grit = grain(face * 105.0);
	float rain = grain(face * vec2(10.0, 0.48));
	float damp = smoothstep(0.37, 0.74, grain(face * 0.86) + 0.18 * patches);
	float surface_detail = (0.72 + 0.29 * hash_cell(tile) + 0.24 * grit);
	vec3 stone = mix(base_color.rgb, stain_color.rgb, wear * (0.66 * patches + 0.24 * rain));

	if (paving) {
		ALBEDO = stone * surface_detail * mix(0.51, 1.08, seam) * mix(1.06, 0.57, damp);
		ROUGHNESS = mix(0.58, 0.125, damp) + (1.0 - seam) * 0.12;
		SPECULAR = 0.65;
		METALLIC = 0.08;
	} else {
		float tide_line = 1.0 - smoothstep(0.05, 0.96 + 0.6 * rain, pos.y);
		ALBEDO = stone * surface_detail * mix(0.54, 1.0, seam) * (1.0 - tide_line * 0.38);
		ROUGHNESS = 0.87 - patches * 0.16;
	}
}
