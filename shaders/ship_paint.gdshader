shader_type canvas_item;

// Recolors only the accent panels of a rocket (the hue given by "source_hue"),
// so the metal hull stays untouched. Turn "recolor" off to show the original artwork.
uniform bool recolor = false;
uniform float source_hue = 0.0;   // 0.0 = red, 0.12 = gold, 0.76 = purple
uniform vec4 accent_color : source_color = vec4(0.2, 0.5, 1.0, 1.0);

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv2rgb(vec3 c) {
	vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
	return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (recolor) {
		vec3 hsv = rgb2hsv(tex.rgb);
		float hue_distance = abs(hsv.x - source_hue);
		hue_distance = min(hue_distance, 1.0 - hue_distance);
		float is_red = 1.0 - smoothstep(0.04, 0.09, hue_distance);
		float mask = is_red * smoothstep(0.35, 0.55, hsv.y) * smoothstep(0.2, 0.35, hsv.z);
		vec3 target = rgb2hsv(accent_color.rgb);
		vec3 painted = hsv2rgb(vec3(target.x, hsv.y * clamp(target.y / 0.8, 0.0, 1.0), hsv.z));
		tex.rgb = mix(tex.rgb, painted, mask);
	}
	COLOR = tex;
}
