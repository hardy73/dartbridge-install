// MD5 eines Uint8Array als Hex-Text (das Gerät meldet nach dem Schreiben die MD5 seines Speichers, damit wird verglichen)
const S = [7, 12, 17, 22, 5, 9, 14, 20, 4, 11, 16, 23, 6, 10, 15, 21];
const K = Int32Array.from({length: 64}, (_, i) => Math.floor(Math.abs(Math.sin(i + 1)) * 2 ** 32) | 0);
export function md5(d) {
  const n = d.length, len = ((n + 8 >> 6) + 1) * 64, b = new Uint8Array(len), v = new DataView(b.buffer);
  b.set(d); b[n] = 0x80; v.setUint32(len - 8, n * 8 >>> 0, true); v.setUint32(len - 4, Math.floor(n / 2 ** 29), true);
  let a0 = 0x67452301, b0 = 0xefcdab89 | 0, c0 = 0x98badcfe | 0, d0 = 0x10325476;
  const M = new Int32Array(16);
  for (let o = 0; o < len; o += 64) {
    for (let i = 0; i < 16; i++) M[i] = v.getInt32(o + i * 4, true);
    let A = a0, B = b0, C = c0, D = d0;
    for (let i = 0; i < 64; i++) {
      let F, g; const r = i >> 4;
      if (r === 0) { F = B & C | ~B & D; g = i; } else if (r === 1) { F = D & B | ~D & C; g = 5 * i + 1 & 15; }
      else if (r === 2) { F = B ^ C ^ D; g = 3 * i + 5 & 15; } else { F = C ^ (B | ~D); g = 7 * i & 15; }
      F = F + A + K[i] + M[g] | 0; A = D; D = C; C = B;
      const s = S[r * 4 + (i & 3)]; B = B + (F << s | F >>> 32 - s) | 0;
    }
    a0 = a0 + A | 0; b0 = b0 + B | 0; c0 = c0 + C | 0; d0 = d0 + D | 0;
  }
  const o = new DataView(new ArrayBuffer(16)); [a0, b0, c0, d0].forEach((x, i) => o.setInt32(i * 4, x, true));
  return [...new Uint8Array(o.buffer)].map(x => x.toString(16).padStart(2, "0")).join("");
}
