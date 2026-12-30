/**
 * Opens a save file as the PSP writes it. Each block of 16 bytes is mixed with a stream made by AES from the first
 * 16 bytes of the file, the game's key and two keys of the PSP.
 */
const hex = (text: string) => Uint8Array.from(text.match(/../g)!, (pair) => parseInt(pair, 16));
const GAME = hex("9f486cc283a1b4ebd0b23c3fe97044df");
const START = hex("c871fdb3bcc5d2f2e2d7729ddf826882");
const STREAM = hex("1c9bc490e3066481fa59fdb600bb2870");
const BEFORE = hex("d8c0b0f33e6b7685fdfb4d7d451e9203");
const AFTER = hex("36a53eacc5269ea383d9ec256c484872");
const BLOCK = 16;

const twice = (n: number) => ((n << 1) ^ (n & 0x80 ? 0x11b : 0)) & 0xff;
function times(a: number, b: number) {
  let sum = 0;
  for (; b; b >>= 1, a = twice(a)) if (b & 1) sum ^= a;
  return sum;
}

const [SBOX, INVERSE] = (() => {
  const box = new Uint8Array(256), inverse = new Uint8Array(256);
  for (let p = 1, q = 1, i = 0; i < 255; i++) {
    p ^= twice(p);                                             // times 3
    q ^= q << 1; q ^= q << 2; q ^= q << 4; q &= 0xff;            // divided by 3
    if (q & 0x80) q ^= 9;
    box[p] = 0x63 ^ [0, 1, 2, 3, 4].reduce((sum, turn) => sum ^ (((q << turn) | (q >> (8 - turn))) & 0xff), 0);
  }
  box[0] = 0x63;
  box.forEach((to, from) => { inverse[to] = from; });
  return [box, inverse];
})();
const [M9, M11, M13, M14] = [9, 11, 13, 14].map((by) => Uint8Array.from({ length: 256 }, (_, n) => times(n, by)));

function schedule(key: Uint8Array) {
  const keys = new Uint8Array(11 * BLOCK);
  keys.set(key);
  for (let i = BLOCK, round = 1; i < keys.length; i += 4) {
    let word = [...keys.subarray(i - 4, i)];
    if (i % BLOCK === 0) {
      word = [...word.slice(1), word[0]].map((n) => SBOX[n]);
      word[0] ^= round;
      round = twice(round);
    }
    word.forEach((n, j) => { keys[i + j] = keys[i + j - BLOCK] ^ n; });
  }
  return keys;
}

function decryptBlock(keys: Uint8Array, block: Uint8Array) {
  let now = block.map((n, i) => n ^ keys[160 + i]);
  for (let round = 9; round >= 0; round--) {
    const next = new Uint8Array(BLOCK);
    for (let i = 0; i < BLOCK; i++) next[(i + 4 * (i % 4)) % BLOCK] = INVERSE[now[i]];
    for (let i = 0; i < BLOCK; i++) next[i] ^= keys[round * BLOCK + i];
    if (round) {
      for (let c = 0; c < BLOCK; c += 4) {
        const [a, b, d, e] = next.subarray(c, c + 4);
        next[c] = M14[a] ^ M11[b] ^ M13[d] ^ M9[e];
        next[c + 1] = M9[a] ^ M14[b] ^ M11[d] ^ M13[e];
        next[c + 2] = M13[a] ^ M9[b] ^ M14[d] ^ M11[e];
        next[c + 3] = M11[a] ^ M13[b] ^ M9[d] ^ M14[e];
      }
    }
    now = next;
  }
  return now;
}

export function openSave(file: Uint8Array): Uint8Array {
  const start = decryptBlock(schedule(START), file.subarray(0, BLOCK).map((n, i) => n ^ GAME[i] ^ BEFORE[i])).map((n, i) => n ^ AFTER[i]);
  const keys = schedule(STREAM);
  const data = file.slice(BLOCK);
  let before = new Uint8Array(BLOCK);
  for (let at = 0; at < data.length; at += BLOCK) {
    const counter = start.slice();
    new DataView(counter.buffer).setUint32(12, at / BLOCK + 1, true);
    const stream = decryptBlock(keys, counter);
    for (let i = 0; i < BLOCK; i++) data[at + i] ^= stream[i] ^ before[i];
    before = counter;
  }
  return data;
}
