#pragma once

namespace rk {

// The JavaScript of the login. The pages of Web Drop and of the phone gamepad both contain it.
inline constexpr const char* kLoginJs = R"JS(
// SHA-256, HMAC and PBKDF2 for the login. Browsers offer crypto.subtle only on HTTPS pages.
const K = Int32Array.of(
  0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
  0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
  0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
  0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
  0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
  0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
  0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
  0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2);
const START = Int32Array.of(0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19);
const W = new Int32Array(64);
const rotr = (x, n) => x >>> n | x << 32 - n;

function compress(h, block) {
  for (let i = 0; i < 16; i++) W[i] = block[i];
  for (let i = 16; i < 64; i++) {
    const x = W[i - 15], y = W[i - 2];
    W[i] = W[i - 16] + W[i - 7] + (rotr(x, 7) ^ rotr(x, 18) ^ x >>> 3) + (rotr(y, 17) ^ rotr(y, 19) ^ y >>> 10);
  }
  let a = h[0], b = h[1], c = h[2], d = h[3], e = h[4], f = h[5], g = h[6], k = h[7];
  for (let i = 0; i < 64; i++) {
    const t = k + (rotr(e, 6) ^ rotr(e, 11) ^ rotr(e, 25)) + (e & f ^ ~e & g) + K[i] + W[i] | 0;
    const u = (rotr(a, 2) ^ rotr(a, 13) ^ rotr(a, 22)) + (a & b ^ a & c ^ b & c) | 0;
    k = g; g = f; f = e; e = d + t | 0; d = c; c = b; b = a; a = t + u | 0;
  }
  h[0] += a; h[1] += b; h[2] += c; h[3] += d; h[4] += e; h[5] += f; h[6] += g; h[7] += k;
  return h;
}

// Hash bytes after a start state that already contains `before` bytes.
function sha256(bytes, state = START, before = 0) {
  const words = new Int32Array((bytes.length + 72 >> 6) * 16), h = Int32Array.from(state);
  bytes.forEach((b, i) => { words[i >> 2] |= b << 24 - i % 4 * 8; });
  words[bytes.length >> 2] |= 128 << 24 - bytes.length % 4 * 8;
  words[words.length - 1] = (before + bytes.length) * 8;
  for (let i = 0; i < words.length; i += 16) compress(h, words.subarray(i, i + 16));
  return h;
}
const toBytes = words => Uint8Array.from({length: words.length * 4}, (_, i) => words[i >> 2] >>> 24 - i % 4 * 8);
const toHex = words => Array.from(words, w => (w >>> 0).toString(16).padStart(8, '0')).join('');
const utf8 = text => new TextEncoder().encode(text);

function hmac(key) {
  if (key.length > 64) key = toBytes(sha256(key));
  const pad = fill => {
    const words = new Int32Array(16).fill(fill * 0x01010101);
    key.forEach((b, i) => { words[i >> 2] ^= b << 24 - i % 4 * 8; });
    return compress(Int32Array.from(START), words);
  };
  const inner = pad(0x36), outer = pad(0x5c);
  return {inner, outer, sign: bytes => sha256(toBytes(sha256(bytes, inner, 64)), outer, 64)};
}

function pbkdf2(secret, salt, rounds) {
  const mac = hmac(secret), h = mac.sign(Uint8Array.of(...salt, 0, 0, 0, 1)), out = Int32Array.from(h);
  const block = new Int32Array(16);
  block[8] = 1 << 31;
  block[15] = 96 * 8;
  for (let i = 1; i < rounds; i++) {
    block.set(h); h.set(mac.inner); compress(h, block);
    block.set(h); h.set(mac.outer); compress(h, block);
    for (let j = 0; j < 8; j++) out[j] ^= h[j];
  }
  return out;
}

// The proof for a login: the server sees neither the password nor the code.
async function proofFor(secret) {
  const c = await (await fetch('/api/login')).json();
  await new Promise(done => setTimeout(done, 20)); // Draw the text before the calculation.
  const key = toHex(pbkdf2(utf8(secret), utf8(c.salt), c.rounds));
  return `nonce=${c.nonce}&proof=${toHex(hmac(utf8(key)).sign(utf8(c.nonce)))}`;
}
)JS";

} // namespace rk
