#!/usr/bin/env python3
"""Turns BDF bitmap fonts into Core/PixelFontData.swift. Usage: bitmap-fonts.py name=file.bdf... > PixelFontData.swift

Each letter becomes "<character code>,<width>,<rows as hex, top to bottom>", with rows 16 pixels wide."""
import sys

print("// Made by scripts/bitmap-fonts.py. The Helvetica letters are Adobe's, from the X Window System, used under this licence:")
print("""//
// Copyright 1984-1989, 1994 Adobe Systems Incorporated. Copyright 1988, 1994 Digital Equipment Corporation.
// Permission to use, copy, modify, distribute and sell this software and its documentation for any purpose and without
// fee is hereby granted, provided that the above copyright notices appear in all copies and that both those copyright
// notices and this permission notice appear in supporting documentation, and that the names of Adobe Systems and
// Digital Equipment Corporation not be used in advertising or publicity pertaining to distribution of the software
// without specific, written prior permission. Adobe Systems and Digital Equipment Corporation make no representations
// about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
//
// The fixed-width letters are "misc-fixed", which is in the public domain.

enum PixelFontData {""")
for argument in sys.argv[1:]:
    name, path = argument.split("=")
    ascent = descent = 0
    letters = []
    lines = iter(open(path, encoding="latin1").read().splitlines())
    for line in lines:
        word = line.split()
        if not word: continue
        if word[0] == "FONT_ASCENT": ascent = int(word[1])
        if word[0] == "FONT_DESCENT": descent = int(word[1])
        if word[0] == "ENCODING": code = int(word[1])
        if word[0] == "DWIDTH": advance = int(word[1])
        if word[0] == "BBX": w, h, left, bottom = map(int, word[1:5])
        if word[0] == "BITMAP":
            rows = [0] * (ascent + descent)
            for i in range(h):
                bits = next(lines).strip()
                value = int(bits, 16) << 16 >> len(bits) * 4
                y = ascent - bottom - h + i
                if 0 <= y < len(rows): rows[y] = (value >> left if left >= 0 else value << -left) & 0xFFFF
            # In the smallest size the 4 looked like a plus sign, the 3 like an 8 and the V like a U, and words ran together.
            better = {("plain10", 51): [0x7000, 0x0800, 0x3000, 0x0800, 0x0800, 0x7000], ("bold10", 51): [0xE000, 0x3000, 0x6000, 0x3000, 0x3000, 0xE000],
                      ("plain10", 52): [0x1000, 0x3000, 0x5000, 0x7800, 0x1000, 0x1000], ("plain10", 86): [0x4400] * 3 + [0x2800, 0x2800, 0x1000], ("bold10", 86): [0xD800] * 3 + [0x7000, 0x7000, 0x2000]}
            if (name, code) in better: rows[2:8] = better[name, code]
            if name in ("plain10", "bold10") and code == 32: advance = 3
            if name == "plain10" and code == 45: advance, rows[5] = 4, 0x6000
            # M and W take all five dots of a cell, or they look like H and n.
            wide = {77: [0x8800, 0xD800, 0xA800, 0xA800, 0x8800, 0x8800], 87: [0x8800, 0x8800, 0x8800, 0xA800, 0xD800, 0x8800], 109: [0, 0, 0xD000, 0xA800, 0xA800, 0xA800], 119: [0, 0, 0x8800, 0xA800, 0xA800, 0x5000]}
            if name == "dots" and code in wide: advance, rows = 6, wide[code]
            if 32 <= code < 127:
                while len(rows) > 1 and rows[-1] == 0: rows.pop()
                letters.append(f"{code},{advance}," + "".join(f"{r:04X}" for r in rows))
    print(f"    static let {name} = (ascent: {ascent}, height: {ascent + descent}, letters: \"{' '.join(letters)}\")")
print("}")
