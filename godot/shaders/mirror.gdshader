shader_type canvas_item;
// OGM's mirrors, re-lit from the skin's own tile so the approved shape and
// edges stay: a mirror wall is silver-blue glass with crisp diagonal glints,
// a mirror pool dark still water with the sky caught as one bright band.
// Bands run in board space so a run of mirror squares shares one sheen. The
// fog and dim tint arrive as the vertex colour and are kept.
uniform bool pool = false;
varying vec4 tint;
varying vec2 board;

void vertex() {
	tint = COLOR;
	board = VERTEX;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	vec3 colour;
	if (pool) {
		vec3 deep = mix(vec3(0.05, 0.09, 0.15), vec3(0.17, 0.26, 0.38), smoothstep(0.05, 0.7, lum));
		float s = fract(dot(board, vec2(0.5, 1.0)) / 230.0);
		float sheen = 0.5 * exp(-pow((s - 0.45) / 0.09, 2.0)) + 0.35 * exp(-pow((s - 0.6) / 0.035, 2.0));
		colour = deep + vec3(0.8, 0.88, 0.95) * sheen;
	} else {
		vec3 silver = mix(vec3(0.36, 0.45, 0.57), vec3(0.93, 0.96, 0.99), smoothstep(0.08, 0.75, lum));
		float g = fract(dot(board, vec2(1.0, -0.55)) / 140.0);
		float glint = smoothstep(0.035, 0.0, abs(g - 0.5)) * 0.7 + smoothstep(0.012, 0.0, abs(g - 0.56)) * 0.5;
		colour = mix(tex.rgb, silver, 0.7) + vec3(glint);
	}
	COLOR = vec4(colour, tex.a) * tint;
}
