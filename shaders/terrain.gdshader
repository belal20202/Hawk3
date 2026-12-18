shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

// أرضية صحراوية جميلة وخفيفة على الأجهزة المتوسطة: رمل بتدرجات دافئة وباردة، تموجات رياح وكثبان مرئية بالإضاءة،
// تربة جافة متشققة، وحصى متناثر. التفاصيل الدقيقة تظهر قرب الكاميرا فقط (detail: 0 منخفض، 1 متوسط، 2 عالٍ).
// الدوال لا تستخدم sin() في التجزئة: هواتف أندرويد تفقد الدقة فيها فتظهر الأرض مبقّعة.
uniform sampler2D fog_tex : filter_linear, repeat_disable;
uniform sampler2D ground_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float map_size = 720.0;
uniform int detail = 2;
// معاملات نمط الخريطة (صحراء/ثلج/مدينة/أهوار/وادي): تُضبط من Terrain حسب الخريطة المختارة
uniform float grass_k = 1.0;
uniform float ripple_k = 1.0;
uniform float grid_k = 0.0;
uniform float sparkle_k = 0.0;
uniform vec3 dirt_tint = vec3(0.74, 0.6, 0.46);
varying vec3 wpos;
varying vec3 wn;

float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_NORMAL_MATRIX * NORMAL));
}

void fragment() {
	vec2 p = wpos.xz;
	vec3 base = COLOR.rgb;
	float dist = length(VERTEX);
	float nf = 1.0 - smoothstep(40.0, 125.0, dist);
	float fine = (detail >= 1) ? nf : 0.0;

	// تدرجات واسعة: رمل فاتح وأغمق مع ميل دافئ/بارد
	float big = vnoise(p * 0.018);
	float mid = vnoise(p * 0.09);
	float tint = vnoise(p * 0.045 + 21.0);
	// صحراء فقط: السهوب الخضراء تتحول إلى رمل ذهبي دافئ (الثلج والمدينة تبقى كما هي)
	float steppe_raw = clamp((base.g - base.r) * 9.0 + 0.15, 0.0, 1.0);
	float desert = (sparkle_k > 0.0 || grid_k > 0.0) ? 0.0 : 1.0;
	base = mix(base, vec3(0.88, 0.72, 0.48), steppe_raw * desert);
	float steppe = steppe_raw * (1.0 - desert) * grass_k;
	vec3 c = base * (0.74 + 0.55 * big + 0.28 * (mid - 0.5));
	c *= mix(vec3(1.06, 0.98, 0.88), vec3(0.96, 1.0, 1.06), tint);
	// سهوب خضراء: بقع عشب بدرجات أغمق وأفتح لتمييز الأرض بوضوح عن الرمل
	vec3 grass_a = vec3(0.29, 0.36, 0.17);
	vec3 grass_b = vec3(0.5, 0.49, 0.28);
	c = mix(c, mix(grass_a, grass_b, mid) * (0.8 + 0.4 * big), steppe * 0.7);

	// تربة جافة داكنة على بقع واسعة
	float pan = smoothstep(0.52, 0.72, vnoise(p * 0.03 + 7.0));
	c = mix(c, c * dirt_tint, pan * 0.8 * (1.0 - steppe));

	// تموجات رياح وكثبان عريضة (خطوط واضحة قرب الكاميرا)
	float sandness = smoothstep(0.55, 0.8, base.r) * smoothstep(0.42, 0.62, base.g) * (1.0 - steppe) * ripple_k;
	float dir = dot(p, vec2(0.86, 0.5));
	float ph = dir * 2.2 + big * 14.0 + mid * 5.0;
	float rip = sin(ph) * 0.5 + 0.5;
	c *= 1.0 - 0.14 * sandness * rip * (0.3 + 0.7 * nf);
	float dune = sin(dir * 0.16 + big * 9.0) * 0.5 + 0.5;
	c *= 1.0 - 0.12 * sandness * dune;
	// تدرج ذهبي دافئ في القمم ووردي رملي في الظلال، وبريق حبيبات ناعم قرب الكاميرا
	c = mix(c * vec3(0.97, 0.9, 0.86), c * vec3(1.1, 1.03, 0.9), dune * 0.8 + 0.1) * mix(1.0, 1.0, desert);
	c += desert * sandness * fine * step(0.985, hash(floor(p * 9.0))) * 0.12;

	// أرضية المدينة: بلاطات أسفلت بخطوط فواصل كل 6 أمتار
	if (grid_k > 0.0) {
		vec2 gq = abs(fract(p / 6.0) - 0.5);
		float gl = smoothstep(0.475, 0.5, max(gq.x, gq.y));
		c *= 1.0 - 0.2 * gl * grid_k;
		c *= 0.94 + 0.12 * vnoise(p * 0.7);
	}
	// بريق خفيف للثلج
	if (sparkle_k > 0.0 && fine > 0.0) {
		c += sparkle_k * fine * step(0.993, hash(floor(p * 6.0) + floor(TIME * 0.6))) * 0.25;
	}

	// تربة حقيقية من نسيج متكرر بمقياسين (الثاني مُدار لإخفاء التكرار)
	vec3 g1 = texture(ground_tex, p / 14.0).rgb;
	vec3 g2 = texture(ground_tex, vec2(p.x * 0.8 - p.y * 0.6, p.x * 0.6 + p.y * 0.8) / 53.0 + 0.37).rgb;
	float k = 1.0 - 0.55 * max(grid_k, min(sparkle_k, 1.0));
	c *= 1.0 + ((g1.r - 0.5) * 1.15 + (g2.r - 0.5) * 0.6) * k;
	// خصل عشب على السهوب
	c *= 1.0 + steppe * fine * (vnoise(p * 5.5) - 0.5) * 0.45;

	// منحدرات الشواطئ والجسور: صخر طبقي
	float slope = 1.0 - clamp(wn.y, 0.0, 1.0);
	if (slope > 0.2) {
		float strata = sin(wpos.y * 3.0 + mid * 2.5) * 0.5 + 0.5;
		vec3 rock = mix(vec3(0.5, 0.39, 0.29), vec3(0.68, 0.54, 0.4), strata);
		c = mix(c, rock, smoothstep(0.2, 0.5, slope));
	}

	// رمل مبلل قرب خط الماء
	float wet = 1.0 - smoothstep(-0.1, 0.5, wpos.y);
	c = mix(c, c * vec3(0.58, 0.54, 0.46), wet);

	// بروز الحصى والتشققات بالإضاءة
	vec2 nm = ((g1.gb - 0.5) * 1.6 + (g2.gb - 0.5) * 0.8) * k;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(nm.x, 0.0, nm.y, 0.0)).xyz);

	float v = texture(fog_tex, p / map_size).r;
	c *= mix(0.05, 1.0, v);
	c = clamp((c - 0.5) * 1.1 + 0.5, 0.0, 1.0);
	ALBEDO = c;
	ROUGHNESS = mix(0.95, 0.7, wet);
	SPECULAR = 0.12;
}
