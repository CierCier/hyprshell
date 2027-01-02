#version 440
// A small piece of clear glass. No blur and no clock: it is drawn once and redrawn only when a uniform changes.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float radius;
    float pad;      // room around the glass for its edge to be smooth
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
    float far = max(dot(n, -lamp), 0.0);

    float rim = clamp(1.0 - abs(d + 0.5), 0.0, 1.0);
    vec3 white = mix(vec3(1.0), vec3(0.80, 0.87, 1.0), night);
    vec3 cool = mix(vec3(0.25, 0.34, 0.65), vec3(0.62, 0.75, 1.0), night);

    // Body: a sheen, fuller at the top. It lifts the glass off the card, as nothing is drawn outside it.
    float y = clamp((p.y + b.y) / (2.0 * b.y), 0.0, 1.0);
    vec4 c = ink(white, mix(mix(0.42, 0.20, y), mix(0.10, 0.04, y), night));
    // The colour it holds, even all over.
    c = over(ink(hue, tint.a), c);
    // Light follows the pointer across the surface.
    float near = exp(-dot(p - pointer, p - pointer) / (2.0 * 26.0 * 26.0));
    c = over(ink(cool, near * hover * mix(0.13, 0.20, night)), c);
    // The edge: one fine line, a little clearer where it turns from the light.
    c = over(ink(cool, rim * (mix(0.17, 0.16, night) + far * 0.10)), c);
    c = over(ink(vec3(0.02, 0.04, 0.16), press * 0.07), c);
    c *= inside;

    fragColor = c * qt_Opacity;
}
