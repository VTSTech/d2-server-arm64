import struct, sys
def rotl(x, n): return ((x << n) | (x >> (32 - n))) & 0xFFFFFFFF
def xsha1(data):
    assert len(data) <= 64
    block = bytearray(64); block[:len(data)] = data
    w = list(struct.unpack('<16I', bytes(block)))
    for i in range(16, 80):
        amt = (w[i-3] ^ w[i-8] ^ w[i-14] ^ w[i-16]) & 0x1f
        w.append(rotl(1, amt))
    h = [0x67452301, 0xEFCDAB89, 0x98BADCFE, 0x10325476, 0xC3D2E1F0]
    a, b, c, d, e = h
    for i in range(80):
        if   i < 20: f, k = (b & c) | (~b & d), 0x5A827999
        elif i < 40: f, k = b ^ c ^ d, 0x6ED9EBA1
        elif i < 60: f, k = (b & c) | (b & d) | (c & d), 0x8F1BBCDC
        else:        f, k = b ^ c ^ d, 0xCA62C1D6
        t = (rotl(a, 5) + f + e + k + w[i]) & 0xFFFFFFFF
        e, d, c, b, a = d, c, rotl(b, 30), a, t
    h[0] = (h[0] + a) & 0xFFFFFFFF; h[1] = (h[1] + b) & 0xFFFFFFFF
    h[2] = (h[2] + c) & 0xFFFFFFFF; h[3] = (h[3] + d) & 0xFFFFFFFF
    h[4] = (h[4] + e) & 0xFFFFFFFF
    return struct.pack('<5I', *h)
def password_hash(pw): return xsha1(pw.lower().encode())
if __name__ == '__main__':
    print(password_hash(sys.argv[1]).hex())
