#!/usr/bin/env node
// Pack work/web-demo/erofs-out/{boot.tar,cold.tar} into a 2-pass boot-ordered
// zstd EROFS image with an unkernel KWDISTRO prefetch header, split into
// <=45 MiB chunks under out/web-demo/distros/chunks/<digest16>/NNN.bin, and
// write out/web-demo/distros/romakase.manifest.json.
import { execFileSync, spawnSync } from "node:child_process";
import { createHash } from "node:crypto";
import {
  closeSync,
  createReadStream,
  createWriteStream,
  existsSync,
  mkdirSync,
  openSync,
  readdirSync,
  readSync,
  rmSync,
  statSync,
  writeFileSync,
  writeSync,
} from "node:fs";
import { join } from "node:path";

const ROOT = join(new URL(".", import.meta.url).pathname, "..");
const EROFS_OUT = join(ROOT, "work/web-demo/erofs-out");
const BOOT_TAR = join(EROFS_OUT, "boot.tar");
const COLD_TAR = join(EROFS_OUT, "cold.tar");
const EROFS_PATH = join(EROFS_OUT, "romakase.erofs");
const OUT_DISTROS = join(ROOT, "out/web-demo/distros");
const CHUNK_SIZE = 45 * 1024 * 1024; // 45 MiB (well below GitHub Pages 100 MB file limit)
const MKFS_EROFS = process.env.MKFS_EROFS || "mkfs.erofs";

function stampKwDistroHeader(filePath, { totalSize, prefetch, background = 0, distro = "romakase", image = "romakase-web-erofs" }) {
  const fd = openSync(filePath, "r+");
  try {
    const sb = Buffer.alloc(4);
    readSync(fd, sb, 0, 4, 1024);
    if (sb.readUInt32LE(0) !== 0xe0f5e1e2) {
      throw new Error(`Expected EROFS magic at offset 1024, got 0x${sb.readUInt32LE(0).toString(16)}`);
    }
    const hdr = Buffer.alloc(136, 0);
    hdr.write("KWDISTRO", 0, 8, "ascii");
    hdr.writeUInt32LE(1, 8);
    hdr.writeUInt32LE(136, 12);
    hdr.writeBigUInt64LE(BigInt(totalSize), 16);
    hdr.writeBigUInt64LE(BigInt(prefetch), 24);
    hdr.write(distro.slice(0, 31), 32, "utf8");
    hdr.write(image.slice(0, 63), 64, "utf8");
    hdr.writeBigUInt64LE(BigInt(background), 128);
    writeSync(fd, hdr, 0, hdr.length, 0);
  } finally {
    closeSync(fd);
  }
}

if (!existsSync(BOOT_TAR) || !existsSync(COLD_TAR)) {
  throw new Error(`Missing ${BOOT_TAR} or ${COLD_TAR}; run ./scripts/build-web-demo.sh rootfs first`);
}

rmSync(EROFS_PATH, { force: true });
console.log("[pack] Pass 1: compressing boot.tar -> romakase.erofs (-zzstd,19)...");
execFileSync(MKFS_EROFS, ["--tar=f", "-zzstd,19", "-d1", "-L", "kwroot", EROFS_PATH, BOOT_TAR], { stdio: "inherit" });
const pass1Size = statSync(EROFS_PATH).size;
console.log(`[pack] Pass 1 size: ${(pass1Size / 1048576).toFixed(1)} MiB`);

console.log("[pack] Pass 2: appending cold.tar (--incremental=data -zzstd,19)...");
const r2 = spawnSync(MKFS_EROFS, ["--tar=f", "--incremental=data", "-zzstd,19", "-L", "kwroot", EROFS_PATH, COLD_TAR], {
  encoding: "utf8",
  maxBuffer: 128 * 1024 * 1024,
});
if (r2.stderr) process.stderr.write(r2.stderr);
if (r2.status !== 0) throw new Error(`mkfs.erofs Pass 2 failed: ${r2.status}`);

const metaMatch = /Filesystem new metadata blocks:\s*(\d+)/.exec((r2.stdout || "") + "\n" + (r2.stderr || ""));
const newMetaBytes = metaMatch ? Number(metaMatch[1]) * 4096 : 16 * 1024 * 1024;
const totalSize = statSync(EROFS_PATH).size;
const align256k = (n) => Math.ceil(n / 262144) * 262144;
const bootPrefetchBytes = Math.min(totalSize, align256k(pass1Size + newMetaBytes + 512 * 1024));

stampKwDistroHeader(EROFS_PATH, {
  totalSize,
  prefetch: bootPrefetchBytes,
  background: 0,
  distro: "romakase",
  image: "romakase-web-erofs",
});
console.log(`[pack] Stamped KWDISTRO header: total=${(totalSize / 1048576).toFixed(1)} MiB, prefetch=${(bootPrefetchBytes / 1048576).toFixed(1)} MiB`);

if (existsSync("/usr/bin/fsck.erofs")) {
  execFileSync("/usr/bin/fsck.erofs", [EROFS_PATH], { stdio: "inherit" });
}

const hash = createHash("sha256");
for await (const d of createReadStream(EROFS_PATH)) hash.update(d);
const digest = hash.digest("hex").slice(0, 16);

rmSync(OUT_DISTROS, { recursive: true, force: true });
mkdirSync(join(OUT_DISTROS, "chunks", digest), { recursive: true });

const chunks = [];
const numChunks = Math.ceil(totalSize / CHUNK_SIZE);
for (let i = 0; i < numChunks; i++) {
  const start = i * CHUNK_SIZE;
  const end = Math.min(totalSize - 1, start + CHUNK_SIZE - 1);
  const name = `chunks/${digest}/${String(i).padStart(3, "0")}.bin`;
  const dstPath = join(OUT_DISTROS, name);
  await new Promise((resolve, reject) => {
    const r = createReadStream(EROFS_PATH, { start, end });
    const w = createWriteStream(dstPath);
    r.on("error", reject);
    w.on("error", reject);
    w.on("finish", resolve);
    r.pipe(w);
  });
  chunks.push(name);
  console.log(`[pack] wrote ${name} (${((end - start + 1) / 1048576).toFixed(1)} MiB)`);
}

let runtimeVersion = digest;
const unkernelDir = join(ROOT, "site/public/try/unkernel");
if (existsSync(unkernelDir)) {
  const rHash = createHash("sha256");
  async function hashDir(dir, prefix = "") {
    for (const entry of readdirSync(dir, { withFileTypes: true }).sort((a, b) => a.name.localeCompare(b.name))) {
      const rel = `${prefix}${entry.name}`;
      if (entry.isDirectory()) await hashDir(join(dir, entry.name), `${rel}/`);
      else {
        rHash.update(rel + "\0");
        for await (const b of createReadStream(join(dir, entry.name))) rHash.update(b);
      }
    }
  }
  await hashDir(unkernelDir);
  runtimeVersion = rHash.digest("hex").slice(0, 16);
}

const manifest = {
  mode: "chunked",
  format: "erofs-zstd",
  totalSize,
  chunkSize: CHUNK_SIZE,
  prefetchBytes: bootPrefetchBytes,
  estimatedBootBytes: Math.min(totalSize, bootPrefetchBytes + 16 * 1024 * 1024),
  etag: `"romakase-erofs-${digest}"`,
  runtimeVersion,
  chunks,
};
writeFileSync(join(OUT_DISTROS, "romakase.manifest.json"), JSON.stringify(manifest, null, 2) + "\n");
console.log(`[pack] Done: ${chunks.length} chunks, ${(totalSize / 1048576).toFixed(1)} MiB total in ${OUT_DISTROS}`);
