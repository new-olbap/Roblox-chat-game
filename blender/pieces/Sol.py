"""Pelouse, chemins, place dallée, clôture, immeubles au loin."""

import json

from outils import *


@modele
def Pelouse(m):
    """Des taches un peu plus claires : sans elles, la nuit fait de l'herbe un grand aplat."""
    h = random.Random(4)
    for i in range(80):
        r, forme = h.uniform(4, 10), h.uniform(0.7, 1.4)
        M = T(h.uniform(-116, 116), 0.015 + 0.0003 * i, h.uniform(-116, 116)) @ RY(h.uniform(0, pi))
        m.ajoute("HerbeC", [(r * forme * sin(a * pi / 8), 0, r * cos(a * pi / 8)) for a in range(16)], [range(16)], M)


@modele
def Chemins(m):
    """Un bord violet, une bande claire, des pavés. Le tracé vient de jeu/carte/chemins.luau.
    De bas en haut : pelouse 0,025, herbe des coins 0,05 à 0,11, bord 0,14, bande 0,18, place 0,2, pavés 0,22.
    À égalité, ça clignoterait : deux morceaux qui se croisent n'ont jamais tout à fait la même hauteur."""
    h = random.Random(5)
    for rang, c in enumerate(json.load(open(f"{ICI}/poses.json", encoding="utf8"))["chemins"]):
        points, demi, ferme = [V((x, 0, z)) for x, z in c["points"]], c["largeur"] / 2, c["ferme"]
        n = len(points)
        cotes = []
        for i in range(n):
            sens = points[(i + 1) % n if ferme else min(i + 1, n - 1)] - points[i - 1 if ferme else max(i - 1, 0)]
            cotes.append(sens.normalized().cross(V((0, 1, 0))))
        for k, l, y in (("Bord", demi + 0.9, 0.14 + rang * 0.0015), ("Allee", demi, 0.18 + rang * 0.0015)):
            coupe = [(-l - 0.2, 0), (-l, y), (l, y), (l + 0.2, 0)]
            faces = [[4 * i + j, 4 * i + j + 1, 4 * ((i + 1) % n) + j + 1, 4 * ((i + 1) % n) + j] for i in range(n if ferme else n - 1) for j in range(3)]
            m.ajoute(k, [p + cote * x + V((0, haut, 0)) for p, cote in zip(points, cotes) for x, haut in coupe], faces)
            for p in [] if ferme else (points[0], points[-1]):  # bouts ronds
                m.tour(k, [(l + 0.2, 0), (l, y - 0.0007), (0, y - 0.0007)], T(*p), 16)
        for i in range(n if ferme else n - 1):
            a, b = points[i], points[(i + 1) % n]
            for _ in range(round((b - a).length * demi / 9)):
                p = a.lerp(b, h.random()) + cotes[i] * h.uniform(1.3 - demi, demi - 1.3)
                if p.length > 43:  # pas sous la place
                    y = h.uniform(0.21, 0.23)
                    m.tour("Pave", [(h.uniform(0.5, 1), y), (0, y)], T(*p) @ RY(h.random()), 7)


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
    m.tour("Rose", [(22.2, 0.2), (22.2, 0.34), (23.2, 0.34), (23.2, 0.2)], seg=64)


@modele
def Cloture(m):
    m.tour("Violet", [(0.75, 0), (0.75, 0.4), (0.4, 0.7), (0.34, 5.4), (0.6, 5.7), (0.3, 6.1)], seg=7)
    m.tube("Fil", [(i * 1.3, 4.9 - sin(i * pi / 8) * 0.7, 0) for i in range(9)], 0.13, seg=4)
    m.tube("Blanc", [(0, 1.6, 0), (10.4, 1.6, 0)], 0.13, seg=4)
    for i in range(1, 8):
        m.tube("Blanc", [(i * 1.3, 0.2, 0), (i * 1.3, 3.4 - sin(i * pi / 8) * 0.8, 0)], [0.1, 0.13], seg=4)
        m.boule("Dore", 0.2, T(i * 1.3, 3.5 - sin(i * pi / 8) * 0.8, 0), 4, 3)  # 96 panneaux : chaque triangle compte


@modele
def AmpouleCloture(m):
    m.boule("ChaudN", 0.5, T(0, 6.6, 0), 7, 5)


def immeuble(m, h, w, d, genre):
    m.boite("Sombre", w, h, d, T(0, h / 2, 0), 0.6)
    m.boite("Nuit", w + 1, 1, d + 1, T(0, h - 0.2, 0), 0.3)
    m.boite("Nuit", w * 0.5, h * 0.16, d * 0.6, T(0, h + h * 0.07, 0), 0.4)
    n = int(h / 5.2)
    tirages = [random.random() for _ in range(4 * (n - 1))]
    seuil = sorted(tirages)[round(0.3 * len(tirages))]  # trois fenêtres allumées sur dix
    for k, tirage in enumerate(tirages):
        m.boite("FenetreN" if tirage < seuil else "Nuit", 2.6, 2.6, 0.4, T(-w / 2 + w * (k % 4 + 0.5) / 4, (k // 4 + 1) * 5, d / 2), 0)
    if genre == "A":
        m.tour("Metal", [(3, h + 2), (3, h + 6), (0, h + 8)], T(-w * 0.28, 0, 0), 14)
        m.tube("Nuit", [(-w / 2 - 0.3, 2, d / 2 + 0.2), (-w / 2 - 0.3, h, d / 2 + 0.2)], 0.3, seg=5)
    if genre == "B":
        m.tube("Metal", [(0, h, 0), (0, h + 16, 0)], [0.6, 0.15], seg=6)
        m.boule("Metal", 0.9, T(0, h + 16, 0), 10, 7)
        for k in (0.35, 0.7):
            m.boite("Nuit", w + 1.4, 0.4, 0.4, T(0, h * k, d / 2 + 0.5), 0.1, 1)
    if genre == "C":
        m.tour("Nuit", [(w * 0.3, h), (w * 0.27, h + 7), (w * 0.1, h + 12), (0, h + 20)], seg=8)
        m.boule("Metal", 1, T(0, h + 20, 0), 10, 7)


modele(lambda m: immeuble(m, 38, 24, 16, "A"), "ImmeubleA")
modele(lambda m: immeuble(m, 56, 22, 16, "B"), "ImmeubleB")
modele(lambda m: immeuble(m, 74, 20, 15, "C"), "ImmeubleC")
