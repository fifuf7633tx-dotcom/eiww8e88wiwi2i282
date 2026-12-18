shader_type spatial;

uniform vec4 shallow_color : source_color = vec4(0.2, 0.58, 0.88, 1.0);
uniform vec4 deep_color : source_color = vec4(0.04, 0.25, 0.52, 1.0);
uniform float speed = 0.5;

void fragment() {
    float w1 = sin(UV.y * 60.0 + TIME * speed * 6.0) * 0.5 + 0.5;
    float w2 = sin(UV.x * 20.0 - TIME * speed * 3.0 + UV.y * 10.0) * 0.5 + 0.5;
    float m = w1 * 0.5 + w2 * 0.5;
    ALBEDO = mix(deep_color.rgb, shallow_color.rgb, m);
    ROUGHNESS = 0.15;
    SPECULAR = 0.8;
}
