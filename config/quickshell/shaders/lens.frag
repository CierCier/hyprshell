#version 440
// A small piece of clear glass. No blur and no clock: it is drawn once and redrawn only when a uniform changes.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float radius;
    float pad;      // room around the glass for its shadow
    float hover;
    float press;
    float night;
    vec2 size;      // whole item, pad included
    vec2 pointer;
    vec4 tint;      // colour held in the glass; alpha is how much
};

float box(vec2 p, vec2 b, float r) {
    vec2 q = abs(p) - b + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
vec4 over(vec4 top, vec4 under) { return top + under * (1.0 - top.a); }   // premultiplied
vec4 ink(vec3 c, float a) { a = clamp(a, 0.0, 1.0); return vec4(c * a, a); }

void main() {
    vec2 p = qt_TexCoord0 * size - size * 0.5;
    vec2 b = size * 0.5 - pad;
    float r = min(radius, min(b.x, b.y));
    float d = box(p, b, r);
    float inside = clamp(0.5 - d, 0.0, 1.0);
    vec3 hue = tint.rgb / max(tint.a, 0.001);       // Qt hands colours over premultiplied

    // Which way the rim faces, from the slope of the distance field.
    vec2 e = vec2(0.75, 0.0);
    vec2 n = normalize(vec2(box(p + e.xy, b, r) - box(p - e.xy, b, r), box(p + e.yx, b, r) - box(p - e.yx, b, r)) + 1e-5);
    vec2 lamp = normalize(vec2(-0.42, -1.0));       // light from the upper left
    float lit = max(dot(n, lamp), 0.0);
    float far = max(dot(n, -lamp), 0.0);

    float bevel = clamp(1.0 + d / min(9.0, min(b.x, b.y) * 0.55), 0.0, 1.0);
    bevel *= bevel;
    float rim = clamp(1.0 - abs(d + 0.75) / 0.9, 0.0, 1.0);
    float y = clamp((p.y + b.y) / (2.0 * b.y), 0.0, 1.0);
    vec3 white = mix(vec3(1.0), vec3(0.80, 0.87, 1.0), night);

    // Body: almost nothing in the middle, a soft sheen at the top.
    vec4 c = ink(white, mix(0.12, 0.06, night) * (1.0 - smoothstep(0.0, 0.55, y)) + 0.01);
    // Colour sits deeper toward the bottom, as in cast glass.
    c = over(ink(hue, tint.a * mix(0.72, 1.0, y)), c);
    // Thickness: a cool shade just inside the rim, and light gathered at the far side.
    c = over(ink(mix(vec3(0.10, 0.16, 0.42), vec3(0.0, 0.01, 0.05), night), bevel * mix(0.13, 0.28, night) * (0.35 + 0.65 * lit)), c);
    c = over(ink(mix(white, hue * 0.35 + 0.65, step(0.01, tint.a)), bevel * far * mix(0.62, 0.26, night)), c);
    // Light follows the pointer across the surface.
    float near = exp(-dot(p - pointer, p - pointer) / (2.0 * 26.0 * 26.0));
    c = over(ink(mix(vec3(0.25, 0.34, 0.65), vec3(0.62, 0.75, 1.0), night), near * hover * mix(0.13, 0.20, night)), c);
    // The edge itself: bright where it faces the light, with a breath of colour split, dark where it turns away.
    vec3 split = white + vec3(0.06, 0.0, -0.04) * n.x;
    c = over(ink(split, rim * (mix(0.36, 0.10, night) + lit * mix(0.42, 0.38, night))), c);
    c = over(ink(mix(vec3(0.09, 0.14, 0.38), vec3(0.62, 0.75, 1.0), night), rim * far * mix(0.22, 0.14, night)), c);
    c = over(ink(vec3(0.02, 0.04, 0.16), press * 0.07), c);
    c *= inside;

    // Lift: a tight shadow under the glass, nothing behind it.
    float s = box(p - vec2(0.0, 2.0 - 1.2 * press), b, r);
    float shade = mix(0.17, 0.42, night) * exp(-max(s, 0.0) / (3.2 + 1.6 * hover)) * (1.0 - inside) * smoothstep(0.0, 4.0, pad - d);
    c += ink(mix(vec3(0.07, 0.11, 0.32), vec3(0.0), night), shade) * (1.0 - c.a);

    fragColor = c * qt_Opacity;
}
