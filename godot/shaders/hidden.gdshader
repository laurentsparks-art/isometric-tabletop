shader_type canvas_item;
// A found unseen platform or wall (OGM's glass slab and wall of force): the
// skin's own floor or wall tile drawn faint and cool, with a bright rim where
// the tile's alpha ends so its shape still reads over the drop. The fog and
// dim tint arrive as the vertex colour and are kept.
uniform float body : hint_range(0.0, 1.0) = 0.3;
uniform vec4 glow : source_color = vec4(0.65, 0.93, 1.0, 1.0);
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec2 px = TEXTURE_PIXEL_SIZE * 2.0;
	float around = min(min(texture(TEXTURE, UV + vec2(px.x, 0.0)).a, texture(TEXTURE, UV - vec2(px.x, 0.0)).a), min(texture(TEXTURE, UV + vec2(0.0, px.y)).a, texture(TEXTURE, UV - vec2(0.0, px.y)).a));
	float rim = clamp(tex.a - around, 0.0, 1.0);
	float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	vec3 cool = mix(vec3(lum) * vec3(0.72, 0.9, 1.0), glow.rgb, 0.35);
	vec4 colour = mix(vec4(cool, tex.a * body), vec4(glow.rgb, tex.a * 0.95), rim);
	COLOR = colour * tint;
}
