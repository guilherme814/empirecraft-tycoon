#!/usr/bin/env python3
"""Pacote 01 do EmpireCraft Tycoon (obra original, licença "Original"): smartphone, mesa, cadeira e monitor.
Uso: python3 tools/empire_asset_forge/models/make_pack_01.py [--out PASTA]   (padrão: tools/empire_asset_forge/incoming)
Escala em metros; pivô no centro (smartphone) ou no centro da base (móveis); +Z é a frente.
Materiais nomeados em português para o jogo poder trocar cor/brilho por nome (ex.: "Tela", "Madeira")."""
import argparse
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from glb_kit import Glb, Part  # noqa: E402

TITANIO = ("Titânio", (0.56, 0.55, 0.53, 1), 1.0, 0.34)
VIDRO_TELA = ("Vidro da tela", (0.02, 0.022, 0.03, 1), 0.0, 0.06)
VIDRO_COSTAS = ("Vidro fosco", (0.17, 0.175, 0.19, 1), 0.0, 0.3)
LENTE = ("Lente", (0.01, 0.012, 0.02, 1), 0.2, 0.04)
PLASTICO = ("Plástico", (0.08, 0.085, 0.095, 1), 0.0, 0.55)
MADEIRA = ("Madeira", (0.55, 0.37, 0.22, 1), 0.0, 0.62)
COURO = ("Couro", (0.2, 0.12, 0.085, 1), 0.0, 0.5)
METAL = ("Metal escovado", (0.62, 0.64, 0.68, 1), 1.0, 0.42)


def mats(g: Glb, *specs):
    out = {}
    for name, col, met, rough in specs:
        out[name] = Part(g.material(name, col, met, rough))
    return out


def smartphone() -> Glb:
    g = Glb("smartphone_premium")
    m = mats(g, TITANIO, VIDRO_TELA, VIDRO_COSTAS, LENTE, PLASTICO)
    g.material("Tela", (0.02, 0.025, 0.04, 1), 0.0, 0.05, emissive=(0.0, 0.0, 0.0))
    W, H, D = 0.0715, 0.1475, 0.0082
    m["Titânio"].slab((0, 0, 0), W, H, D, 0.0105, 0.0016, n=10)
    m["Vidro da tela"].slab((0, 0, D / 2 + 0.0001), W - 0.0030, H - 0.0030, 0.0004, 0.0092, 0.0001, n=10)
    m["Vidro fosco"].slab((0, 0, -D / 2 - 0.0001), W - 0.0024, H - 0.0024, 0.0004, 0.0096, 0.0001, n=10)
    # ilha dinâmica
    m["Plástico"].slab((0, H / 2 - 0.0105, D / 2 + 0.0004), 0.0185, 0.0055, 0.0004, 0.0027, 0.00008, n=6)
    # plataforma da câmera + três lentes + flash
    cx, cy = -W / 2 + 0.0185, H / 2 - 0.0185
    m["Vidro fosco"].slab((cx, cy, -D / 2 - 0.0013), 0.0335, 0.0335, 0.0028, 0.0075, 0.0007, n=8)
    for dx, dy in ((-0.0065, 0.0065), (0.0065, 0.0065 - 0.0072), (-0.0065, -0.0079)):
        lx, ly, lz = cx + dx, cy + dy, -D / 2 - 0.0029
        m["Titânio"].cylinder((lx, ly, lz - 0.0006), 0.0066, 0.0016, axis="z", seg=28)
        m["Lente"].cylinder((lx, ly, lz - 0.0016), 0.0049, 0.0016, axis="z", seg=28)
    m["Plástico"].cylinder((cx + 0.0085, cy + 0.0085, -D / 2 - 0.0028), 0.0025, 0.0004, axis="z", seg=14)
    # botões laterais e porta USB-C
    for y, hh in ((0.03, 0.012), (0.0, 0.0085), (-0.015, 0.0085)):
        m["Titânio"].box((-W / 2 - 0.0004, y + 0.01, 0), (0.0012, hh, 0.0026))
    m["Titânio"].box((W / 2 + 0.0004, 0.025, 0), (0.0012, 0.02, 0.0026))
    m["Plástico"].box((0, -H / 2 + 0.0003, 0), (0.0085, 0.0008, 0.0026))
    g.node("Corpo", list(m.values()))
    # a tela fica num nó separado para o jogo ligar/desligar e trocar o conteúdo
    scr = Part("Tela")
    scr.slab((0, 0, D / 2 + 0.00055), W - 0.0046, H - 0.0046, 0.0001, 0.0088, 0.00005, n=10)
    g.node("Screen", [scr])
    return g


def desk() -> Glb:
    g = Glb("office_desk_modern")
    m = mats(g, MADEIRA, METAL, PLASTICO)
    W, D, T, H = 1.6, 0.75, 0.04, 0.74
    m["Madeira"].box((0, H - T / 2, 0), (W, T, D))
    for sx in (-1, 1):
        m["Metal escovado"].box((sx * (W / 2 - 0.04), (H - T) / 2, 0), (0.04, H - T, D - 0.12))
    m["Metal escovado"].box((0, H - T - 0.12, -D / 2 + 0.1), (W - 0.12, 0.22, 0.02))
    # gaveteiro
    m["Madeira"].box((W / 2 - 0.3, (H - T) / 2 - 0.12, 0.0), (0.4, 0.32, D - 0.16))
    for k in range(2):
        m["Plástico"].box((W / 2 - 0.3, H - T - 0.1 - k * 0.15, D / 2 - 0.075), (0.12, 0.012, 0.014))
    g.node("office_desk_modern", list(m.values()))
    return g


def chair() -> Glb:
    g = Glb("office_chair_executive")
    m = mats(g, COURO, METAL, PLASTICO)
    for k in range(5):
        a = 2 * math.pi * k / 5
        m["Metal escovado"].box((math.sin(a) * 0.14, 0.055, math.cos(a) * 0.14), (0.04, 0.025, 0.3), rot_y=a)
        m["Plástico"].cylinder((math.sin(a) * 0.27, 0.03, math.cos(a) * 0.27), 0.03, 0.05, seg=12)
    m["Metal escovado"].cylinder((0, 0.25, 0), 0.025, 0.4, seg=16)
    m["Plástico"].cylinder((0, 0.2, 0), 0.04, 0.2, seg=16, r_top=0.03)
    # assento (placa horizontal) e encosto inclinado atrás (-Z); a pessoa olha para +Z
    m["Couro"].slab((0, 0.46, 0.02), 0.54, 0.52, 0.09, 0.09, 0.028, n=8, rot_x=-math.pi / 2)
    m["Couro"].slab((0, 0.84, -0.27), 0.5, 0.64, 0.08, 0.09, 0.026, n=8, rot_x=-0.12)
    m["Couro"].slab((0, 1.27, -0.3), 0.3, 0.16, 0.07, 0.05, 0.02, n=6, rot_x=-0.12)       # apoio de cabeça
    for sx in (-1, 1):
        m["Metal escovado"].box((sx * 0.3, 0.56, -0.12), (0.03, 0.2, 0.03))
        m["Plástico"].box((sx * 0.3, 0.67, -0.02), (0.06, 0.04, 0.34))
    g.node("office_chair_executive", list(m.values()))
    return g


def monitor() -> Glb:
    g = Glb("office_monitor")
    m = mats(g, PLASTICO, METAL)
    g.material("Tela", (0.015, 0.02, 0.035, 1), 0.0, 0.08)
    W, H = 0.62, 0.36
    cy = 0.2 + H / 2 + 0.06
    m["Plástico"].slab((0, cy, 0), W, H, 0.025, 0.012, 0.004, n=6)
    m["Metal escovado"].box((0, 0.13 + 0.03, -0.045), (0.07, 0.27, 0.025))
    m["Metal escovado"].slab((0, 0.012, 0.0), 0.3, 0.2, 0.022, 0.05, 0.006, n=6, rot_x=-math.pi / 2)
    g.node("Corpo", list(m.values()))
    scr = Part("Tela")
    scr.slab((0, cy, 0.0128), W - 0.02, H - 0.02, 0.0008, 0.008, 0.0002, n=6)
    g.node("Screen", [scr])
    return g


MODELS = {"smartphone_premium": smartphone, "office_desk_modern": desk,
          "office_chair_executive": chair, "office_monitor": monitor}

if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--out", default=str(Path(__file__).resolve().parents[1] / "incoming"))
    out = Path(ap.parse_args().out)
    out.mkdir(parents=True, exist_ok=True)
    for name, fn in MODELS.items():
        (out / f"{name}.glb").write_bytes(fn().to_bytes())
        print("gerado:", out / f"{name}.glb")
