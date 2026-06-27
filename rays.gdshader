shader_type particles;

uniform float base_speed : hint_range(0.0, 1000.0) = 300.0;
uniform float ray_length_min : hint_range(0.1, 10.0) = 1.0;
uniform float ray_length_max : hint_range(0.1, 10.0) = 4.0;
uniform float ray_width : hint_range(0.01, 1.0) = 0.15;

float hash(uint x) {
	x = ((x >> 16U) ^ x) * 0x45d9f3bU;
	x = ((x >> 16U) ^ x) * 0x45d9f3bU;
	x = (x >> 16U) ^ x;
	return float(x) / 4294967295.0;
}

void start() {
	uint seed = NUMBER + uint(INDEX) * 12345U;
	float angle = hash(seed) * 6.2831853;
	float speed = base_speed * (0.7 + 0.6 * hash(seed + 10U));
	
	// Position at emitter center
	TRANSFORM[3].xyz = vec3(0.0);
	
	// Direction vector
	vec3 dir = vec3(cos(angle), sin(angle), 0.0);
	VELOCITY = dir * speed;
	
	// Rotate particle to align with the direction of travel
	TRANSFORM[0].xyz = vec3(cos(angle), sin(angle), 0.0);
	TRANSFORM[1].xyz = vec3(-sin(angle), cos(angle), 0.0);
	TRANSFORM[2].xyz = vec3(0.0, 0.0, 1.0);
	
	// Apply scale (stretching in direction of movement to look like a ray)
	float len = mix(ray_length_min, ray_length_max, hash(seed + 20U));
	TRANSFORM[0].xyz *= len;
	TRANSFORM[1].xyz *= ray_width;
	
	// Base color: bright white core fading to cyan/blue
	COLOR = vec4(1.0, 1.0, 1.0, 1.0);
	
	// Initialize custom age
	CUSTOM.y = 0.0;
}

void process() {
	// Increment age
	CUSTOM.y += DELTA;
	float life_ratio = CUSTOM.y / LIFETIME;
	
	// Fade out and shrink towards the end of life
	if (life_ratio >= 1.0) {
		ACTIVE = false;
	} else {
		COLOR.a = smoothstep(1.0, 0.7, life_ratio) * smoothstep(0.0, 0.1, life_ratio);
		// Fade color from bright white to neon cyan
		COLOR.rgb = mix(vec3(1.0, 1.0, 1.0), vec3(0.0, 0.8, 1.0), life_ratio);
	}
}
