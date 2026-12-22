"""Mini-kit para gerar GLB 2.0 (só biblioteca padrão): malhas com normais, materiais PBR e nós nomeados.
Fonte dos modelos originais do EmpireCraft Tycoon (licença "Original"); serve no lugar do Blender quando ele
não está disponível. Unidades em metros, Y para cima, +Z é a frente do objeto."""
from __future__ import annotations

import json
import math
import struct

Vec = tuple[float, float, float]


def _norm(v: Vec) -> Vec:
    l = math.sqrt(v[0] ** 2 + v[1] ** 2 + v[2] ** 2) or 1.0
    return (v[0] / l, v[1] / l, v[2] / l)


class Part:
    """Geometria de um material. Os métodos add_* acumulam vértices/triângulos."""

    def __init__(self, material: str):
        self.material = material
        self.pos: list[Vec] = []
        self.nrm: list[Vec] = []
        self.idx: list[int] = []

    def _v(self, p: Vec, n: Vec) -> int:
        self.pos.append(p)
        self.nrm.append(_norm(n))
        return len(self.pos) - 1

    def _tri(self, a: int, b: int, c: int) -> None:
        self.idx += [a, b, c]

    def box(self, c: Vec, s: Vec, rot_y: float = 0.0) -> "Part":
        hx, hy, hz = s[0] / 2, s[1] / 2, s[2] / 2
        cs, sn = math.cos(rot_y), math.sin(rot_y)

        def tf(x, y, z):
            return (c[0] + x * cs + z * sn, c[1] + y, c[2] - x * sn + z * cs)

        def tn(x, y, z):
            return (x * cs + z * sn, y, -x * sn + z * cs)
        faces = [((0, 0, 1), [(-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)]),
                 ((0, 0, -1), [(1, -1, -1), (-1, -1, -1), (-1, 1, -1), (1, 1, -1)]),
                 ((1, 0, 0), [(1, -1, 1), (1, -1, -1), (1, 1, -1), (1, 1, 1)]),
                 ((-1, 0, 0), [(-1, -1, -1), (-1, -1, 1), (-1, 1, 1), (-1, 1, -1)]),
                 ((0, 1, 0), [(-1, 1, 1), (1, 1, 1), (1, 1, -1), (-1, 1, -1)]),
                 ((0, -1, 0), [(-1, -1, -1), (1, -1, -1), (1, -1, 1), (-1, -1, 1)])]
        for n, corners in faces:
            ids = [self._v(tf(x * hx, y * hy, z * hz), tn(*n)) for x, y, z in corners]
            self._tri(ids[0], ids[1], ids[2])
            self._tri(ids[0], ids[2], ids[3])
        return self

    def cylinder(self, c: Vec, r: float, h: float, axis: str = "y", seg: int = 24, r_top: float | None = None) -> "Part":
        """Cilindro (ou tronco de cone) centrado em c; axis y ou z."""
        rt = r if r_top is None else r_top

        def tf(a: float, k: float, rad: float) -> Vec:      # k em [-0.5, 0.5] ao longo do eixo
            x, y = math.cos(a) * rad, math.sin(a) * rad
            return (c[0] + x, c[1] + k * h, c[2] + y) if axis == "y" else (c[0] + x, c[1] + y, c[2] + k * h)

        def dirn(a: float, nz: float = 0.0) -> Vec:
            x, y = math.cos(a), math.sin(a)
            return (x, nz, y) if axis == "y" else (x, y, nz)
        slope = (r - rt) / h if h else 0.0
        for i in range(seg):
            a0, a1 = 2 * math.pi * i / seg, 2 * math.pi * (i + 1) / seg
            q = [self._v(tf(a0, -0.5, r), dirn(a0, slope)), self._v(tf(a1, -0.5, r), dirn(a1, slope)),
                 self._v(tf(a1, 0.5, rt), dirn(a1, slope)), self._v(tf(a0, 0.5, rt), dirn(a0, slope))]
            if axis == "y":      # (x,y,z) com y=eixo: a ordem anti-horária muda
                self._tri(q[0], q[2], q[1]); self._tri(q[0], q[3], q[2])
            else:
                self._tri(q[0], q[1], q[2]); self._tri(q[0], q[2], q[3])
        for k, sign, rad in ((0.5, 1, rt), (-0.5, -1, r)):
            nrm = (0, sign, 0) if axis == "y" else (0, 0, sign)
            ctr = self._v(tf(0, k, 0), nrm)
            ring = [self._v(tf(2 * math.pi * i / seg, k, rad), nrm) for i in range(seg)]
            for i in range(seg):
                a, b = ring[i], ring[(i + 1) % seg]
                flip = (sign > 0) != (axis == "y")
                self._tri(ctr, b, a) if flip else self._tri(ctr, a, b)
        return self

    def slab(self, c: Vec, w: float, h: float, d: float, r: float, b: float, n: int = 8, rot_x: float = 0.0) -> "Part":
        """Placa de cantos arredondados (w x h no plano XY, espessura d em Z) com chanfro b nas duas faces."""
        start = len(self.pos)
        r = min(r, w / 2 - 1e-4, h / 2 - 1e-4)
        b = min(b, r * 0.9, d / 2 * 0.9)
        corners = [(w / 2 - r, h / 2 - r, 0.0), (-(w / 2 - r), h / 2 - r, 0.5 * math.pi),
                   (-(w / 2 - r), -(h / 2 - r), math.pi), (w / 2 - r, -(h / 2 - r), 1.5 * math.pi)]
        dirs, base = [], []
        for cx, cy, a0 in corners:
            for k in range(n + 1):
                a = a0 + 0.5 * math.pi * k / n
                dirs.append((math.cos(a), math.sin(a)))
                base.append((cx, cy))
        m = len(dirs)

        def ring(rad: float, z: float):
            return [(c[0] + base[i][0] + dirs[i][0] * rad, c[1] + base[i][1] + dirs[i][1] * rad, c[2] + z) for i in range(m)]
        z0, z1 = -d / 2, d / 2
        s45 = math.sqrt(0.5)

        def strip(lo, hi, nlo, nhi):
            la = [self._v(lo[i], nlo[i]) for i in range(m)]
            ha = [self._v(hi[i], nhi[i]) for i in range(m)]
            for i in range(m):
                j = (i + 1) % m
                self._tri(la[i], la[j], ha[i]); self._tri(la[j], ha[j], ha[i])
        side_n = [(dx, dy, 0.0) for dx, dy in dirs]
        top_n = [(dx * s45, dy * s45, s45) for dx, dy in dirs]
        bot_n = [(dx * s45, dy * s45, -s45) for dx, dy in dirs]
        full_lo, full_hi = ring(r, z0 + b), ring(r, z1 - b)
        strip(full_lo, full_hi, side_n, side_n)
        strip(full_hi, ring(r - b, z1), top_n, top_n)
        strip(ring(r - b, z0), full_lo, bot_n, bot_n)            # base chanfrada: de dentro para fora, de baixo para cima
        for z, sign in ((z1, 1), (z0, -1)):
            ctr = self._v((c[0], c[1], c[2] + z), (0, 0, sign))
            rg = [self._v(p, (0, 0, sign)) for p in ring(r - b, z)]
            for i in range(m):
                j = (i + 1) % m
                self._tri(ctr, rg[i], rg[j]) if sign > 0 else self._tri(ctr, rg[j], rg[i])
        if rot_x:                                   # gira a placa em torno do eixo X que passa por c
            cs, sn = math.cos(rot_x), math.sin(rot_x)
            for k in range(start, len(self.pos)):
                x, y, z = self.pos[k]
                y, z = y - c[1], z - c[2]
                self.pos[k] = (x, c[1] + y * cs - z * sn, c[2] + y * sn + z * cs)
                nx, ny, nz = self.nrm[k]
                self.nrm[k] = (nx, ny * cs - nz * sn, ny * sn + nz * cs)
        return self


class Glb:
    def __init__(self, name: str):
        self.name = name
        self.materials: dict[str, dict] = {}
        self.meshes: list[dict] = []
        self.nodes: list[dict] = []
        self.root_children: list[int] = []
        self._bin = bytearray()
        self.views: list[dict] = []
        self.accessors: list[dict] = []

    def material(self, name: str, color: tuple, metallic: float, rough: float, emissive: tuple = (0, 0, 0), alpha: bool = False) -> str:
        m = {"name": name, "pbrMetallicRoughness": {"baseColorFactor": [*color[:3], color[3] if len(color) > 3 else 1.0],
                                                      "metallicFactor": metallic, "roughnessFactor": rough}}
        if any(emissive):
            m["emissiveFactor"] = list(emissive)
        if alpha:
            m["alphaMode"] = "BLEND"
        self.materials[name] = m
        return name

    def _acc(self, data: bytes, comp: int, count: int, kind: str, target: int, mm=None) -> int:
        while len(self._bin) % 4:
            self._bin.append(0)
        self.views.append({"buffer": 0, "byteOffset": len(self._bin), "byteLength": len(data), "target": target})
        self._bin += data
        acc = {"bufferView": len(self.views) - 1, "componentType": comp, "count": count, "type": kind}
        if mm:
            acc["min"], acc["max"] = mm
        self.accessors.append(acc)
        return len(self.accessors) - 1

    def node(self, name: str, parts: list[Part], translation: Vec = (0, 0, 0), parent: int | None = None) -> int:
        prims = []
        for p in (x for x in parts if x.idx):
            pos = b"".join(struct.pack("<3f", *v) for v in p.pos)
            nrm = b"".join(struct.pack("<3f", *v) for v in p.nrm)
            xs, ys, zs = zip(*p.pos)
            a_pos = self._acc(pos, 5126, len(p.pos), "VEC3", 34962, ([min(xs), min(ys), min(zs)], [max(xs), max(ys), max(zs)]))
            a_nrm = self._acc(nrm, 5126, len(p.nrm), "VEC3", 34962)
            a_idx = self._acc(b"".join(struct.pack("<I", i) for i in p.idx), 5125, len(p.idx), "SCALAR", 34963)
            prims.append({"attributes": {"POSITION": a_pos, "NORMAL": a_nrm}, "indices": a_idx,
                          "material": list(self.materials).index(p.material), "mode": 4})
        self.meshes.append({"name": name, "primitives": prims})
        node = {"name": name, "mesh": len(self.meshes) - 1}
        if any(translation):
            node["translation"] = list(translation)
        self.nodes.append(node)
        i = len(self.nodes) - 1
        if parent is None:
            self.root_children.append(i)
        else:
            self.nodes[parent].setdefault("children", []).append(i)
        return i

    def to_bytes(self) -> bytes:
        root = {"name": self.name, "children": self.root_children}
        nodes = self.nodes + [root]
        js = {"asset": {"version": "2.0", "generator": "EmpireCraft Tycoon glb_kit"},
              "scene": 0, "scenes": [{"nodes": [len(nodes) - 1]}], "nodes": nodes, "meshes": self.meshes,
              "materials": list(self.materials.values()), "accessors": self.accessors, "bufferViews": self.views,
              "buffers": [{"byteLength": len(self._bin)}]}
        body = json.dumps(js, separators=(",", ":")).encode()
        body += b" " * (-len(body) % 4)
        binary = bytes(self._bin) + b"\x00" * (-len(self._bin) % 4)
        chunks = struct.pack("<II", len(body), 0x4E4F534A) + body + struct.pack("<II", len(binary), 0x004E4942) + binary
        return struct.pack("<III", 0x46546C67, 2, 12 + len(chunks)) + chunks
