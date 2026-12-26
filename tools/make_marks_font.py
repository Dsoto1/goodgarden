"""Writes assets/fonts/marks.ttf: the few signs the game's words use that its
lettering (EB Garamond) doesn't have. They are drawn here, by hand, to sit
beside its sturdy weight. A browser has no other font to borrow them from: it
shows an empty box instead, and looking for one makes every line slow.

  python3 tools/make_marks_font.py     then let Godot import it (--import)

To add a sign, draw it below. tests/lettering.gd finds the ones that are missing.
"""

import math
from pathlib import Path
import struct

OUT = Path(__file__).resolve().parent.parent / "assets/fonts/marks.ttf"
EM = 1000
# Lower than the lettering's own, so that a line with a sign is no taller.
ASCENT, DESCENT = 780, -100


def star(x, y, out, dip):
    return [(x + r * math.sin(n * math.pi / 5), y + r * math.cos(n * math.pi / 5), True)
            for n, r in enumerate([out, dip] * 5)]


def bar(x0, y0, x1, y1, thick):
    """An upright (x0 == x1) or a rising bar."""
    if x0 == x1:
        return [(x0, y0, True), (x0, y1, True), (x0 + thick, y1, True), (x0 + thick, y0, True)]
    return [(x0, y0, True), (x0, y0 + thick, True), (x1, y1 + thick, True), (x1, y1, True)]


# character: (width, contours). A point is (x, y, on the line?); one that is
# off the line bends it. Outlines go clockwise.
SIGNS = {
    0x2605: (830, [star(415, 330, 385, 172)]),  # star
    0x266F: (560, [bar(165, -70, 165, 660, 52), bar(345, -20, 345, 710, 52), bar(70, 135, 490, 205, 92), bar(70, 365, 490, 435, 92)]),  # sharp
    0x2713: (760, [[(50, 290, True), (110, 372, False), (172, 345, True), (232, 258, False), (268, 165, True), (420, 470, False), (640, 690, True),
                    (690, 722, False), (706, 672, True), (440, 372, False), (312, 18, True), (268, -42, False), (214, 10, True), (150, 190, False)]]),  # tick
}


def glyph(contours):
    if not contours:
        return b""
    points = [(round(x), round(y), on) for c in contours for x, y, on in c]
    ends, at = [], -1
    for c in contours:
        at += len(c)
        ends.append(at)
    xs, ys = [p[0] for p in points], [p[1] for p in points]
    out = struct.pack(">hhhhh", len(contours), min(xs), min(ys), max(xs), max(ys))
    out += b"".join(struct.pack(">H", e) for e in ends) + struct.pack(">H", 0)
    out += bytes(1 if on else 0 for _, _, on in points)
    for row in (xs, ys):
        before = 0
        for value in row:
            out += struct.pack(">h", value - before)
            before = value
    return out + b"\0" * (-len(out) % 4)


def names(rows):
    texts = [t.encode("utf-16-be") for _, t in rows]
    out = struct.pack(">HHH", 0, len(rows), 6 + 12 * len(rows))
    at = 0
    for (kind, _), text in zip(rows, texts):
        out += struct.pack(">HHHHHH", 3, 1, 0x409, kind, len(text), at)
        at += len(text)
    return out + b"".join(texts)


def cmap(codes):
    parts = [(c, c, n + 1) for n, c in enumerate(codes)] + [(0xFFFF, 0xFFFF, 0)]
    count = len(parts)
    power = 2 ** int(math.log2(count))
    body = struct.pack(">HHHH", count * 2, power * 2, int(math.log2(power)), (count - power) * 2)
    body += b"".join(struct.pack(">H", p[1]) for p in parts) + struct.pack(">H", 0)
    body += b"".join(struct.pack(">H", p[0]) for p in parts)
    body += b"".join(struct.pack(">H", (p[2] - p[0]) % 65536) for p in parts[:-1]) + struct.pack(">H", 1)
    body += struct.pack(">H", 0) * count
    table = struct.pack(">HHH", 4, len(body) + 6, 0) + body
    return struct.pack(">HHHHI", 0, 1, 3, 1, 12) + table


def main():
    codes = sorted(SIGNS)
    box = [[(60, 0, True), (60, 600, True), (440, 600, True), (440, 0, True)]]
    drawn = [(500, box)] + [SIGNS[c] for c in codes]
    glyphs = [glyph(c) for _, c in drawn]
    points = [p for _, cs in drawn for c in cs for p in c]
    low_x, high_x = min(p[0] for p in points), max(p[0] for p in points)
    low_y, high_y = min(p[1] for p in points), max(p[1] for p in points)
    offsets = [0]
    for g in glyphs:
        offsets.append(offsets[-1] + len(g))
    edges = [round(min(p[0] for c in cs for p in c)) for _, cs in drawn]
    tables = {
        b"head": struct.pack(">IIIIHHQQhhhhHHhhh", 0x10000, 0x10000, 0, 0x5F0F3CF5, 3, EM, 0, 0,
                             round(low_x), round(low_y), round(high_x), round(high_y), 0, 8, 2, 1, 0),
        b"hhea": struct.pack(">IhhhHhhhhhhhhhhhH", 0x10000, ASCENT, DESCENT, 0, max(w for w, _ in drawn),
                             min(edges), 0, round(high_x), 1, 0, 0, 0, 0, 0, 0, 0, len(drawn)),
        b"maxp": struct.pack(">IHHHHHHHHHHHHHH", 0x10000, len(drawn), max(sum(len(c) for c in cs) for _, cs in drawn),
                             max(len(cs) for _, cs in drawn), 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0),
        b"OS/2": struct.pack(">HhHHHhhhhhhhhhhh10sIIII4sHHHhhhHH", 3, 600, 600, 5, 0, 650, 600, 0, 75, 650, 600, 0, 350, 50, 300, 0,
                             b"\0" * 10, 0, 0, 0, 0, b"GARD", 0x40, codes[0], codes[-1], ASCENT, DESCENT, 0, ASCENT, -DESCENT)
                + struct.pack(">IIhhHHH", 1, 0, 400, 650, 0, 32, 0),
        b"hmtx": b"".join(struct.pack(">Hh", w, e) for (w, _), e in zip(drawn, edges)),
        b"cmap": cmap(codes),
        b"loca": b"".join(struct.pack(">I", o) for o in offsets),
        b"glyf": b"".join(glyphs),
        b"name": names([(1, "Good Garden Marks"), (2, "Regular"), (4, "Good Garden Marks"), (6, "GoodGardenMarks")]),
        b"post": struct.pack(">IIhhIIIII", 0x30000, 0, -75, 50, 0, 0, 0, 0, 0),
    }
    power = 2 ** int(math.log2(len(tables)))
    out = struct.pack(">IHHHH", 0x10000, len(tables), power * 16, int(math.log2(power)), len(tables) * 16 - power * 16)
    at = 12 + 16 * len(tables)
    body = b""

    def total(data):
        data += b"\0" * (-len(data) % 4)
        return sum(struct.unpack(">%dI" % (len(data) // 4), data)) % 2 ** 32

    for tag in sorted(tables):
        data = tables[tag]
        out += tag + struct.pack(">III", total(data), at + len(body), len(data))
        body += data + b"\0" * (-len(data) % 4)
    font = bytearray(out + body)
    head = at + sum(len(tables[t]) + (-len(tables[t]) % 4) for t in sorted(tables) if t < b"head")
    struct.pack_into(">I", font, head + 8, (0xB1B0AFBA - total(bytes(font))) % 2 ** 32)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_bytes(font)
    print(OUT, len(font), "bytes,", len(codes), "signs")


if __name__ == "__main__":
    main()
