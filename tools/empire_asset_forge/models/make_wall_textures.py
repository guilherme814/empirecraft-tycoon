#!/usr/bin/env python3
"""Texturas de parede procedurais (obra original, licença "Original").

Gera 5 texturas 256x256 que se repetem sem emenda: mármore, madeira, concreto, painel e ripado.
Uso: python3 make_wall_textures.py --out assets/textures/walls
Só precisa de numpy e Pillow. Mesma semente, mesmo resultado.
"""
import argparse
import math
import os

import numpy as np
from PIL import Image

N = 256


def periodic_noise(rng, octaves=5, base=3, persistence=0.55):
    """Ruído fractal que se repete nas bordas (soma de campos de baixa frequência via FFT)."""
    total = np.zeros((N, N))
    amp = 1.0
    for o in range(octaves):
        f = base * (2 ** o)
        spec = np.zeros((N, N), dtype=complex)
        for _ in range(f * f * 2):
            kx = rng.integers(-f, f + 1)
            ky = rng.integers(-f, f + 1)
            spec[ky % N, kx % N] += rng.normal() + 1j * rng.normal()
        field = np.real(np.fft.ifft2(spec))
        field = (field - field.mean()) / (field.std() + 1e-9)
        total += field * amp
        amp *= persistence
    return (total - total.min()) / (total.max() - total.min() + 1e-9)


def grid():
    y, x = np.mgrid[0:N, 0:N]
    return x / N, y / N


def to_img(arr):
    return Image.fromarray((np.clip(arr, 0, 1) * 255).astype(np.uint8), "RGB")


def marble(rng):
    x, y = grid()
    turb = periodic_noise(rng, 4, 2)
    # veios longos e diagonais (poucas voltas), em vez de curvas de nível fechadas
    v1 = np.abs(np.sin((x + y * 2 + turb * 0.28) * math.pi * 2))
    v2 = np.abs(np.sin((x * 2 - y + turb * 0.5 + 0.3) * math.pi * 2))
    vein = np.clip(1.0 - v1 * 14.0, 0, 1) ** 1.3
    vein2 = np.clip(1.0 - v2 * 30.0, 0, 1)
    base = 0.82 + 0.10 * periodic_noise(rng, 4, 4)
    g = base - vein * 0.42 - vein2 * 0.22
    return to_img(np.stack([g * 1.0, g * 0.99, g * 0.97], -1))


def wood(rng):
    x, y = grid()
    planks = 4
    idx = np.floor(x * planks).astype(int)
    shade = rng.uniform(0.8, 1.1, planks)[idx]
    # fibras: ruído por coluna (estrias verticais) + ondulação lenta
    col = rng.random(N)
    k = np.ones(5) / 5.0
    col = np.convolve(np.concatenate([col[-4:], col, col[:4]]), k, mode="same")[4:-4]
    streak = np.tile(col[None, :], (N, 1))
    grain = periodic_noise(rng, 4, 2)
    ring = np.sin((x * planks * 3 + grain * 0.8) * math.pi * 2) * 0.5 + 0.5
    g = (0.40 + 0.20 * streak + 0.12 * ring + 0.10 * grain) * shade
    seam = np.abs(((x * planks) % 1.0))
    seam = np.minimum(seam, 1.0 - seam)
    g *= np.where(seam < 0.010, 0.35, 1.0)
    return to_img(np.stack([g * 1.0, g * 0.66, g * 0.40], -1))


def concrete(rng):
    fine = periodic_noise(rng, 6, 6, 0.6)
    coarse = periodic_noise(rng, 3, 2)
    g = 0.46 + 0.16 * fine + 0.12 * coarse
    pits = periodic_noise(rng, 2, 40)
    g -= np.where(pits > 0.93, 0.12, 0.0)
    return to_img(np.stack([g, g * 1.0, g * 1.02], -1))


def panel(rng):
    x, y = grid()
    base = 0.11 + 0.03 * periodic_noise(rng, 3, 3)
    d1 = np.abs(((x + y) * 4) % 1.0 - 0.5)
    d2 = np.abs(((x - y) * 4) % 1.0 - 0.5)
    line = np.clip(1.0 - np.minimum(d1, d2) * 55.0, 0, 1)
    r = base + line * 0.10
    g = base + line * 0.34
    b = base * 1.5 + line * 0.42
    return to_img(np.stack([r, g, b], -1))


def slats(rng):
    x, y = grid()
    n = 16
    fx = (x * n) % 1.0
    round_ = np.sin(fx * math.pi)
    g = 0.30 + 0.42 * round_ ** 0.6
    g *= np.where((fx < 0.06) | (fx > 0.94), 0.35, 1.0)
    g *= 0.92 + 0.08 * periodic_noise(rng, 4, 3)
    return to_img(np.stack([g * 0.86, g * 0.88, g * 1.0], -1))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", required=True)
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)
    for i, (name, fn) in enumerate([("marble", marble), ("wood", wood), ("concrete", concrete), ("panel", panel), ("slats", slats)]):
        fn(np.random.default_rng(1000 + i)).save(os.path.join(a.out, name + ".png"))
        print("ok", name)


if __name__ == "__main__":
    main()
