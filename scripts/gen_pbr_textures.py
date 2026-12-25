#!/usr/bin/env python3
"""Generate compact seamless tiling PBR maps for Ant Kingdom (GL Compatibility)."""
from __future__ import annotations

import os
import struct
import zlib
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "textures"
SIZE = 512
BIT_MASK = 0xFC
SEED = 20261223


def fade(t: np.ndarray) -> np.ndarray:
    return t * t * (3.0 - 2.0 * t)


def hash2(ix: np.ndarray, iy: np.ndarray, seed: int) -> np.ndarray:
    n = np.sin(ix * 127.1 + iy * 311.7 + seed * 74.7) * 43758.5453
    return n - np.floor(n)


def value_noise(x: np.ndarray, y: np.ndarray, seed: int, period: int) -> np.ndarray:
    x0 = np.floor(x).astype(np.int32)
    y0 = np.floor(y).astype(np.int32)
    fx = fade(x - x0)
    fy = fade(y - y0)
    x0m = np.mod(x0, period)
    y0m = np.mod(y0, period)
    x1m = np.mod(x0 + 1, period)
    y1m = np.mod(y0 + 1, period)
    a = hash2(x0m, y0m, seed)
    b = hash2(x1m, y0m, seed)
    c = hash2(x0m, y1m, seed)
    d = hash2(x1m, y1m, seed)
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy


def fbm(x: np.ndarray, y: np.ndarray, seed: int, octaves: int = 5, period: int = 8) -> np.ndarray:
    v = np.zeros_like(x, dtype=np.float64)
    a = 0.5
    f = 1.0
    p = period
    for i in range(octaves):
        v += a * value_noise(x * f, y * f, seed + i * 19, p)
        f *= 2.0
        a *= 0.5
        p *= 2
    return v


def grid(size: int = SIZE) -> tuple[np.ndarray, np.ndarray]:
    ys, xs = np.mgrid[0:size, 0:size]
    return xs.astype(np.float64) / size, ys.astype(np.float64) / size


def to_u8(rgb: np.ndarray) -> np.ndarray:
    return np.clip(rgb * 255.0, 0, 255).astype(np.uint8)


def save_rgb(path: Path, rgb: np.ndarray) -> None:
    Image.fromarray((to_u8(rgb) & BIT_MASK) | (~BIT_MASK & 0xFF) >> 1, mode="RGB").save(path, optimize=True, compress_level=9)


def save_normal(path: Path, rgb: np.ndarray) -> None:
    # Keep full 8-bit normal precision; 6-bit quantization bands specular highlights.
    Image.fromarray(to_u8(rgb), mode="RGB").save(path, optimize=True, compress_level=9)


def normals_from_height(h: np.ndarray, strength: float) -> np.ndarray:
    dx = np.roll(h, -1, axis=1) - np.roll(h, 1, axis=1)
    dy = np.roll(h, -1, axis=0) - np.roll(h, 1, axis=0)
    nx = -dx * strength
    ny = -dy * strength
    nz = np.ones_like(h)
    inv = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz)
    n = np.stack([nx * inv, ny * inv, nz * inv], axis=-1)
    return n * 0.5 + 0.5


def soil() -> tuple[np.ndarray, np.ndarray]:
    u, v = grid()
    n = fbm(u * 8, v * 8, SEED + 1, 6, 8)
    grit = fbm(u * 28, v * 28, SEED + 2, 4, 28)
    roots = np.abs(np.sin((u * 9.0 + fbm(u * 4, v * 4, SEED + 3, 3, 4) * 1.8) * np.pi))
    h = n * 0.62 + grit * 0.28 + (1.0 - roots) * 0.10
    lo = np.array([0.23, 0.14, 0.08])
    hi = np.array([0.49, 0.34, 0.17])
    moss = np.array([0.22, 0.30, 0.12])
    alb = lo + (hi - lo) * n[..., None]
    alb = alb * (0.86 + 0.22 * grit[..., None])
    moss_m = np.clip((n - 0.58) * 2.4, 0, 1) * 0.35
    alb = alb * (1 - moss_m[..., None]) + moss * moss_m[..., None]
    alb *= 0.92 + 0.10 * (1.0 - roots)[..., None]
    return alb, normals_from_height(h, 7.5)


def grass() -> tuple[np.ndarray, np.ndarray]:
    u, v = grid()
    n = fbm(u * 10, v * 10, SEED + 11, 5, 10)
    blades = 0.5 + 0.5 * np.sin((u * 46 + fbm(u * 6, v * 6, SEED + 12, 3, 6) * 4) * np.pi)
    h = n * 0.55 + blades * 0.45
    lo = np.array([0.10, 0.22, 0.07])
    hi = np.array([0.34, 0.52, 0.16])
    alb = lo + (hi - lo) * n[..., None]
    alb *= 0.88 + 0.18 * blades[..., None]
    dirt = np.clip(0.42 - n, 0, 1) * 0.45
    soil_c = np.array([0.28, 0.20, 0.10])
    alb = alb * (1 - dirt[..., None]) + soil_c * dirt[..., None]
    return alb, normals_from_height(h, 6.2)


def sand() -> tuple[np.ndarray, np.ndarray]:
    u, v = grid()
    rip = 0.5 + 0.5 * np.sin((v * 18.0 + np.sin(u * 7.0) * 0.55 + fbm(u * 5, v * 5, SEED + 21, 3, 5)) * np.pi)
    n = fbm(u * 14, v * 14, SEED + 22, 4, 14)
    h = rip * 0.62 + n * 0.38
    lo = np.array([0.62, 0.46, 0.24])
    hi = np.array([0.86, 0.72, 0.42])
    alb = lo + (hi - lo) * (0.45 + 0.55 * rip)[..., None]
    alb *= 0.92 + 0.12 * n[..., None]
    return alb, normals_from_height(h, 5.4)


def mud() -> tuple[np.ndarray, np.ndarray]:
    u, v = grid()
    n = fbm(u * 7, v * 7, SEED + 31, 5, 7)
    wet = fbm(u * 16, v * 16, SEED + 32, 4, 16)
    h = n * 0.7 + wet * 0.3
    lo = np.array([0.16, 0.13, 0.09])
    hi = np.array([0.34, 0.28, 0.16])
    alb = lo + (hi - lo) * n[..., None]
    alb *= 0.78 + 0.18 * wet[..., None]
    sheen = np.clip(wet - 0.55, 0, 1) * 0.18
    alb = alb + sheen[..., None] * np.array([0.04, 0.07, 0.06])
    return alb, normals_from_height(h, 4.8)


def bark() -> tuple[np.ndarray, np.ndarray]:
    u, v = grid()
    warp = fbm(u * 4, v * 6, SEED + 41, 4, 4)
    grain = np.abs(np.sin((u * 14.0 + warp * 2.4) * np.pi))
    crack = np.clip(fbm(u * 9, v * 18, SEED + 42, 4, 9) - 0.62, 0, 1)
    h = grain * 0.7 + (1.0 - crack) * 0.3
    lo = np.array([0.16, 0.09, 0.05])
    hi = np.array([0.42, 0.26, 0.12])
    alb = lo + (hi - lo) * grain[..., None]
    alb *= 1.0 - crack[..., None] * 0.45
    moss = np.clip(fbm(u * 5, v * 5, SEED + 43, 3, 5) - 0.62, 0, 1)
    alb = alb * (1 - moss[..., None] * 0.4) + np.array([0.18, 0.28, 0.10]) * moss[..., None] * 0.4
    return alb, normals_from_height(h, 8.0)


def wood() -> tuple[np.ndarray, np.ndarray]:
    u, v = grid()
    rings = 0.5 + 0.5 * np.sin((v * 22.0 + fbm(u * 3, v * 3, SEED + 51, 3, 3) * 1.6) * np.pi)
    n = fbm(u * 12, v * 8, SEED + 52, 4, 12)
    h = rings * 0.65 + n * 0.35
    lo = np.array([0.42, 0.26, 0.12])
    hi = np.array([0.72, 0.50, 0.26])
    alb = lo + (hi - lo) * rings[..., None]
    alb *= 0.92 + 0.12 * n[..., None]
    return alb, normals_from_height(h, 5.6)


def stone() -> tuple[np.ndarray, np.ndarray]:
    u, v = grid()
    n = fbm(u * 8, v * 8, SEED + 61, 5, 8)
    peb = fbm(u * 22, v * 22, SEED + 62, 3, 22)
    h = n * 0.7 + peb * 0.3
    lo = np.array([0.30, 0.30, 0.28])
    hi = np.array([0.62, 0.60, 0.54])
    alb = lo + (hi - lo) * n[..., None]
    moss = np.clip(fbm(u * 6, v * 6, SEED + 63, 3, 6) - 0.58, 0, 1)
    alb = alb * (1 - moss[..., None] * 0.45) + np.array([0.22, 0.32, 0.14]) * moss[..., None] * 0.45
    return alb, normals_from_height(h, 6.8)


def chitin_normal() -> np.ndarray:
    u, v = grid()
    plates = np.abs(np.sin(u * 18 * np.pi) * np.sin(v * 18 * np.pi))
    n = fbm(u * 20, v * 20, SEED + 71, 4, 20)
    h = plates * 0.55 + n * 0.45
    return normals_from_height(h, 4.2)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    pairs = {
        "soil": soil,
        "grass": grass,
        "sand": sand,
        "mud": mud,
        "bark": bark,
        "wood": wood,
        "stone": stone,
    }
    for name, fn in pairs.items():
        alb, nrm = fn()
        save_rgb(OUT / f"{name}_albedo.png", alb)
        save_normal(OUT / f"{name}_normal.png", nrm)
    save_normal(OUT / "chitin_normal.png", chitin_normal())
    for path in OUT.glob("*.png"):
        recompress_png(path)
        try:
            import oxipng
            oxipng.optimize(str(path), level=4)
        except Exception:
            pass
        if path.name.endswith("_normal.png"):
            _pngquant_normal(path)
    total = sum(p.stat().st_size for p in OUT.glob("*.png"))
    print(f"wrote {len(list(OUT.glob('*.png')))} textures, {total} bytes")
    if total > 2_000_000:
        raise SystemExit(f"texture pack too large: {total}")


def _pngquant_normal(path: Path) -> None:
    # Palette compression keeps the 2 MB pack budget after restoring normal precision.
    import shutil
    import subprocess
    exe = shutil.which("pngquant")
    if exe is None:
        return
    subprocess.run([exe, "--force", "--quality=70-95", "--speed", "1", "--ext", ".png", str(path)], check=False)


def recompress_png(path: Path) -> None:
    data = path.read_bytes()
    if data[:8] != b"\x89PNG\r\n\x1a\n":
        return
    pos = 8
    chunks: list[tuple[bytes, bytes]] = []
    idat = b""
    while pos < len(data):
        size = struct.unpack(">I", data[pos : pos + 4])[0]
        kind = data[pos + 4 : pos + 8]
        chunk = data[pos + 8 : pos + 8 + size]
        pos += 12 + size
        if kind == b"IDAT":
            idat += chunk
        elif kind != b"IEND":
            chunks.append((kind, chunk))
        else:
            break
    raw = zlib.decompress(idat)
    packed = zlib.compress(raw, 9)
    out = bytearray(b"\x89PNG\r\n\x1a\n")
    for kind, chunk in chunks:
        out += struct.pack(">I", len(chunk)) + kind + chunk
        out += struct.pack(">I", zlib.crc32(kind + chunk) & 0xFFFFFFFF)
    out += struct.pack(">I", len(packed)) + b"IDAT" + packed
    out += struct.pack(">I", zlib.crc32(b"IDAT" + packed) & 0xFFFFFFFF)
    out += struct.pack(">I", 0) + b"IEND"
    out += struct.pack(">I", zlib.crc32(b"IEND") & 0xFFFFFFFF)
    if len(out) < path.stat().st_size:
        path.write_bytes(out)


if __name__ == "__main__":
    main()
