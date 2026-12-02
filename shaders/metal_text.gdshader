shader_type canvas_item;

// Gives a Label a chrome / brushed-metal look: bright top, a dark band in the middle,
// and a warm light edge at the bottom. Set the label's font color to white and keep its
// outline color; the outline is tinted by the same gradient.
// "text_top" and "text_bottom" are the heights (in pixels, inside the label) where the
// letters start and end, so the gradient always covers the letters.
uniform float text_top = 15.0;
uniform float text_bottom = 46.0;
uniform vec4 top_color : source_color = vec4(1.0, 0.98, 0.94, 1.0);
uniform vec4 mid_color : source_color = vec4(0.55, 0.6, 0.7, 1.0);
uniform vec4 low_color : source_color = vec4(0.98, 0.8, 0.62, 1.0);

varying vec2 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	float t = clamp((local_pos.y - text_top) / max(text_bottom - text_top, 1.0), 0.0, 1.0);
	vec3 metal = mix(top_color.rgb, mid_color.rgb, smoothstep(0.0, 0.52, t));
	metal = mix(metal, low_color.rgb, smoothstep(0.52, 1.0, t));
	// a thin bright line just under the middle makes it look like polished chrome
	float shine = smoothstep(0.5, 0.56, t) - smoothstep(0.56, 0.64, t);
	metal += vec3(0.28) * shine;
	COLOR.rgb *= metal;
}
