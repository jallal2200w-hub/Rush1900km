class_name DistantMaterial
extends RefCounted
## Material for landmarks seen from kilometres away: ignores fog, with its own sunlight
## and a light haze, so that Milad Tower and the mountains stay clearly visible.

const SHADER := "shader_type spatial;
render_mode unshaded, fog_disabled, cull_back;
uniform float haze = 0.1;
varying vec3 world_normal;
void vertex() {
	world_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}
void fragment() {
	float light = max(dot(normalize(world_normal), normalize(vec3(-0.55, 0.5, 0.45))), 0.0);
	vec3 lit = COLOR.rgb * (vec3(0.50, 0.52, 0.62) + vec3(0.72, 0.58, 0.40) * light);
	ALBEDO = mix(lit, vec3(0.78, 0.74, 0.74), haze);
}"


static func create(haze: float) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("haze", haze)
	return material
