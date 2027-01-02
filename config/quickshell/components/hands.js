.pragma library

// The hands of the clock: Mostima's two staves, the black Lock for the minutes and the white Key for the hours.
// Each is one filled outline pointing up from the middle of the clock. Places are (x, r): across, and outward from
// the middle. Every piece winds the same way, so they join where they overlap; only `hole` cuts.

const mm = v => Math.round(v * 100) / 100;

function shape(points) {
    return "M" + points.map(([x, r]) => `${mm(x)} ${mm(-r)}`).join("L") + "Z";
}
// Solid, and as wide as `a` at one end and `b` at the other, each side of the middle.
function bar(from, a, to, b) {
    return shape([[-a, from], [-b, to], [b, to], [a, from]]);
}
function line(x1, r1, x2, r2, w) {
    const l = Math.hypot(x2 - x1, r2 - r1), nx = (r2 - r1) / l * w / 2, nr = -(x2 - x1) / l * w / 2;
    return shape([[x1 - nx, r1 - nr], [x2 - nx, r2 - nr], [x2 + nx, r2 + nr], [x1 + nx, r1 + nr]]);
}
// On the left and the right alike.
function both(x1, r1, x2, r2, w) {
    return line(x1, r1, x2, r2, w) + line(-x1, r1, -x2, r2, w);
}
// As `bar`, but white: only its edge is drawn.
function sleeve(from, a, to, b, w) {
    return both(a, from, b, to, w) + line(-a - w / 2, from, a + w / 2, from, w) + line(-b - w / 2, to, b + w / 2, to, w);
}
function disc(r, size) {
    return `M${-size} ${mm(-r)}a${size} ${size} 0 0 1 ${2 * size} 0a${size} ${size} 0 0 1 ${-2 * size} 0Z`;
}
function hole(r, size) {
    return `M${-size} ${mm(-r)}a${size} ${size} 0 0 0 ${2 * size} 0a${size} ${size} 0 0 0 ${-2 * size} 0Z`;
}
// Part of a ring round `r`, between two sizes, clockwise from one angle to another; 0 is outward.
function arc(r, outer, inner, from, to) {
    const at = (size, deg) => `${mm(Math.sin(deg * Math.PI / 180) * size)} ${mm(-r - Math.cos(deg * Math.PI / 180) * size)}`;
    const far = to - from > 180 ? 1 : 0;
    return `M${at(outer, from)}A${outer} ${outer} 0 ${far} 1 ${at(outer, to)}L${at(inner, to)}A${inner} ${inner} 0 ${far} 0 ${at(inner, from)}Z`;
}
const pivot = disc(0, 5) + hole(0, 3) + disc(0, 1.3);

const lock = pivot
    // The needle, in three lengths with a collar at each joint.
    + bar(146, 1.1, 169, 0.25) + bar(144.8, 2, 146.4, 2) + bar(133, 1.7, 145, 1.3) + bar(131.4, 2.5, 133, 2.5)
    + bar(122, 3, 130.6, 2)
    // The ring, with a line let into it, and heavier at the foot.
    + disc(100, 23.4) + hole(100, 21.4) + disc(100, 20.7) + hole(100, 19.2) + arc(100, 21.8, 17.6, 130, 230)
    // The ring inside, open at the top.
    + arc(102.4, 14.6, 12.2, 38, 322)
    // The struts at the top, and the wires they hold.
    + both(0, 120.5, 3.4, 110.8, 1.1) + both(9.8, 118, 3.4, 110.8, 1.1) + line(-3.4, 110.8, 3.4, 110.8, 0.8) + both(3.4, 110.8, 8.4, 94.5, 0.6)
    // The small needle at the foot.
    + bar(80, 1.8, 97.5, 0.35) + bar(80, 4.8, 82, 3.8)
    // Arms: a long pair, and a short pair under it.
    + both(11.3, 95.2, 20.4, 93.5, 3) + both(20.4, 93.5, 30.6, 90, 3.6) + both(21.2, 91.6, 13.8, 80.4, 1.4) + both(17.4, 82.8, 23, 79.2, 3.2)
    // The neck, with its two bent brackets.
    + bar(74, 6, 75.8, 6) + bar(71.2, 4.8, 73.2, 5.3) + both(6, 72.8, 3.1, 67.4, 1) + both(3.1, 67.4, 5.9, 65, 1)
    // The staff.
    + bar(58, 2.3, 72, 2.1) + sleeve(42, 1.6, 58, 1.6, 0.7) + bar(4.5, 1.6, 42, 1.6)
    + bar(-16, 1.5, -4.5, 1.5) + sleeve(-30, 1.6, -16, 1.6, 0.7) + line(3.6, -15, 3.6, -28, 1.3) + line(1.6, -27.4, 5, -27.4, 1.1) + line(1.4, -17, 3.6, -17, 1)
    + bar(-44, 1.3, -30, 1.7);

const key = pivot
    // The blade: white, blunt, with a band near its foot.
    + sleeve(119, 2.7, 140, 2.2, 1) + line(-2.2, 136.5, 2.2, 136.5, 0.5) + sleeve(101, 3.3, 119, 3.3, 1) + bar(104.6, 3.3, 106.4, 3.3)
    + bar(98, 1.8, 101, 1.8)
    // The fluted body.
    + sleeve(87, 4.7, 98, 3.8, 1) + both(1.5, 87, 1.3, 98, 0.5)
    // The half ring, white, dark inside toward its ends.
    + arc(92, 18.4, 17.6, 84, 276) + arc(92, 14.6, 13.8, 84, 276) + arc(92, 18.4, 13.8, 84, 86.6) + arc(92, 18.4, 13.8, 273.4, 276)
    + arc(92, 13.8, 12.3, 88, 122) + arc(92, 13.8, 12.3, 238, 272) + arc(92, 18, 14, 131, 133) + arc(92, 18, 14, 227, 229)
    // What holds it to the body.
    + both(4.6, 87, 10.2, 81.6, 1) + both(1.9, 78, 1.9, 87, 1.5) + sleeve(73.8, 4.2, 78.2, 4.2, 1)
    // The two canisters.
    + both(9.6, 76, 11, 73.2, 2.4) + both(11.2, 72.8, 18, 59.4, 5.2)
    // The staff.
    + bar(69, 1.6, 73.6, 4.4) + bar(4.5, 1.6, 69, 1.6) + bar(-14, 1.5, -4.5, 1.5) + sleeve(-25, 1.6, -14, 1.6, 0.7)
    + bar(-28.6, 3.8, -25.4, 3.8) + bar(-38, 1.6, -28, 1.6);
