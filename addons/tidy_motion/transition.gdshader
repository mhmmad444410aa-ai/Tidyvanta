// Adapted from EasyTransition transition.gdshader (MIT), pinned source in docs/MOTION.md.
// Selected FADE and CIRCLE_CENTER_EXPAND; no screen texture read or blur.
shader_type canvas_item;
render_mode blend_mix;
uniform int animation = 0;
uniform float progress : hint_range(0.0,1.0) = 0.0;
uniform vec4 transition_color : source_color = vec4(0.12,0.25,0.20,1.0);
void fragment() {
    float alpha = progress;
    if (animation == 8) {
        float d = length(UV - vec2(0.5)) / 0.707;
        alpha = 1.0 - smoothstep(progress - 0.035, progress + 0.035, d);
    }
    if (progress <= 0.0) { alpha = 0.0; }
    if (progress >= 1.0) { alpha = 1.0; }
    COLOR = vec4(transition_color.rgb, alpha * transition_color.a);
}
