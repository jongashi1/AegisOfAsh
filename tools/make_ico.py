#!/usr/bin/env python3
"""Build a multi-resolution Windows .ico from a 1024x1024 PNG (uses only the standard library + sips)."""
import struct, subprocess, sys, zlib, os, tempfile

def read_png(path):
    data = open(path, 'rb').read()
    assert data[:8] == b'\x89PNG\r\n\x1a\n'
    pos = 8; idat = b''; w = h = bit = ctype = None
    while pos < len(data):
        ln, typ = struct.unpack_from('>I4s', data, pos); pos += 8
        chunk = data[pos:pos+ln]; pos += ln + 4
        if typ == b'IHDR':
            w, h, bit, ctype, comp, flt, inter = struct.unpack('>IIBBBBB', chunk)
            assert bit == 8 and inter == 0, (bit, inter)
        elif typ == b'IDAT': idat += chunk
        elif typ == b'IEND': break
    raw = zlib.decompress(idat)
    ch = {0: 1, 2: 3, 4: 2, 6: 4}[ctype]
    stride = w * ch
    rows = []; prev = bytearray(stride); p = 0
    for y in range(h):
        ft = raw[p]; p += 1
        line = bytearray(raw[p:p+stride]); p += stride
        for i in range(stride):
            a = line[i-ch] if i >= ch else 0
            b = prev[i]
            c = prev[i-ch] if i >= ch else 0
            if ft == 1: line[i] = (line[i] + a) & 255
            elif ft == 2: line[i] = (line[i] + b) & 255
            elif ft == 3: line[i] = (line[i] + ((a + b) >> 1)) & 255
            elif ft == 4:
                pa = abs(b - c); pb = abs(a - c); pc = abs(a + b - 2*c)
                pr = a if (pa <= pb and pa <= pc) else (b if pb <= pc else c)
                line[i] = (line[i] + pr) & 255
        rows.append(line); prev = line
    # Return RGBA bytes top-down.
    out = bytearray(w*h*4)
    for y, line in enumerate(rows):
        for x in range(w):
            if ch == 4: r,g,b,a = line[x*4:x*4+4]
            elif ch == 3: r,g,b = line[x*3:x*3+3]; a = 255
            elif ch == 2: r = g = b = line[x*2]; a = line[x*2+1]
            else: r = g = b = line[x]; a = 255
            o = (y*w + x)*4; out[o:o+4] = bytes((r,g,b,a))
    return w, h, out

def make_entry(w, h, rgba):
    # 32-bit BGRA DIB (bottom-up) with an all-zero AND mask. Windows uses the alpha channel.
    header = struct.pack('<IiiHHIIiiII', 40, w, h*2, 1, 32, 0, 0, 0, 0, 0, 0)
    xor = bytearray()
    for y in range(h-1, -1, -1):
        for x in range(w):
            o = (y*w + x)*4; r,g,b,a = rgba[o:o+4]
            xor += bytes((b, g, r, a))
    and_row = ((w + 31) // 32) * 4
    mask = bytes(and_row * h)
    return header + bytes(xor) + mask

def main():
    src, dst = sys.argv[1], sys.argv[2]
    sizes = [16, 24, 32, 48, 64, 128, 256]
    entries = []
    with tempfile.TemporaryDirectory() as td:
        for s in sizes:
            p = os.path.join(td, f'i{s}.png')
            subprocess.run(['sips', '-z', str(s), str(s), src, '--out', p], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=True)
            w, h, rgba = read_png(p)
            entries.append((w, h, make_entry(w, h, rgba)))
    out = bytearray(struct.pack('<HHH', 0, 1, len(entries)))
    offset = 6 + 16*len(entries)
    for w, h, data in entries:
        out += struct.pack('<BBBBHHII', w if w < 256 else 0, h if h < 256 else 0, 0, 0, 1, 32, len(data), offset)
        offset += len(data)
    for _, _, data in entries:
        out += data
    open(dst, 'wb').write(out)
    print('wrote', dst, len(out), 'bytes', sizes)

if __name__ == '__main__': main()
