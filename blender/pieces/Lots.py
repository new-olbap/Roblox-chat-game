"""Comptoir des lots, et les accessoires à porter."""

from outils import *


@modele
def StandLots(m):
    w = 24
    for i in range(12):
        m.boite("Violet" if i % 2 else "Nuit", 1.96, 15.6, 0.8, T(-w / 2 + 1 + i * 2, 8, 11), 0.14)
    for s in (-1, 1):
        for i in range(6):
            m.boite("Cyan" if i % 2 else "Blanc", 0.8, 15.4, 2, T(s * w / 2, 7.9, 0.4 + i * 2.05), 0.14)
        m.tour("Dore", [(0.9, 0), (0.9, 1), (0.55, 1.4)], T(s * w / 2, 0, -3), 16)
        m.tour("Blanc", [(0.5, 1.2), (0.45, 14.4)], T(s * w / 2, 0, -3), 16)
        m.boule("RoseN", 0.7, T(s * w / 2, 15, -3))
    m.boite("Bois", w, 0.6, 12, T(0, 0.3, 5.5), 0.15)
    comptoir(m, w, "Rose", 3.4, 3)
    m.auvent(w + 3, 18.4, -5, 11, "Cyan", chute=3.2)
    m.enseigne("LOTS À GAGNER", 22, 5.2, "JauneN", "RoseN", T(0, 21.4, -4))
    for x in (-8, 8):
        m.tube("Dore", [(x, 15.8, -3), (x, 19, -3.6)], 0.26)
    for i in range(4):
        x = -8 + i * 5.3
        m.tour("Violet", [(1.7, 0.5), (1.7, 1), (1.1, 1.4), (0.8, 3.8), (1.5, 4.5)], T(x, 0, 3.4), 20)
        m.tour("Creme", [(1.5, 4.4), (1.85, 4.6), (1.85, 4.9), (1.6, 5), (0, 5)], T(x, 0, 3.4), 24)
        m.tour("CyanN", [(1.86, 4.65), (1.98, 4.75), (1.86, 4.86)], T(x, 0, 3.4), 24)


@modele
def Oreilles(m):
    m.tube("Sombre", [(0.8 * cos(a * pi / 12), -0.35 + 0.55 * sin(a * pi / 12), 0) for a in range(13)], 0.08, seg=8)
    for s in (-1, 1):
        M = T(s * 0.48, 0.36, 0) @ RZ(-s * 0.32)
        p = [(-0.32, -0.15), (0.32, -0.15), (0.24, 0.2), (0.05, 0.56), (-0.05, 0.56), (-0.24, 0.2)]
        m.extr("Sombre", p, 0.16, M)
        m.extr("RoseN", [(x * 0.6, y * 0.6 + 0.03) for x, y in p], 0.22, M)
        m.tube("RoseN", [(x, y, 0) for x, y in p], 0.035, M, 5, True)


@modele
def Couronne(m):
    m.tour("Dore", [(0.6, -0.12), (0.66, -0.1), (0.67, 0.08), (0.62, 0.1), (0.56, 0.08), (0.56, -0.1), (0.6, -0.12)], seg=32)
    for i in range(8):
        a = i * pi / 4
        M = RY(a) @ T(0, 0, -0.62)
        m.extr("Dore", [(-0.24, 0.05), (0.24, 0.05), (0, 0.55 if i % 2 == 0 else 0.38)], 0.07, M)
        m.boule("RoseN", 0.085, M @ T(0, 0.6 if i % 2 == 0 else 0.43, 0), 8, 6)
        m.boule("CyanN", 0.055, M @ T(0, 0, -0.06), 7, 5)


@modele
def Halo(m):
    m.anneau("CyanN", 0.75, 0.09, RX(pi / 2), 40, 8)
    m.anneau("Blanc", 0.58, 0.025, RX(pi / 2), 32, 5)
    for a, x, z in cercle(6, 0.75):
        m.etoile("JauneN", 0.13, 0.05, T(x, 0, z) @ RY(a))


@modele
def Ailes(m):
    m.boite("Sombre", 0.5, 1.1, 0.22, I, 0.1)
    for s in (-1, 1):
        for k in range(5):
            l = 2.5 - k * 0.32
            a = 0.35 + k * 0.33
            dx, dy = sin(a), cos(a)
            b = V((s * (0.22 + k * 0.05), 0.35 - k * 0.2, 0.1 + k * 0.02))
            pts = [b + V((s * dx * l * t, dy * l * t - 0.35 * t * t, 0.1 * t)) for t in [i / 6 for i in range(7)]]
            m.tube("CyanN" if k % 2 == 0 else "VioletN", pts, [0.07, 0.15, 0.19, 0.2, 0.17, 0.11, 0.03], seg=6)


vue("lots", (36, 9, 19), (66, 12.5, 35), 24)
lampe(66, 14, 34, (1, 0.9, 1), 6000, 10)
