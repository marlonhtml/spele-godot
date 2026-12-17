
shader_type canvas_item;

uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform float inner_radius = 0.35;
uniform float outer_radius = 0.85;

void fragment() {
    vec2 centered_uv = UV - vec2(0.5);

    float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
    centered_uv.x *= aspect;

    float distance_from_center = length(centered_uv);

    float vignette = smoothstep(
        inner_radius,
        outer_radius,
        distance_from_center
    );

    COLOR = vec4(0.0, 0.0, 0.0, vignette * strength);
}