"""Sol dallé, clôture, immeubles au loin."""

from outils import *


@modele
def Place(m):
    m.tour("Chemin", [(42, 0), (42, 0.12), (41.6, 0.2), (0, 0.2)], seg=64)

    def dalles(r0, r1, n, ks, dec):
        """Un cercle de n dalles, du rayon r0 au rayon r1."""
        for i in range(n):
            a0, a1 = (i + dec) / n * 2 * pi, (i + 1 + dec) / n * 2 * pi
            g = 0.14
            e = max(2, int(70 / n))
            a = [a0 + g / r0 + (a1 - a0 - 2 * g / r0) * j / e for j in range(e + 1)]
            b = [a0 + g / r1 + (a1 - a0 - 2 * g / r1) * j / e for j in range(e + 1)]
            p = [(r0 * sin(x), r0 * cos(x)) for x in a] + [(r1 * sin(x), r1 * cos(x)) for x in b[::-1]]
            q = len(p)
            c = V((sum(x for x, _ in p) / q, sum(z for _, z in p) / q))
            hi = [tuple(c + (V(x) - c) * 0.965) for x in p]
            cotes = [[k, (k + 1) % q, q + (k + 1) % q, q + k] for k in range(q)]
            m.ajoute(ks[i % len(ks)], [(x, 0.18, z) for x, z in p] + [(x, 0.3, z) for x, z in hi], cotes + [list(range(q, 2 * q))])

    dalles(6, 11, 12, ["Violet", "Dalle"], 0)
    dalles(11.2, 16, 20, ["Dalle"], 0.5)
    dalles(16.2, 21.4, 28, ["Dalle"], 0)
    dalles(24, 30, 32, ["Dalle", "Violet"], 0)
    dalles(30.2, 36, 40, ["Dalle"], 0.5)
    dalles(36.2, 41.2, 48, ["Dalle"], 0)
    m.tour("RoseN", [(22.2, 0.2), (22.2, 0.34), (23.2, 0.34), (23.2, 0.2)], seg=64)
    for cx, cz, w, d in ((0, -56, 14, 28), (-52, -14, 28, 12), (52, -14, 34, 12), (0, 52, 14, 20)):
        nx, nz = round(w / 4.6), round(d / 4.6)
        for i in range(nx):
            for j in range(nz):
                centre = T(cx - w / 2 + (i + 0.5) * w / nx, 0.12, cz - d / 2 + (j + 0.5) * d / nz)
                m.boite("Violet" if (i + j) % 5 == 0 else "Dalle", w / nx - 0.25, 0.3, d / nz - 0.25, centre, 0.1, 1)


@modele
def Cloture(m):
    m.tour("Violet", [(0.75, 0), (0.75, 0.4), (0.4, 0.7), (0.34, 5.4), (0.6, 5.7), (0.3, 6.1)], seg=7)
    m.boule("VarN", 0.55, T(0, 6.6, 0), 7, 5)
    m.tube("RoseN", [(i * 1.3, 4.9 - sin(i * pi / 8) * 0.7, 0) for i in range(9)], 0.13, seg=4)
    m.tube("Blanc", [(0, 1.6, 0), (10.4, 1.6, 0)], 0.13, seg=4)
    for i in range(1, 8):
        m.tube("Blanc", [(i * 1.3, 0.2, 0), (i * 1.3, 3.4 - sin(i * pi / 8) * 0.8, 0)], [0.1, 0.13], seg=4)
        m.boule("Dore", 0.2, T(i * 1.3, 3.5 - sin(i * pi / 8) * 0.8, 0), 4, 3)  # 96 panneaux : chaque triangle compte


def immeuble(m, h, w, d, genre):
    m.boite("Sombre", w, h, d, T(0, h / 2, 0), 0.6)
    m.boite("Nuit", w + 1, 1, d + 1, T(0, h - 0.2, 0), 0.3)
    m.boite("Nuit", w * 0.5, h * 0.16, d * 0.6, T(0, h + h * 0.07, 0), 0.4)
    n = int(h / 5.2)
    for j in range(1, n):
        for i in range(4):
            u = random.random()
            fenetre = "JauneN" if u < 0.3 else "RoseN" if u < 0.4 else "CyanN" if u < 0.62 else "Nuit"
            m.boite(fenetre, 2.6, 2.6, 0.4, T(-w / 2 + w * (i + 0.5) / 4, j * 5, d / 2), 0)
    if genre == "A":
        m.tour("Metal", [(3, h + 2), (3, h + 6), (0, h + 8)], T(-w * 0.28, 0, 0), 14)
        m.tube("VarN", [(-w / 2 - 0.3, 2, d / 2 + 0.2), (-w / 2 - 0.3, h, d / 2 + 0.2)], 0.3, seg=5)
    if genre == "B":
        m.tube("Metal", [(0, h, 0), (0, h + 16, 0)], [0.6, 0.15], seg=6)
        m.boule("RoseN", 0.9, T(0, h + 16, 0), 10, 7)
        for k in (0.35, 0.7):
            m.boite("VarN", w + 1.4, 0.4, 0.4, T(0, h * k, d / 2 + 0.5), 0.1, 1)
    if genre == "C":
        m.tour("Nuit", [(w * 0.3, h), (w * 0.27, h + 7), (w * 0.1, h + 12), (0, h + 20)], seg=8)
        m.tour("VarN", [(w * 0.3, h + 0.8), (w * 0.32, h + 1.4), (w * 0.3, h + 2)], seg=8)
        m.boule("VarN", 1, T(0, h + 20, 0), 10, 7)


modele(lambda m: immeuble(m, 38, 24, 16, "A"), "ImmeubleA")
modele(lambda m: immeuble(m, 56, 22, 16, "B"), "ImmeubleB")
modele(lambda m: immeuble(m, 74, 20, 15, "C"), "ImmeubleC")
