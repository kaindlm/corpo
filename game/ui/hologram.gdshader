shader_type canvas_item;

/** Bends one picture of the advisor's face, so that she blinks, talks and floats, in the color of
the corp. Positions are in the pixels of the picture that art/advisor/face.png was cut from. */
uniform sampler2D face : filter_linear, repeat_disable;
uniform vec3 tint = vec3(1.0);
uniform float seconds = 0.0;
/** How far the lips part, how round they are, how far the lids are down, where the eyes look. */
uniform float parted = 0.0;
uniform float rounded = 0.0;
uniform float blink = 0.0;
uniform float gaze = 0.0;
/** How far the left brow, the right brow and the corners of the mouth go up. */
uniform vec3 mood = vec3(0.0);
/** Of the head: turn, nod, roll, and how far she floats up. */
uniform vec4 pose = vec4(0.0);

const vec2 CUT = vec2(400.0, 725.0);
const vec2 CUT_SIZE = vec2(450.0, 375.0);
const vec2 VIEW = vec2(382.0, 722.0);
const vec2 VIEW_SIZE = vec2(494.0, 401.0);
const float LIP_X[7] = {598.0, 610.0, 620.0, 630.0, 640.0, 650.0, 659.0};
const float LIP_Y[7] = {970.0, 972.0, 973.0, 974.0, 973.0, 972.0, 970.0};
/** For each eye: where the lid begins, the edge under the lashes, and the lower lid. */
const float LEFT_X[7] = {566.0, 575.0, 582.0, 590.0, 598.0, 605.0, 612.0};
const vec3 LEFT[7] = {
	vec3(891.0, 892.0, 892.5), vec3(887.0, 892.5, 896.5), vec3(883.0, 889.0, 899.5),
	vec3(882.0, 887.5, 901.0), vec3(883.0, 888.5, 901.0), vec3(889.0, 892.5, 900.7),
	vec3(899.0, 899.5, 900.0)
};
const float RIGHT_X[7] = {650.0, 656.0, 662.0, 672.0, 680.0, 688.0, 693.0};
const vec3 RIGHT[7] = {
	vec3(899.0, 899.5, 900.0), vec3(892.0, 895.0, 900.7), vec3(885.0, 889.5, 901.0),
	vec3(882.0, 887.5, 901.0), vec3(883.5, 889.0, 900.0), vec3(888.0, 893.0, 896.0),
	vec3(891.0, 892.0, 892.5)
};

float bump(vec2 p, vec2 middle, vec2 size) {
	vec2 far = (p - middle) / size;
	return exp(-dot(far, far));
}

float chance(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float lip_line(float x) {
	float y = LIP_Y[0];
	for (int i = 0; i < 6; i++) {
		y = mix(y, LIP_Y[i + 1], clamp((x - LIP_X[i]) / (LIP_X[i + 1] - LIP_X[i]), 0.0, 1.0));
	}
	return y;
}

vec3 lids(float x, bool is_left) {
	vec3 y = is_left ? LEFT[0] : RIGHT[0];
	for (int i = 0; i < 6; i++) {
		float from = is_left ? LEFT_X[i] : RIGHT_X[i];
		float to = is_left ? LEFT_X[i + 1] : RIGHT_X[i + 1];
		y = mix(y, is_left ? LEFT[i + 1] : RIGHT[i + 1], clamp((x - from) / (to - from), 0.0, 1.0));
	}
	return y;
}

/** The head rolls around the neck. In a turn, near parts move further than far ones. */
vec2 turn_head(vec2 p) {
	p.y += pose.w;
	float head = 1.0 - smoothstep(1000.0, 1070.0, p.y);
	float roll = pose.z * head;
	vec2 neck = vec2(629.0, 1035.0);
	vec2 away = p - neck;
	p = neck + vec2(away.x * cos(roll) + away.y * sin(roll), away.y * cos(roll) - away.x * sin(roll));
	vec2 round_head = (p - vec2(629.0, 895.0)) / vec2(150.0, 175.0);
	float near = sqrt(max(1.0 - dot(round_head, round_head), 0.0));
	near += 0.35 * bump(p, vec2(631.0, 930.0), vec2(18.0, 30.0)) - 0.25;
	return p - pose.xy * near * head;
}

vec2 move_face(vec2 p) {
	p.y += mood.x * bump(p, vec2(593.0, 871.0), vec2(27.0, 10.0));
	p.y += mood.y * bump(p, vec2(671.0, 871.0), vec2(27.0, 10.0));
	float left_pull = mood.z * bump(p, vec2(599.0, 970.0), vec2(13.0, 11.0));
	float right_pull = mood.z * bump(p, vec2(659.0, 970.0), vec2(13.0, 11.0));
	p += vec2((left_pull - right_pull) * 0.5, left_pull + right_pull);
	p.x += (p.x - 629.0) * rounded * 0.62 * bump(p, vec2(629.0, 974.0), vec2(40.0, 20.0));
	return p;
}

/** The lids stretch down over the eyes and take the lashes with them. */
vec2 close_eyes(vec2 p) {
	bool is_left = p.x < 631.0;
	if (p.x <= (is_left ? LEFT_X[0] : RIGHT_X[0]) || p.x >= (is_left ? LEFT_X[6] : RIGHT_X[6])) {
		return p;
	}
	vec3 lid = lids(p.x, is_left);
	float crease = lid.x - min(5.5, 0.6 * (lid.z - lid.x) + 1.5);
	float edge = lid.y + blink * max(lid.z - lid.y, 0.0) * 0.96;
	float top = edge - (lid.y - lid.x);
	if (p.y > crease && p.y <= top) {
		p.y = crease + (p.y - crease) * (lid.x - crease) / max(top - crease, 0.1);
	} else if (p.y > top && p.y <= edge) {
		p.y -= edge - lid.y;
	} else if (p.y > edge && p.y < lid.z) {
		float from_iris = (p.x - (is_left ? 592.0 : 669.5) - gaze) / 9.0;
		p.x -= gaze * exp(-from_iris * from_iris * from_iris * from_iris);
	}
	return p;
}

/** Streams and specks of light that rise around her. */
float rising_light(vec2 uv) {
	float light = 0.0;
	for (int i = 0; i < 8; i++) {
		float n = float(i);
		vec4 q = vec4(chance(vec2(n, 1.0)), chance(vec2(n, 2.0)), chance(vec2(n, 3.0)), chance(vec2(n, 4.0)));
		float side = i % 2 == 0 ? -1.0 : 1.0;
		float u = (1.03 - uv.y) / (0.35 + 0.45 * q.x);
		if (u <= 0.0 || u >= 1.0) {
			continue;
		}
		float sway = sin(u * (4.4 + 4.0 * q.y) - seconds * (0.5 + 0.5 * q.z) + q.w * 6.0) * (0.3 + u);
		float width = 0.006 + 0.014 * abs(cos(u * 5.0 + q.w * 6.0 + seconds * 0.3));
		float across = (uv.x - 0.5 - side * (0.29 + 0.18 * q.w + 0.04 * u) - 0.05 * sway) / width;
		float ribbon = exp(-across * across * 8.0) + 0.35 * step(0.0, across) * exp(-max(across, 0.0) * 2.5);
		light += ribbon * pow(sin(u * PI), 1.5) * 0.22;
	}
	vec2 cell = vec2(uv.x * 14.0, uv.y * 9.0 + seconds * 0.35);
	vec2 id = floor(cell);
	vec2 speck = fract(cell) - 0.2 - 0.6 * vec2(chance(id), chance(id + 7.0));
	speck.x += 0.1 * sin(seconds + id.y);
	light += exp(-dot(speck, speck) * 900.0) * step(0.55, chance(id + 3.0)) * sin(uv.y * PI) * 0.6;
	return light;
}

void fragment() {
	vec2 screen = VIEW + UV * VIEW_SIZE;
	vec2 p = move_face(turn_head(screen));

	// The lips part along the line between them, and the chin follows the lower one.
	float along = clamp(1.0 - (p.x - 629.0) * (p.x - 629.0) / 841.0, 0.0, 1.0);
	float shape = pow(along, 0.8);
	float gap = parted * shape;
	float line = lip_line(p.x);
	float upper = line - 0.22 * gap;
	float lower = line + 0.78 * gap;
	float mouth = 0.0;
	float teeth = 0.0;
	if (gap > 0.0 && p.y > upper && p.y < lower) {
		mouth = smoothstep(0.0, 1.1, p.y - upper) * smoothstep(0.0, 1.1, lower - p.y) * smoothstep(0.2, 1.0, gap);
		teeth = smoothstep(0.2, 1.2, p.y - upper) * (1.0 - smoothstep(2.2, 3.8, p.y - upper));
		teeth *= smoothstep(0.25, 0.7, shape);
		p.y = line;
	} else if (p.y >= lower) {
		float from_chin = (p.x - 629.0) / 62.0;
		float chin = 0.55 * parted * exp(-from_chin * from_chin);
		float drop = mix(0.78 * gap, chin, smoothstep(line + 6.0, line + 22.0, p.y));
		p.y = max(p.y - drop * (1.0 - smoothstep(1022.0, 1062.0, p.y)), min(p.y, line + 0.4));
	} else {
		p.y += 0.22 * gap * exp(-(upper - p.y) / 9.0);
	}
	p = close_eyes(p);

	float light = texture(face, (p - CUT) / CUT_SIZE).r * 1.3;
	light = mix(light, 0.09 + 0.38 * teeth, mouth);
	light *= smoothstep(409.0, 452.0, screen.x) * smoothstep(409.0, 452.0, 1240.0 - screen.x);
	light *= 1.0 - smoothstep(0.84, 0.995, UV.y);
	light += rising_light(UV) * (1.0 - 0.9 * clamp(light * 3.0, 0.0, 1.0));
	light *= 1.0 + 0.04 * sin(UV.y * TAU * 70.0 + seconds * 5.0);
	light *= 1.25;
	vec3 color = tint * light + vec3(0.45) * smoothstep(0.6, 1.3, light);
	COLOR = vec4(vec3(0.027, 0.022, 0.032) + color, 1.0);
}
