shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never;

uniform sampler2D slash_tex : source_color;         // white-on-black
uniform sampler2D normal_map : hint_normal;         // tiling normal
uniform sampler2D screen_tex : hint_screen_texture; // screen color

// Movement
uniform float phase = 0.0;      // 0..1
uniform float motion_span = 1.0;
uniform float direction = 1.0;

// UV controls
uniform vec2 uv_scale  = vec2(1.0, 1.0);
uniform vec2 uv_offset = vec2(0.0, 0.5);

// Visual
uniform vec3  tint      = vec3(1.0, 0.4, 0.2);
uniform float strength  = 1.0;  // emissive intensity

// Fade (threshold) — higher = less visible
uniform float fade      = 0.0;  // 0..1

// Refraction
uniform float refract_strength = 0.015;
uniform float normal_tiling    = 6.0;
uniform float refract_mix      = 1.0;

// Colorization controls (the key to seeing color on the slash)
uniform float tint_mul  = 1.0;  // 0..1 multiply the refracted bg by tint
uniform float tint_fill = 0.0;  // 0..1 lerp toward pure tint

// Debug
uniform bool show_uv   = false;
uniform bool show_mask = false;

void fragment() {
    // UV & movement
    vec2 uv = UV * uv_scale + uv_offset;
    vec2 uv_shifted = uv - vec2(direction * phase * motion_span, 0.0);

    // Mask from slash
    vec3 rgb = texture(slash_tex, uv_shifted).rgb;
    float mask_raw = max(rgb.r, max(rgb.g, rgb.b));

    // Fade threshold with normalization
    float f = clamp(fade, 0.0, 0.9999);
    float mask = clamp((mask_raw - f) / (1.0 - f), 0.0, 1.0);

    // Refraction normal
    vec2 n_uv = uv_shifted * normal_tiling;
    vec3 nrm = texture(normal_map, n_uv).rgb * 2.0 - 1.0;
    nrm = normalize(nrm);

    // Refracted screen sample
    vec2 screen_uv = SCREEN_UV + nrm.xy * refract_strength * mask;
    vec3 base_bg      = texture(screen_tex, SCREEN_UV).rgb;
    vec3 refracted_bg = texture(screen_tex, screen_uv).rgb;
    vec3 bg_out = mix(base_bg, refracted_bg, mask * refract_mix);

    // --- COLORIZATION OF THE REFRACTED PIXELS ---
    // 1) multiply-tint keeps detail but shifts hue
    vec3 colored = mix(bg_out, bg_out * tint, clamp(tint_mul, 0.0, 1.0));
    // 2) fill-tint pushes toward a flat color for strong style
    colored = mix(colored, tint, clamp(tint_fill, 0.0, 1.0) * mask);

    // Emissive glow on top (still uses same tint)
    vec3 glow = tint * mask * strength;

    // Debug branches (no returns)
    if (show_uv) {
        ALBEDO   = vec3(fract(uv.x), fract(uv.y), 0.0);
        EMISSION = vec3(0.0);
        ALPHA    = 1.0;
    } else if (show_mask) {
        ALBEDO   = vec3(0.0);
        EMISSION = vec3(mask);
        ALPHA    = 1.0;
    } else {
        ALBEDO   = colored;  // colored refracted output
        EMISSION = glow;     // additive pop
        ALPHA    = mask;     // transparency
    }
}
