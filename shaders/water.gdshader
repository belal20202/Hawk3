shader_type spatial;
render_mode fog_disabled, blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

// ماء واقعي: أمواج متعددة الاتجاهات، تدرج عمق من الفيروزي للأزرق الداكن، رغوة على الشاطئ، انعكاس السماء.
uniform sampler2D fog_tex : filter_linear, repeat_disable;
uniform sampler2D height_tex : filter_linear, repeat_disable;
uniform float map_size = 512.0;
uniform float hscale = 1.0;
uniform float hoff = 0.0;
uniform float water_y = 0.0;
uniform int detail = 2;   // 0 منخفض، 1 متوسط، 2 عالٍ
uniform vec3 col_shallow = vec3(0.26, 0.78, 0.76);
uniform vec3 col_mid = vec3(0.06, 0.48, 0.74);
uniform vec3 col_deep = vec3(0.02, 0.2, 0.52);
uniform float ice = 0.0;   // 1 = بحيرات متجمدة (خريطة الثلج)
varying vec3 wpos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// ميل سطح الماء (d h / d x , d h / d z) من مجموع موجات جيبية
vec2 wave_slope(vec2 p, float t) {
	vec2 g = vec2(0.0);
	vec2 d1 = vec2(0.86, 0.5);
	vec2 d2 = vec2(-0.5, 0.87);
	vec2 d3 = vec2(0.3, -0.95);
	g += d1 * cos(dot(d1, p) * 0.45 + t * 0.9) * 0.075;
	g += d2 * cos(dot(d2, p) * 0.8 + t * 1.2) * 0.05;
	g += d3 * cos(dot(d3, p) * 1.7 + t * 1.6) * 0.035;
	if (detail >= 1) {
		vec2 d4 = vec2(-0.95, -0.3);
		g += d4 * cos(dot(d4, p) * 3.1 + t * 2.2) * 0.025;
	}
	if (detail >= 2) {
		float e = 0.12;
		vec2 q = p * 2.4 + vec2(t * 0.35, -t * 0.25);
		float n0 = vnoise(q);
		g += vec2(vnoise(q + vec2(e, 0.0)) - n0, vnoise(q + vec2(0.0, e)) - n0) * 0.22;
	}
	return g;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = wpos.xz / map_size;
	vec2 cuv = clamp(uv, vec2(0.0), vec2(1.0));
	float th = texture(height_tex, cuv * hscale + vec2(hoff)).r;
	float outside = max(max(-uv.x, uv.x - 1.0), max(-uv.y, uv.y - 1.0));
	float depth = max(water_y - th, 0.0);
	depth = max(depth, 6.0 * smoothstep(0.0, 0.03, outside));
	vec2 p = wpos.xz;
	float t = TIME;

	// الأمواج (تخفّ قرب الشاطئ الضحل)
	vec2 sl = wave_slope(p, t);
	float calm = smoothstep(0.0, 0.5, depth);
	sl *= mix(0.35, 1.0, calm);
	sl *= (1.0 - 0.85 * ice);
	vec3 nw = normalize(vec3(-sl.x, 1.0, -sl.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);

	// ألوان العمق
	vec3 shallow = col_shallow;
	vec3 mid = col_mid;
	vec3 deep = col_deep;
	vec3 col = mix(shallow, mid, smoothstep(0.0, 1.8, depth));
	col = mix(col, deep, smoothstep(1.4, 5.5, depth));
	// ظل الأمواج: قمم أفتح وقيعان أغمق
	col *= 0.92 + 0.16 * (sl.x + sl.y) * 2.5 + 0.04;

	col = mix(col, vec3(0.72, 0.85, 0.95), ice * 0.7);
	float fv = texture(fog_tex, cuv).r;
	float fo = mix(fv, 0.5, smoothstep(0.0, 0.06, outside));
	// البحر المحيط يبقى أزرق واضحاً حتى قبل استكشافه
	float ein = min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y));
	float sea = 1.0 - smoothstep(0.072, 0.082, ein);
	vec3 blue = mix(vec3(0.05, 0.42, 0.74), vec3(0.01, 0.2, 0.52), smoothstep(0.5, 4.0, depth));
	blue *= 1.0 + (sl.x + sl.y) * 0.5;
	col = mix(col, blue, sea * (1.0 - ice));
	ALBEDO = col * mix(mix(0.03, 1.0, fo), 1.0, sea);
	ROUGHNESS = 0.55;
	METALLIC = 0.0;
	SPECULAR = 0.2;
	ALPHA = clamp(0.6 + 0.4 * smoothstep(0.0, 1.0, depth), 0.0, 0.97);
	ALPHA = mix(ALPHA, 0.98, sea);
}
