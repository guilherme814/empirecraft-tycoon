shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform vec4 base_color : source_color = vec4(0.12, 0.18, 0.25, 1.0);
uniform float metallic : hint_range(0.0, 1.0) = 0.72;
uniform float roughness : hint_range(0.04, 1.0) = 0.24;
uniform float edge_emission : hint_range(0.0, 2.0) = 0.12;
uniform vec3 emission_color : source_color = vec3(0.10, 0.65, 0.85);

void fragment() {
    ALBEDO = base_color.rgb;
    METALLIC = metallic;
    ROUGHNESS = roughness;
    EMISSION = emission_color * edge_emission;
}
